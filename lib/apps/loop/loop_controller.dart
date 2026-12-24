import 'dart:async';
import 'dart:convert';

import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../app/clock_state.dart';
import '../../engine/engine.dart';
import 'loop_models.dart';
import 'loop_save_paths.dart';

class LoopAccessibilityNotifier extends Notifier<LoopAccessibilityState> {
  @override
  LoopAccessibilityState build() => const LoopAccessibilityState();

  void setTimerOff(bool value) {
    state = state.copyWith(timerOff: value);
  }

  void setReducedMotion(bool value) {
    state = state.copyWith(reducedMotion: value);
  }

  void setVibrationOff(bool value) {
    state = state.copyWith(vibrationOff: value);
  }

  void setFasterMessages(bool value) {
    state = state.copyWith(fasterMessages: value);
  }
}

final loopAccessibilityProvider =
    NotifierProvider<LoopAccessibilityNotifier, LoopAccessibilityState>(
  LoopAccessibilityNotifier.new,
);

/// Optional configuration injected by widget tests for deterministic clocks & saves.
class LoopEngineConfig {
  const LoopEngineConfig({
    this.clock,
    this.saveStore,
    this.autoResumeTestStory = false,
    this.composeCharMs = 26,
    this.composeSilenceMs = 450,
    this.statusDeliveredMs = 350,
    this.statusReadMs = 900,
    this.toastDurationMs = 2200,
    this.onHaptic,
  });

  final EngineClock? clock;
  final SaveStore? saveStore;
  final bool autoResumeTestStory;
  final int composeCharMs;
  final int composeSilenceMs;
  final int statusDeliveredMs;
  final int statusReadMs;
  final int toastDurationMs;
  final VoidCallback? onHaptic;
}

final loopEngineConfigProvider = Provider<LoopEngineConfig>(
  (ref) => const LoopEngineConfig(),
);

/// Riverpod controller bridging Pebble OS's Loop UI and the pure-Dart [StoryRunner].
///
/// Reuses [StoryRunner] without modifying engine internals:
/// - Tracks per-chat unread dots, timestamps, and newest-first order.
/// - Animates tapped reply typing-out with a synchronous double-tap lock.
/// - Guards timed replies so a tapped reply never loses a race with `onTimeout`.
/// - Displays hollow dot (sent) -> filled dot (delivered) -> ring (read).
/// - Triggers light haptics (no permissions) when new incoming messages arrive.
class LoopController extends Notifier<LoopViewState> {
  StoryRunner? _runner;
  StreamSubscription<EngineEvent>? _eventSub;

  Map<String, LoopContact> _contacts = const {};
  Map<String, int> _chatOrder = {};
  Map<String, String> _chatTimes = {};
  Map<String, int> _unreadCounts = {};
  Map<String, int> _seenMessageCounts = {};
  Map<String, MessageStatus> _liveOutgoingStatus = {};
  Map<String, String> _dateHeaderExpandedByNode = const {};
  Set<String> _expandedDateHeaders = {};

  int _orderCounter = 0;
  int _timerRunId = 0;
  String? _activeChatId;
  String? _activeTimerNodeId;
  int? _activeTimerDurationMs;
  DateTime? _timerStartedAt;
  String? _toastMessage;
  bool _chapterEnded = false;
  int _messageRevision = 0;

  // Synchronous double-tap lock & reply composition state.
  String? _composingChoiceId;
  String _composingText = '';
  bool _composingIsSilence = false;
  EngineTimer? _composeTimer;
  EngineTimer? _toastTimer;
  final List<EngineTimer> _statusTimers = [];
  EngineTimer? _pollSyncTimer;
  int _lastSyncedMessageTotal = 0;
  String? _lastSyncedNodeId;
  bool _lastSyncedTyping = false;
  int _lastSyncedChoiceCount = 0;
  String? _lastSyncedTimerNodeId;

  EngineClock get _clock => ref.read(loopEngineConfigProvider).clock ?? const RealEngineClock();
  LoopEngineConfig get _config => ref.read(loopEngineConfigProvider);

  @override
  LoopViewState build() {
    ref.listen<LoopAccessibilityState>(
      loopAccessibilityProvider,
      (prev, next) {
        _runner?.setTimerDisabled(next.timerOff);
        _runner?.setFasterMessages(next.fasterMessages);
        if (next.timerOff && _activeTimerNodeId != null) {
          _activeTimerNodeId = null;
          _activeTimerDurationMs = null;
          _timerStartedAt = null;
        }
        _publishState();
      },
    );

    ref.onDispose(_disposeInternals);
    return const LoopViewState();
  }

  StoryRunner? get runner => _runner;

  /// Automatically resumes the test story on app launch if a valid or
  /// backup-recoverable save exists. If both primary and backup are damaged,
  /// clears only the corrupt test save files and stays fresh without crashing.
  Future<void> resumeSavedTestStoryIfPresent() async {
    final saveStore = _config.saveStore;
    if (saveStore == null || _runner != null || state.isLoading) return;

    final loadResult = saveStore.loadSync();
    if (loadResult.status == SaveLoadStatus.missing) return;
    if (loadResult.status == SaveLoadStatus.corruptReset) {
      clearSaveStore(saveStore);
      state = const LoopViewState();
      return;
    }
    await startTestStory(restart: false);
  }

  /// Loads `assets/story/test_story.json` and `assets/story/items.json` and starts it.
  Future<void> startTestStory({bool restart = false}) async {
    if (state.isLoading) return;
    if (_runner != null && !restart) {
      _publishState();
      return;
    }

    state = const LoopViewState(isLoading: true);
    try {
      final itemsRaw = await rootBundle.loadString('assets/story/items.json');
      final storyRaw =
          await rootBundle.loadString('assets/story/test_story.json');
      final catalog =
          ItemCatalog.fromJson(jsonDecode(itemsRaw) as Map<String, dynamic>);
      final storyJson = jsonDecode(storyRaw) as Map<String, dynamic>;
      loadStoryChapter(
        storyJson: storyJson,
        catalog: catalog,
        resetSave: restart,
      );
    } catch (e) {
      state = LoopViewState(
        isLoading: false,
        loadError: 'Could not load test chat: $e',
      );
    }
  }

  /// Loads a parsed story JSON chapter directly (used by both app and widget tests).
  void loadStoryChapter({
    required Map<String, dynamic> storyJson,
    ItemCatalog catalog = ItemCatalog.empty,
    GameState? initialState,
    bool resetSave = false,
  }) {
    _disposeInternals();

    final chapter = StoryChapter.fromJson(storyJson);
    _contacts = _parseContacts(storyJson['contacts']);
    _dateHeaderExpandedByNode = {
      for (final entry in chapter.nodes.entries)
        if (entry.value.dateHeaderExpanded != null)
          entry.key: entry.value.dateHeaderExpanded!,
    };

    _chatOrder = {};
    _chatTimes = {};
    _unreadCounts = {};
    _seenMessageCounts = {};
    _liveOutgoingStatus = {};
    _expandedDateHeaders = {};
    _orderCounter = 0;
    _activeChatId = null;
    _activeTimerNodeId = null;
    _activeTimerDurationMs = null;
    _timerStartedAt = null;
    _toastMessage = null;
    _chapterEnded = false;
    _composingChoiceId = null;
    _composingText = '';
    _composingIsSilence = false;

    final saveStore = _config.saveStore;
    if (resetSave && saveStore != null) {
      clearSaveStore(saveStore);
    }
    final loadResult = resetSave ? null : saveStore?.loadSync();
    if (loadResult?.status == SaveLoadStatus.corruptReset && saveStore != null) {
      clearSaveStore(saveStore);
    }
    final resumeState =
        resetSave ? null : (initialState ?? loadResult?.state);
    final a11y = ref.read(loopAccessibilityProvider);

    final runner = StoryRunner(
      chapters: {chapter.chapter: chapter},
      catalog: catalog,
      clock: _clock,
      saveStore: saveStore,
      initialState: resumeState,
      timerDisabled: a11y.timerOff,
      fasterMessages: a11y.fasterMessages,
    );
    _runner = runner;

    _eventSub = runner.events.listen(_handleEngineEvent);

    if (resumeState != null && resumeState.currentNodeId != null) {
      _hydrateFromState(runner.state);
      runner.resume();
    } else {
      runner.startChapter(chapter.chapter);
    }

    _syncFromRunner(emitHaptic: false);
    _syncClockToShell(runner.state.clock);
    _startSyncWatcher();
  }

  void openChat(String chatId) {
    _activeChatId = chatId;
    _unreadCounts[chatId] = 0;
    _publishState();
  }

  void closeChat() {
    _activeChatId = null;
    _publishState();
  }

  /// Tapping the chat skips the current typing delay, never picks a reply.
  void skipTyping() {
    final runner = _runner;
    if (runner == null || _composingChoiceId != null) return;
    if (!runner.isTyping) return;
    runner.skipTypingDelay();
    _syncFromRunner(emitHaptic: true);
  }

  /// Handles tapping a reply option. Strictly guards against double taps.
  void selectChoice(String choiceId) {
    final runner = _runner;
    if (runner == null) return;
    // Synchronous lock: ignores any rapid second tap immediately.
    if (_composingChoiceId != null) return;

    final choices = runner.availableChoices;
    StoryChoice? picked;
    for (final c in choices) {
      if (c.id == choiceId) {
        picked = c;
        break;
      }
    }
    if (picked == null) return;

    // Lock replies and hide timer bar immediately while typing out.
    _composingChoiceId = picked.id;
    _composingIsSilence = picked.isSilence;
    _composingText = picked.isSilence ? picked.text : '';
    final wasTimed = _activeTimerNodeId != null;
    final remainingMs = _remainingTimerMs();
    _activeTimerNodeId = null;
    _activeTimerDurationMs = null;
    _timerStartedAt = null;
    _publishState();

    final reducedMotion = ref.read(loopAccessibilityProvider).reducedMotion;
    if (picked.isSilence) {
      final delayMs = reducedMotion ? 0 : _config.composeSilenceMs;
      if (delayMs <= 0 || (wasTimed && remainingMs < delayMs + 80)) {
        _commitChoice(picked);
      } else {
        _composeTimer?.cancel();
        _composeTimer = _clock.schedule(
          Duration(milliseconds: delayMs),
          () => _commitChoice(picked!),
        );
      }
      return;
    }

    final fullText = picked.text;
    if (reducedMotion || _config.composeCharMs <= 0 || fullText.isEmpty) {
      _composingText = fullText;
      _commitChoice(picked);
      return;
    }

    // Ensure typing-out always finishes before a timed reply could expire.
    final desiredTotal = fullText.length * _config.composeCharMs;
    final safeBudget = wasTimed
        ? (remainingMs - 150).clamp(0, 750)
        : desiredTotal.clamp(220, 750);
    if (safeBudget < 90) {
      _composingText = fullText;
      _commitChoice(picked);
      return;
    }

    final stepMs = (safeBudget / fullText.length).ceil().clamp(12, 48);
    _scheduleNextTypedChar(picked, 1, stepMs);
  }

  void _scheduleNextTypedChar(StoryChoice choice, int length, int stepMs) {
    _composeTimer?.cancel();
    _composeTimer = _clock.schedule(Duration(milliseconds: stepMs), () {
      if (_composingChoiceId != choice.id) return;
      if (length >= choice.text.length) {
        _composingText = choice.text;
        _commitChoice(choice);
      } else {
        _composingText = choice.text.substring(0, length);
        _publishState();
        _scheduleNextTypedChar(choice, length + 1, stepMs);
      }
    });
  }

  void _commitChoice(StoryChoice choice) {
    final runner = _runner;
    _composeTimer?.cancel();
    _composeTimer = null;

    if (runner == null) {
      _clearComposing();
      _publishState();
      return;
    }

    final chatId = runner.currentNode?.chat;
    final nodeId = runner.currentNode?.id;
    final outgoingMsgIndex = runner.currentNode?.messages.length ?? 0;
    final outgoingKey = (nodeId != null) ? '$nodeId:$outgoingMsgIndex' : null;

    _clearComposing();

    // Only commit if the node still offers this choice (guards against timer race).
    final stillAvailable =
        runner.availableChoices.any((c) => c.id == choice.id);
    if (!stillAvailable) {
      _syncFromRunner(emitHaptic: false);
      return;
    }

    runner.choose(choice.id);

    // Animate outgoing spoken bubble status: sent (hollow) -> delivered (filled) -> read (ring).
    if (!choice.isSilence && outgoingKey != null) {
      _liveOutgoingStatus[outgoingKey] = MessageStatus.sent;
      final t1 = _clock.schedule(
        Duration(milliseconds: _config.statusDeliveredMs),
        () {
          if (_liveOutgoingStatus[outgoingKey] == MessageStatus.sent) {
            _liveOutgoingStatus[outgoingKey] = MessageStatus.delivered;
            _publishState();
          }
        },
      );
      final t2 = _clock.schedule(
        Duration(milliseconds: _config.statusReadMs),
        () {
          _liveOutgoingStatus[outgoingKey] = MessageStatus.read;
          _publishState();
        },
      );
      _statusTimers.addAll([t1, t2]);
    }

    if (chatId != null) {
      _chatOrder[chatId] = ++_orderCounter;
      _chatTimes[chatId] = runner.state.clock.timeText;
    }

    _syncFromRunner(emitHaptic: false);
  }

  void tapDateHeader(String nodeId) {
    final runner = _runner;
    if (runner == null) return;
    if (!_dateHeaderExpandedByNode.containsKey(nodeId)) return;

    _expandedDateHeaders = Set<String>.from(_expandedDateHeaders)..add(nodeId);
    if (runner.currentNode?.id == nodeId) {
      runner.tapDateHeader();
    }
    _publishState();
  }

  void dismissToast() {
    _toastTimer?.cancel();
    _toastTimer = null;
    if (_toastMessage != null) {
      _toastMessage = null;
      _publishState();
    }
  }

  /// Called by tests or lifecycle hooks when time advances externally on a [FakeEngineClock].
  void syncNow() {
    _syncFromRunner(emitHaptic: true);
  }

  /// Marks state ready to resume from current [StoryRunner] after leaving & returning.
  void refreshOnResume() {
    _syncFromRunner(emitHaptic: false);
  }

  void _hydrateFromState(GameState gs) {
    _expandedDateHeaders = Set<String>.from(gs.dateHeaderExpandedForNode);
    for (final entry in gs.chatHistory.entries) {
      final chatId = entry.key;
      final list = entry.value;
      _seenMessageCounts[chatId] = list.length;
      if (list.isNotEmpty) {
        _chatOrder[chatId] = ++_orderCounter;
        _chatTimes[chatId] = gs.clock.timeText;
      }
    }
    _chapterEnded = gs.completedChapters.contains(gs.currentChapter);
    if (gs.activeTimerNodeId != null && gs.activeTimerDurationMs != null) {
      _activeTimerNodeId = gs.activeTimerNodeId;
      _activeTimerDurationMs = gs.activeTimerDurationMs;
      _timerStartedAt = _clock.now();
      _timerRunId++;
    }
  }

  void _handleEngineEvent(EngineEvent event) {
    switch (event) {
      case ToastEvent(:final message):
        _showToast(message);
      case RippleEvent(:final toastText):
        _showToast(toastText);
      case TimerStartedEvent(:final nodeId, :final durationMs):
        if (!ref.read(loopAccessibilityProvider).timerOff) {
          _activeTimerNodeId = nodeId;
          _activeTimerDurationMs = durationMs;
          _timerStartedAt = _clock.now();
          _timerRunId++;
        }
        _publishState();
      case TimerCancelledEvent():
        _activeTimerNodeId = null;
        _activeTimerDurationMs = null;
        _timerStartedAt = null;
        _publishState();
      case ChapterEndedEvent():
        _chapterEnded = true;
        _publishState();
      case SoundEvent():
      case EndingPlayedEvent():
      case WarningEvent():
        break;
    }
  }

  void _showToast(String message) {
    if (message.isEmpty) return;
    _toastMessage = message;
    _toastTimer?.cancel();
    _toastTimer = _clock.schedule(
      Duration(milliseconds: _config.toastDurationMs),
      () {
        _toastMessage = null;
        _publishState();
      },
    );
    _publishState();
  }

  void _startSyncWatcher() {
    _pollSyncTimer?.cancel();
    // Only poll when using RealEngineClock; FakeEngineClock tests drive sync via syncNow()
    // or callbacks so zero phantom periodic timers remain active at test teardown.
    if (_clock is FakeEngineClock) return;
    _pollSyncTimer = _clock.schedule(
      const Duration(milliseconds: 80),
      _tickWatcher,
    );
  }

  void _tickWatcher() {
    final runner = _runner;
    if (runner == null) return;
    final gs = runner.state;
    final total = _countTotalMessages(gs.chatHistory);
    final changed = total != _lastSyncedMessageTotal ||
        gs.currentNodeId != _lastSyncedNodeId ||
        runner.isTyping != _lastSyncedTyping ||
        runner.availableChoices.length != _lastSyncedChoiceCount ||
        gs.activeTimerNodeId != _lastSyncedTimerNodeId;

    if (changed) {
      _syncFromRunner(emitHaptic: true);
    }

    _pollSyncTimer = _clock.schedule(
      const Duration(milliseconds: 80),
      _tickWatcher,
    );
  }

  void _syncFromRunner({required bool emitHaptic}) {
    final runner = _runner;
    if (runner == null) return;
    final gs = runner.state;

    var incomingArrived = false;
    var anyMessageAdded = false;

    for (final entry in gs.chatHistory.entries) {
      final chatId = entry.key;
      final list = entry.value;
      final prevCount = _seenMessageCounts[chatId] ?? 0;
      if (list.length > prevCount) {
        anyMessageAdded = true;
        final newEntries = list.sublist(prevCount);
        _seenMessageCounts[chatId] = list.length;
        _chatOrder[chatId] = ++_orderCounter;
        _chatTimes[chatId] = gs.clock.timeText;

        final newIncoming = newEntries.where((m) => m.from != 'aarav' && !m.isSilence).length;
        if (newIncoming > 0) {
          incomingArrived = true;
          if (_activeChatId != chatId) {
            _unreadCounts[chatId] = (_unreadCounts[chatId] ?? 0) + newIncoming;
          }
        }
      }
    }

    if (anyMessageAdded) {
      _messageRevision++;
    }

    if (incomingArrived && emitHaptic && !ref.read(loopAccessibilityProvider).vibrationOff) {
      final hook = _config.onHaptic;
      if (hook != null) {
        hook();
      } else {
        HapticFeedback.lightImpact();
      }
    }

    // Keep active timer mirrored accurately with StoryRunner.
    if (gs.activeTimerNodeId == null || ref.read(loopAccessibilityProvider).timerOff) {
      _activeTimerNodeId = null;
      _activeTimerDurationMs = null;
      _timerStartedAt = null;
    } else if (_activeTimerNodeId != gs.activeTimerNodeId) {
      _activeTimerNodeId = gs.activeTimerNodeId;
      _activeTimerDurationMs = gs.activeTimerDurationMs;
      _timerStartedAt = _clock.now();
      _timerRunId++;
    }

    _expandedDateHeaders.addAll(gs.dateHeaderExpandedForNode);
    _chapterEnded = gs.completedChapters.contains(gs.currentChapter);

    _lastSyncedMessageTotal = _countTotalMessages(gs.chatHistory);
    _lastSyncedNodeId = gs.currentNodeId;
    _lastSyncedTyping = runner.isTyping;
    _lastSyncedChoiceCount = runner.availableChoices.length;
    _lastSyncedTimerNodeId = gs.activeTimerNodeId;

    _syncClockToShell(gs.clock);
    _publishState();
  }

  void _syncClockToShell(StoryClock clock) {
    final notifier = ref.read(inGameClockProvider.notifier);
    final current = ref.read(inGameClockProvider);
    if (current.timeText != clock.timeText ||
        current.dateText != clock.dateText ||
        current.isHighlighted != clock.isHighlighted) {
      notifier.setClock(
        timeText: clock.timeText,
        dateText: clock.dateText,
        isHighlighted: clock.isHighlighted,
      );
    }
  }

  void _publishState() {
    final runner = _runner;
    if (runner == null) {
      state = const LoopViewState();
      return;
    }

    final gs = runner.state;
    final currentNodeChat = runner.currentNode?.chat;
    final isTyping = runner.isTyping;

    // Build chat summaries sorted by newest activity first.
    final chatIds = <String>{
      ...gs.chatHistory.keys,
      if (currentNodeChat != null && isTyping) currentNodeChat,
    };

    final summaries = <LoopChatSummary>[];
    for (final chatId in chatIds) {
      final list = gs.chatHistory[chatId] ?? const <ChatMessageEntry>[];
      final last = list.isNotEmpty ? list.last : null;
      final contact = _contacts[chatId] ?? LoopContact.fallback(chatId);
      final chatIsTyping = isTyping && currentNodeChat == chatId;
      summaries.add(
        LoopChatSummary(
          chatId: chatId,
          contact: contact,
          lastMessage: last?.text ?? '',
          timeText: _chatTimes[chatId] ?? gs.clock.timeText,
          unreadCount: _unreadCounts[chatId] ?? 0,
          orderSeq: _chatOrder[chatId] ?? 0,
          isTyping: chatIsTyping,
          isLastDeletedHint: last?.isDeletedHint ?? false,
          isLastUnavailable: last?.isUnavailable ?? false,
        ),
      );
    }
    summaries.sort((a, b) => b.orderSeq.compareTo(a.orderSeq));

    // Build active chat messages with grouping & live status dots.
    final displayMessages = <LoopDisplayMessage>[];
    final activeId = _activeChatId;
    if (activeId != null) {
      final raw = gs.chatHistory[activeId] ?? const <ChatMessageEntry>[];
      for (var i = 0; i < raw.length; i++) {
        final entry = raw[i];
        final prev = i > 0 ? raw[i - 1] : null;
        final next = i + 1 < raw.length ? raw[i + 1] : null;
        final key = '${entry.nodeId}:${entry.messageIndex}';

        final canGroupPrev = prev != null &&
            !_isSystemOrSilence(entry) &&
            !_isSystemOrSilence(prev) &&
            entry.dateHeader == null &&
            prev.from == entry.from;

        final canGroupNext = next != null &&
            !_isSystemOrSilence(entry) &&
            !_isSystemOrSilence(next) &&
            next.dateHeader == null &&
            next.from == entry.from;

        final status = entry.from == 'aarav'
            ? (_liveOutgoingStatus[key] ?? entry.status)
            : entry.status;

        displayMessages.add(
          LoopDisplayMessage(
            key: key,
            entry: entry,
            status: status,
            groupedWithPrevious: canGroupPrev,
            groupedWithNext: canGroupNext,
            dateHeaderExpandedText: _dateHeaderExpandedByNode[entry.nodeId],
            isDateHeaderExpanded: _expandedDateHeaders.contains(entry.nodeId),
          ),
        );
      }
    }

    final activeIsTyping = isTyping && activeId != null && currentNodeChat == activeId;
    final activeChoices =
        (activeId != null && currentNodeChat == activeId && !activeIsTyping)
            ? runner.availableChoices
            : const <StoryChoice>[];

    state = LoopViewState(
      isStoryLoaded: true,
      isLoading: false,
      activeChatId: activeId,
      chats: summaries,
      messages: displayMessages,
      choices: activeChoices,
      isTypingInActiveChat: activeIsTyping,
      composingChoiceId: _composingChoiceId,
      composingText: _composingText,
      composingIsSilence: _composingIsSilence,
      activeTimerNodeId: (activeId != null && currentNodeChat == activeId)
          ? _activeTimerNodeId
          : null,
      activeTimerDurationMs: (activeId != null && currentNodeChat == activeId)
          ? _activeTimerDurationMs
          : null,
      timerRunId: _timerRunId,
      toastMessage: _toastMessage,
      messageRevision: _messageRevision,
      chapterEnded: _chapterEnded,
    );
  }

  int _remainingTimerMs() {
    final dur = _activeTimerDurationMs;
    final start = _timerStartedAt;
    if (dur == null || start == null) return 0;
    final elapsed = _clock.now().difference(start).inMilliseconds;
    return (dur - elapsed).clamp(0, dur);
  }

  void _clearComposing() {
    _composingChoiceId = null;
    _composingText = '';
    _composingIsSilence = false;
  }

  bool _isSystemOrSilence(ChatMessageEntry e) =>
      e.isDeletedHint || e.isUnavailable || e.isSilence;

  int _countTotalMessages(Map<String, List<ChatMessageEntry>> history) {
    var total = 0;
    for (final list in history.values) {
      total += list.length;
    }
    return total;
  }

  Map<String, LoopContact> _parseContacts(dynamic raw) {
    if (raw is! Map<String, dynamic>) return const {};
    return {
      for (final entry in raw.entries)
        if (entry.value is Map<String, dynamic>)
          entry.key: LoopContact.fromJson(
            entry.key,
            entry.value as Map<String, dynamic>,
          ),
    };
  }

  void _disposeInternals() {
    _pollSyncTimer?.cancel();
    _pollSyncTimer = null;
    _composeTimer?.cancel();
    _composeTimer = null;
    _toastTimer?.cancel();
    _toastTimer = null;
    for (final t in _statusTimers) {
      t.cancel();
    }
    _statusTimers.clear();
    _eventSub?.cancel();
    _eventSub = null;
    _runner?.dispose();
    _runner = null;
  }
}

final loopControllerProvider =
    NotifierProvider<LoopController, LoopViewState>(
  LoopController.new,
);
