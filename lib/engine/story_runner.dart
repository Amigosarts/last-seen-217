import 'dart:async';

import 'condition_evaluator.dart';
import 'effect_applier.dart';
import 'engine_clock.dart';
import 'models.dart';
import 'save_store.dart';

/// Pure-Dart story execution engine (no Flutter or UI dependencies).
///
/// Guarantees:
/// - All timers and delays go through an injectable [EngineClock].
/// - Autosaves after every delivered message, choice, and chapter transition.
/// - Resuming never applies a choice's or node's effects twice.
/// - Closing during a timed reply restarts that timer from full `timerMs`.
/// - Replaying an earlier chapter warns before replacing later progress and
///   restores the chapter-start snapshot so honesty cannot be farmed.
/// - Honesty is always clamped to `[0, 5]`.
class StoryRunner {
  StoryRunner({
    required this.chapters,
    this.catalog = ItemCatalog.empty,
    EngineClock? clock,
    this.saveStore,
    GameState? initialState,
    this._timerDisabled = false,
    this._fasterMessages = false,
    this.conditionEvaluator = const ConditionEvaluator(),
    this.effectApplier = const EffectApplier(),
  })  : clock = clock ?? const RealEngineClock(),
        _state = initialState ?? GameState.fresh(catalog: catalog);

  final Map<int, StoryChapter> chapters;
  final ItemCatalog catalog;
  final EngineClock clock;
  final SaveStore? saveStore;
  final ConditionEvaluator conditionEvaluator;
  final EffectApplier effectApplier;

  final StreamController<EngineEvent> _eventsController =
      StreamController<EngineEvent>.broadcast();

  GameState _state;
  bool _timerDisabled;
  bool _fasterMessages;
  bool _isTyping = false;
  EngineTimer? _typingTimer;
  EngineTimer? _replyTimer;
  EngineTimer? _silenceTimer;

  GameState get state => _state;
  Stream<EngineEvent> get events => _eventsController.stream;
  bool get timerDisabled => _timerDisabled;
  bool get fasterMessages => _fasterMessages;
  bool get isTyping => _isTyping;
  bool get hasActiveReplyTimer => _replyTimer?.isActive ?? false;
  bool get hasActiveSilenceDelay => _silenceTimer?.isActive ?? false;

  StoryChapter? get currentChapterData => chapters[_state.currentChapter];

  StoryNode? get currentNode {
    final nodeId = _state.currentNodeId;
    if (nodeId == null) return null;
    return currentChapterData?.nodes[nodeId];
  }

  /// Available choices for the current node once all messages are delivered.
  List<StoryChoice> get availableChoices {
    final node = currentNode;
    if (node == null) return const [];
    if (_state.nextMessageIndex < node.messages.length) return const [];
    if (_state.pendingSilenceChoiceId != null) return const [];
    return node.choices
        .where((c) => conditionEvaluator.evaluateAll(c.conditions, _state))
        .toList(growable: false);
  }

  /// Updates the "timer off" accessibility option.
  /// Never affects fixed silence pauses (GAME_SPEC.md Section 10 Decision 3).
  void setTimerDisabled(bool disabled) {
    _timerDisabled = disabled;
    if (disabled && hasActiveReplyTimer) {
      final nodeId = _state.activeTimerNodeId;
      _cancelReplyTimer();
      _state = _state.copyWith(
        activeTimerNodeId: null,
        activeTimerDurationMs: null,
      );
      if (nodeId != null) {
        _emit(TimerCancelledEvent(nodeId));
      }
      _autosave();
    }
  }

  void setFasterMessages(bool faster) {
    _fasterMessages = faster;
  }

  /// Starts [chapterNumber] from its opening node, capturing a snapshot of the
  /// pre-chapter state so replaying restores it cleanly.
  void startChapter(int chapterNumber, {bool captureSnapshot = true}) {
    final chapter = chapters[chapterNumber];
    if (chapter == null) {
      throw ArgumentError('Chapter $chapterNumber is not loaded');
    }
    _cancelAllTimers();

    final snapshots =
        Map<int, ChapterSnapshot>.from(_state.chapterStartSnapshots);
    if (captureSnapshot && !snapshots.containsKey(chapterNumber)) {
      snapshots[chapterNumber] = ChapterSnapshot.fromState(
        chapterNumber,
        _state,
      );
    }

    final highest = chapterNumber > _state.highestReachedChapter
        ? chapterNumber
        : _state.highestReachedChapter;

    _state = _state.copyWith(
      currentChapter: chapterNumber,
      highestReachedChapter: highest,
      currentNodeId: chapter.start,
      nextMessageIndex: 0,
      clock: chapter.initialClock ?? _state.clock,
      activeTimerNodeId: null,
      activeTimerDurationMs: null,
      pendingSilenceChoiceId: null,
      chapterStartSnapshots: snapshots,
    );

    _autosave();
    _enterCurrentNode(resuming: false);
  }

  /// Resumes cleanly from the current saved state without re-applying already
  /// applied choices or node effects. Restarts any active timed reply from full
  /// `timerMs`.
  void resume() {
    _cancelAllTimers();
    final node = currentNode;
    if (node == null) return;

    // If the app closed mid-silence-wait, restart the fixed silence delay
    // without re-applying choice effects.
    final pendingSilenceId = _state.pendingSilenceChoiceId;
    if (pendingSilenceId != null) {
      final choice = _findChoice(node, pendingSilenceId);
      if (choice != null && choice.next != null) {
        _scheduleSilenceTransition(node, choice);
        return;
      }
      _state = _state.copyWith(pendingSilenceChoiceId: null);
      _autosave();
    }

    if (_state.nextMessageIndex < node.messages.length) {
      _scheduleNextMessage(node);
      return;
    }

    // All messages for this node were delivered; ensure post-message handling
    // is active without double-applying effects.
    _applyNodeEffectsOnce(node);
    if (node.choices.isNotEmpty) {
      if (node.timerMs != null && node.onTimeout != null && !_timerDisabled) {
        final wasActive = _state.activeTimerNodeId == node.id;
        _startReplyTimer(node, restartedOnResume: wasActive);
      }
    }
  }

  /// Skips the current typing delay and delivers the next message immediately.
  void skipTypingDelay() {
    final node = currentNode;
    if (node == null) return;
    if (_typingTimer != null && _typingTimer!.isActive) {
      _typingTimer!.cancel();
      _typingTimer = null;
      _isTyping = false;
      _deliverNextMessage(node);
    }
  }

  /// Selects a player choice on the current node.
  /// Guarded by `appliedChoiceKeys` so resuming can never apply effects twice.
  void choose(String choiceId) {
    final node = currentNode;
    if (node == null) return;
    if (_state.nextMessageIndex < node.messages.length) return;

    final choice = _findChoice(node, choiceId);
    if (choice == null) {
      throw ArgumentError('Choice "$choiceId" not found on node "${node.id}"');
    }
    if (!conditionEvaluator.evaluateAll(choice.conditions, _state)) {
      throw StateError('Choice "$choiceId" conditions are not met');
    }

    final choiceKey = _choiceKey(node.id, choice.id);
    if (_state.appliedChoiceKeys.contains(choiceKey)) {
      // Idempotent guard: already applied earlier. Only advance if still stuck.
      if (choice.silenceDelayMs != null && choice.silenceDelayMs! > 0) {
        if (!hasActiveSilenceDelay && choice.next != null) {
          _scheduleSilenceTransition(node, choice);
        }
      } else if (choice.next != null && _state.currentNodeId == node.id) {
        _transitionTo(choice.next!);
      }
      return;
    }

    _cancelReplyTimer();
    _state = _state.copyWith(
      activeTimerNodeId: null,
      activeTimerDurationMs: null,
    );

    // Record the player's outgoing bubble in chat history.
    final chatId = node.chat;
    if (chatId != null) {
      _appendChatEntry(
        chatId,
        ChatMessageEntry(
          nodeId: node.id,
          messageIndex: node.messages.length,
          from: choice.isSilence ? 'silence' : 'aarav',
          text: choice.text,
          status: MessageStatus.read,
          isSilence: choice.isSilence,
        ),
      );
    }

    final appliedKeys = Set<String>.from(_state.appliedChoiceKeys)
      ..add(choiceKey);
    _state = _state.copyWith(appliedChoiceKeys: appliedKeys);

    final effectResult = effectApplier.applyAll(choice.effects, _state, catalog);
    _state = effectResult.state;
    _emitAll(effectResult.events);

    // Fixed silence delay (e.g. Ch 1 opening 5s) ignores timer-off setting.
    if (choice.silenceDelayMs != null &&
        choice.silenceDelayMs! > 0 &&
        choice.next != null) {
      _state = _state.copyWith(pendingSilenceChoiceId: choice.id);
      _autosave();
      _scheduleSilenceTransition(node, choice);
      return;
    }

    _autosave();

    if (choice.next != null) {
      _transitionTo(choice.next!);
    }
  }

  /// Marks [puzzleId] solved, autosaves, and advances if the current node waits
  /// on that puzzle and has a `next` node.
  void solvePuzzle(String puzzleId) {
    final solved = Set<String>.from(_state.solvedPuzzles)..add(puzzleId);
    _state = _state.copyWith(solvedPuzzles: solved);
    _autosave();

    final node = currentNode;
    if (node != null && node.puzzle == puzzleId && node.next != null) {
      _transitionTo(node.next!);
    }
  }

  /// Handles tapping the chat date header (e.g. Ch 1 "Wed, 12 Nov" -> "12 November 2025").
  void tapDateHeader() {
    final node = currentNode;
    if (node == null) return;
    if (node.dateHeaderExpanded == null && node.onDateHeaderTapNext == null) {
      return;
    }

    final expanded = Set<String>.from(_state.dateHeaderExpandedForNode)
      ..add(node.id);
    _state = _state.copyWith(dateHeaderExpandedForNode: expanded);

    final tapKey = _nodeEffectKey(node.id, 'date_header_tap');
    if (!_state.appliedNodeEffectKeys.contains(tapKey)) {
      final applied = Set<String>.from(_state.appliedNodeEffectKeys)
        ..add(tapKey);
      _state = _state.copyWith(appliedNodeEffectKeys: applied);
      final result =
          effectApplier.applyAll(node.onDateHeaderTapEffects, _state, catalog);
      _state = result.state;
      _emitAll(result.events);
    }

    _autosave();

    if (node.onDateHeaderTapNext != null) {
      _transitionTo(node.onDateHeaderTapNext!);
    }
  }

  void clearAppBadge(String appId) {
    if (!_state.badgedApps.contains(appId)) return;
    final nextBadges = Set<String>.from(_state.badgedApps)..remove(appId);
    _state = _state.copyWith(badgedApps: nextBadges);
    _autosave();
  }

  /// Replays [chapterNumber] from its captured start snapshot.
  ///
  /// When later progress exists, callers must pass
  /// `confirmReplaceLaterProgress: true`; otherwise returns a confirmation
  /// warning without mutating state.
  ReplayChapterResult replayChapter(
    int chapterNumber, {
    bool confirmReplaceLaterProgress = false,
  }) {
    if (!chapters.containsKey(chapterNumber)) {
      throw ArgumentError('Chapter $chapterNumber is not loaded');
    }

    final hasLaterProgress = _state.currentChapter > chapterNumber ||
        _state.highestReachedChapter > chapterNumber ||
        _state.completedChapters.any((c) => c > chapterNumber);

    if (hasLaterProgress && !confirmReplaceLaterProgress) {
      final warning =
          'Replaying Chapter $chapterNumber will replace your progress from later chapters.';
      _emit(WarningEvent(warning));
      return ReplayChapterResult(
        started: false,
        requiresConfirmation: true,
        warning: warning,
      );
    }

    _cancelAllTimers();

    final snapshot = _state.chapterStartSnapshots[chapterNumber];
    final keptSnapshots = <int, ChapterSnapshot>{
      for (final entry in _state.chapterStartSnapshots.entries)
        if (entry.key <= chapterNumber) entry.key: entry.value,
    };
    final keptCompleted =
        _state.completedChapters.where((c) => c < chapterNumber).toSet();

    if (snapshot != null) {
      _state = GameState(
        schemaVersion: kSaveSchemaVersion,
        currentChapter: chapterNumber,
        highestReachedChapter: chapterNumber,
        honesty: snapshot.honesty.clamp(kMinHonesty, kMaxHonesty),
        flags: Map<String, dynamic>.from(snapshot.flags),
        ownedItems: Set<String>.from(snapshot.ownedItems),
        lostItems: Set<String>.from(snapshot.lostItems),
        solvedPuzzles: Set<String>.from(snapshot.solvedPuzzles),
        badgedApps: Set<String>.from(snapshot.badgedApps),
        appliedChoiceKeys: Set<String>.from(snapshot.appliedChoiceKeys),
        appliedNodeEffectKeys: Set<String>.from(snapshot.appliedNodeEffectKeys),
        chatHistory: {
          for (final entry in snapshot.chatHistory.entries)
            entry.key: List<ChatMessageEntry>.from(entry.value),
        },
        notes: List<NoteEntry>.from(snapshot.notes),
        clock: snapshot.clock,
        playlistTitle: snapshot.playlistTitle,
        completedChapters: keptCompleted,
        chapterStartSnapshots: keptSnapshots,
      );
    } else {
      _state = GameState.fresh(catalog: catalog).copyWith(
        currentChapter: chapterNumber,
        highestReachedChapter: chapterNumber,
        completedChapters: keptCompleted,
        chapterStartSnapshots: keptSnapshots,
      );
    }

    startChapter(chapterNumber, captureSnapshot: snapshot == null);
    return const ReplayChapterResult(
      started: true,
      requiresConfirmation: false,
    );
  }

  void dispose() {
    _cancelAllTimers();
    _eventsController.close();
  }

  void _enterCurrentNode({required bool resuming}) {
    final node = currentNode;
    if (node == null) return;

    if (!conditionEvaluator.evaluateAll(node.conditions, _state)) {
      if (node.next != null) {
        _transitionTo(node.next!);
      }
      return;
    }

    if (node.sound != null) {
      _emit(SoundEvent(node.sound!));
    }

    if (_state.nextMessageIndex < node.messages.length) {
      _scheduleNextMessage(node);
      return;
    }

    _onAllMessagesDelivered(node, resuming: resuming);
  }

  void _scheduleNextMessage(StoryNode node) {
    final index = _state.nextMessageIndex;
    if (index >= node.messages.length) {
      _onAllMessagesDelivered(node, resuming: false);
      return;
    }

    final message = node.messages[index];
    final rawDelay =
        (message.delayMs > 0 ? message.delayMs : message.typingMs) +
            (index == 0 ? (node.delayMs ?? 0) : 0);
    final delayMs = _fasterMessages ? (rawDelay ~/ 2) : rawDelay;

    if (delayMs <= 0) {
      _isTyping = false;
      _deliverNextMessage(node);
      return;
    }

    _isTyping = true;
    _typingTimer?.cancel();
    _typingTimer = clock.schedule(
      Duration(milliseconds: delayMs),
      () {
        _typingTimer = null;
        _isTyping = false;
        _deliverNextMessage(node);
      },
    );
  }

  void _deliverNextMessage(StoryNode node) {
    final index = _state.nextMessageIndex;
    if (index >= node.messages.length) {
      _onAllMessagesDelivered(node, resuming: false);
      return;
    }

    final message = node.messages[index];
    final chatId = node.chat;
    if (chatId != null) {
      _appendChatEntry(
        chatId,
        ChatMessageEntry(
          nodeId: node.id,
          messageIndex: index,
          from: message.from,
          text: message.text,
          status: MessageStatus.read,
          dateHeader: message.dateHeader ?? (index == 0 ? node.dateHeader : null),
          isDeletedHint: message.isDeletedHint,
          isUnavailable: message.isUnavailable,
          isSilence: message.isSilent,
        ),
      );
    }

    if (message.sound != null) {
      _emit(SoundEvent(message.sound!));
    }

    _state = _state.copyWith(nextMessageIndex: index + 1);
    _autosave();

    if (_state.nextMessageIndex < node.messages.length) {
      _scheduleNextMessage(node);
    } else {
      _onAllMessagesDelivered(node, resuming: false);
    }
  }

  void _onAllMessagesDelivered(StoryNode node, {required bool resuming}) {
    _applyNodeEffectsOnce(node);

    if (node.ending != null && node.ending!.isNotEmpty) {
      _state = _state.copyWith(endingId: node.ending);
      _autosave();
      _emit(EndingPlayedEvent(node.ending!));
      return;
    }

    if (node.choices.isNotEmpty) {
      if (node.timerMs != null && node.onTimeout != null && !_timerDisabled) {
        _startReplyTimer(node, restartedOnResume: resuming);
      }
      _autosave();
      return;
    }

    // Nodes waiting for a puzzle or date-header tap pause here.
    if (node.puzzle != null && !_state.solvedPuzzles.contains(node.puzzle)) {
      _autosave();
      return;
    }
    if (node.onDateHeaderTapNext != null &&
        !_state.dateHeaderExpandedForNode.contains(node.id)) {
      _autosave();
      return;
    }

    if (node.next != null) {
      _transitionTo(node.next!);
    } else {
      _autosave();
    }
  }

  void _applyNodeEffectsOnce(StoryNode node) {
    if (node.effects.isEmpty) return;
    final key = _nodeEffectKey(node.id, 'enter');
    if (_state.appliedNodeEffectKeys.contains(key)) return;

    final applied = Set<String>.from(_state.appliedNodeEffectKeys)..add(key);
    _state = _state.copyWith(appliedNodeEffectKeys: applied);
    final result = effectApplier.applyAll(node.effects, _state, catalog);
    _state = result.state;
    _emitAll(result.events);
    _autosave();
  }

  void _startReplyTimer(StoryNode node, {required bool restartedOnResume}) {
    _cancelReplyTimer();
    final durationMs = node.timerMs!;
    _state = _state.copyWith(
      activeTimerNodeId: node.id,
      activeTimerDurationMs: durationMs,
    );
    _autosave();
    _emit(
      TimerStartedEvent(
        nodeId: node.id,
        durationMs: durationMs,
        restartedOnResume: restartedOnResume,
      ),
    );
    _replyTimer = clock.schedule(
      Duration(milliseconds: durationMs),
      () {
        _replyTimer = null;
        if (_state.currentNodeId != node.id) return;
        _state = _state.copyWith(
          activeTimerNodeId: null,
          activeTimerDurationMs: null,
        );
        _autosave();
        if (node.onTimeout != null) {
          _transitionTo(node.onTimeout!);
        }
      },
    );
  }

  void _scheduleSilenceTransition(StoryNode node, StoryChoice choice) {
    _silenceTimer?.cancel();
    final delayMs = choice.silenceDelayMs ?? 5000;
    _silenceTimer = clock.schedule(
      Duration(milliseconds: delayMs),
      () {
        _silenceTimer = null;
        if (_state.currentNodeId != node.id) return;
        _state = _state.copyWith(pendingSilenceChoiceId: null);
        _autosave();
        if (choice.next != null) {
          _transitionTo(choice.next!);
        }
      },
    );
  }

  void _transitionTo(String nextNodeId) {
    final chapter = currentChapterData;
    if (chapter == null || !chapter.nodes.containsKey(nextNodeId)) {
      throw StateError(
        'Missing node "$nextNodeId" in chapter ${_state.currentChapter}',
      );
    }
    _cancelAllTimers();
    _state = _state.copyWith(
      currentNodeId: nextNodeId,
      nextMessageIndex: 0,
      activeTimerNodeId: null,
      activeTimerDurationMs: null,
      pendingSilenceChoiceId: null,
    );
    _autosave();
    _enterCurrentNode(resuming: false);
  }

  void _appendChatEntry(String chatId, ChatMessageEntry entry) {
    final history = {
      for (final e in _state.chatHistory.entries)
        e.key: List<ChatMessageEntry>.from(e.value),
    };
    final list = history.putIfAbsent(chatId, () => <ChatMessageEntry>[]);
    list.add(entry);
    _state = _state.copyWith(chatHistory: history);
  }

  StoryChoice? _findChoice(StoryNode node, String choiceId) {
    for (final choice in node.choices) {
      if (choice.id == choiceId) return choice;
    }
    return null;
  }

  String _choiceKey(String nodeId, String choiceId) =>
      'ch${_state.currentChapter}:$nodeId:$choiceId';

  String _nodeEffectKey(String nodeId, String tag) =>
      'ch${_state.currentChapter}:$nodeId:$tag';

  void _cancelReplyTimer() {
    _replyTimer?.cancel();
    _replyTimer = null;
  }

  void _cancelAllTimers() {
    _typingTimer?.cancel();
    _typingTimer = null;
    _isTyping = false;
    _replyTimer?.cancel();
    _replyTimer = null;
    _silenceTimer?.cancel();
    _silenceTimer = null;
  }

  void _autosave() {
    saveStore?.saveSync(_state);
  }

  void _emit(EngineEvent event) {
    if (!_eventsController.isClosed) {
      _eventsController.add(event);
    }
  }

  void _emitAll(List<EngineEvent> events) {
    for (final event in events) {
      _emit(event);
    }
  }
}
