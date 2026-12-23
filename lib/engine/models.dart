// Pure Dart data models for the Last Seen story engine.
// No Flutter or UI imports allowed in lib/engine/.

const int kMinHonesty = 0;
const int kMaxHonesty = 5;
const int kSaveSchemaVersion = 1;
const String kDefaultPlaylistTitle = 'radio 217 bangers';
const String kLiarPlaylistTitle = 'songs aarav pretended to hear';

enum MessageStatus {
  sent,
  delivered,
  read;

  static MessageStatus fromJson(String? raw) {
    return switch (raw) {
      'sent' => MessageStatus.sent,
      'delivered' => MessageStatus.delivered,
      'read' => MessageStatus.read,
      _ => MessageStatus.read,
    };
  }
}

class StoryClock {
  const StoryClock({
    required this.timeText,
    required this.dateText,
    this.isHighlighted = false,
  });

  final String timeText;
  final String dateText;
  final bool isHighlighted;

  static const StoryClock initial = StoryClock(
    timeText: '2:14 AM',
    dateText: 'Thu, 12 Nov',
  );

  StoryClock copyWith({
    String? timeText,
    String? dateText,
    bool? isHighlighted,
  }) {
    return StoryClock(
      timeText: timeText ?? this.timeText,
      dateText: dateText ?? this.dateText,
      isHighlighted: isHighlighted ?? this.isHighlighted,
    );
  }

  Map<String, dynamic> toJson() => {
        'timeText': timeText,
        'dateText': dateText,
        'isHighlighted': isHighlighted,
      };

  factory StoryClock.fromJson(Map<String, dynamic> json) {
    return StoryClock(
      timeText: json['timeText'] as String? ?? initial.timeText,
      dateText: json['dateText'] as String? ?? initial.dateText,
      isHighlighted: json['isHighlighted'] as bool? ?? false,
    );
  }

  @override
  bool operator ==(Object other) {
    return other is StoryClock &&
        other.timeText == timeText &&
        other.dateText == dateText &&
        other.isHighlighted == isHighlighted;
  }

  @override
  int get hashCode => Object.hash(timeText, dateText, isHighlighted);
}

class StoryMessage {
  const StoryMessage({
    required this.from,
    required this.text,
    this.typingMs = 0,
    this.delayMs = 0,
    this.sound,
    this.dateHeader,
    this.isDeletedHint = false,
    this.isUnavailable = false,
    this.isSilent = false,
  });

  final String from;
  final String text;
  final int typingMs;
  final int delayMs;
  final String? sound;
  final String? dateHeader;
  final bool isDeletedHint;
  final bool isUnavailable;
  final bool isSilent;

  factory StoryMessage.fromJson(Map<String, dynamic> json) {
    return StoryMessage(
      from: json['from'] as String,
      text: json['text'] as String? ?? '',
      typingMs: (json['typingMs'] as num?)?.toInt() ?? 0,
      delayMs: (json['delayMs'] as num?)?.toInt() ?? 0,
      sound: json['sound'] as String?,
      dateHeader: json['dateHeader'] as String?,
      isDeletedHint: json['isDeletedHint'] as bool? ?? false,
      isUnavailable: json['isUnavailable'] as bool? ?? false,
      isSilent: json['isSilent'] as bool? ?? false,
    );
  }
}

class StoryCondition {
  const StoryCondition({
    required this.type,
    this.key,
    this.value,
    this.itemId,
    this.puzzleId,
    this.conditions = const [],
  });

  final String type;
  final String? key;
  final dynamic value;
  final String? itemId;
  final String? puzzleId;
  final List<StoryCondition> conditions;

  factory StoryCondition.fromJson(Map<String, dynamic> json) {
    final rawNested = json['conditions'] as List<dynamic>?;
    return StoryCondition(
      type: json['type'] as String,
      key: json['key'] as String?,
      value: json['value'],
      itemId: json['itemId'] as String?,
      puzzleId: json['puzzleId'] as String?,
      conditions: rawNested == null
          ? const []
          : rawNested
              .map((e) => StoryCondition.fromJson(e as Map<String, dynamic>))
              .toList(growable: false),
    );
  }
}

class StoryEffect {
  const StoryEffect({
    required this.type,
    this.key,
    this.value,
    this.gain,
    this.lose,
    this.itemId,
    this.noteId,
    this.title,
    this.body,
    this.pinned = false,
    this.hidden = false,
    this.strikethroughLine,
    this.appendedLine,
    this.text,
    this.timeText,
    this.dateText,
    this.isHighlighted,
    this.chapter,
    this.endingId,
  });

  final String type;
  final String? key;
  final dynamic value;
  final String? gain;
  final String? lose;
  final String? itemId;
  final String? noteId;
  final String? title;
  final String? body;
  final bool pinned;
  final bool hidden;
  final String? strikethroughLine;
  final String? appendedLine;
  final String? text;
  final String? timeText;
  final String? dateText;
  final bool? isHighlighted;
  final int? chapter;
  final String? endingId;

  factory StoryEffect.fromJson(Map<String, dynamic> json) {
    return StoryEffect(
      type: json['type'] as String,
      key: json['key'] as String?,
      value: json['value'],
      gain: json['gain'] as String?,
      lose: json['lose'] as String?,
      itemId: json['itemId'] as String?,
      noteId: json['noteId'] as String? ?? json['id'] as String?,
      title: json['title'] as String?,
      body: json['body'] as String? ?? json['text'] as String?,
      pinned: json['pinned'] as bool? ?? false,
      hidden: json['hidden'] as bool? ?? false,
      strikethroughLine: json['strikethroughLine'] as String?,
      appendedLine: json['appendedLine'] as String?,
      text: json['text'] as String?,
      timeText: json['timeText'] as String?,
      dateText: json['dateText'] as String?,
      isHighlighted: json['isHighlighted'] as bool?,
      chapter: (json['chapter'] as num?)?.toInt(),
      endingId: json['endingId'] as String? ?? json['ending'] as String?,
    );
  }
}

class StoryChoice {
  const StoryChoice({
    required this.id,
    required this.text,
    this.effects = const [],
    this.next,
    this.conditions = const [],
    this.isSilence = false,
    this.silenceDelayMs,
  });

  final String id;
  final String text;
  final List<StoryEffect> effects;
  final String? next;
  final List<StoryCondition> conditions;
  final bool isSilence;
  final int? silenceDelayMs;

  factory StoryChoice.fromJson(Map<String, dynamic> json) {
    return StoryChoice(
      id: json['id'] as String,
      text: json['text'] as String,
      effects: _parseEffects(json['effects']),
      next: json['next'] as String?,
      conditions: _parseConditions(json['conditions']),
      isSilence: json['isSilence'] as bool? ?? false,
      silenceDelayMs: (json['silenceDelayMs'] as num?)?.toInt(),
    );
  }
}

class StoryNode {
  const StoryNode({
    required this.id,
    this.chat,
    this.messages = const [],
    this.choices = const [],
    this.timerMs,
    this.onTimeout,
    this.conditions = const [],
    this.effects = const [],
    this.next,
    this.puzzle,
    this.delayMs,
    this.sound,
    this.dateHeader,
    this.dateHeaderExpanded,
    this.onDateHeaderTapEffects = const [],
    this.onDateHeaderTapNext,
    this.ending,
  });

  final String id;
  final String? chat;
  final List<StoryMessage> messages;
  final List<StoryChoice> choices;
  final int? timerMs;
  final String? onTimeout;
  final List<StoryCondition> conditions;
  final List<StoryEffect> effects;
  final String? next;
  final String? puzzle;
  final int? delayMs;
  final String? sound;
  final String? dateHeader;
  final String? dateHeaderExpanded;
  final List<StoryEffect> onDateHeaderTapEffects;
  final String? onDateHeaderTapNext;
  final String? ending;

  factory StoryNode.fromJson(String id, Map<String, dynamic> json) {
    final rawMessages = json['messages'] as List<dynamic>? ?? const [];
    final rawChoices = json['choices'] as List<dynamic>? ?? const [];
    return StoryNode(
      id: id,
      chat: json['chat'] as String?,
      messages: rawMessages
          .map((e) => StoryMessage.fromJson(e as Map<String, dynamic>))
          .toList(growable: false),
      choices: rawChoices
          .map((e) => StoryChoice.fromJson(e as Map<String, dynamic>))
          .toList(growable: false),
      timerMs: (json['timerMs'] as num?)?.toInt(),
      onTimeout: json['onTimeout'] as String?,
      conditions: _parseConditions(json['conditions']),
      effects: _parseEffects(json['effects']),
      next: json['next'] as String?,
      puzzle: json['puzzle'] as String?,
      delayMs: (json['delayMs'] as num?)?.toInt(),
      sound: json['sound'] as String?,
      dateHeader: json['dateHeader'] as String?,
      dateHeaderExpanded: json['dateHeaderExpanded'] as String?,
      onDateHeaderTapEffects: _parseEffects(json['onDateHeaderTapEffects']),
      onDateHeaderTapNext: json['onDateHeaderTapNext'] as String?,
      ending: json['ending'] as String?,
    );
  }
}

class StoryChapter {
  const StoryChapter({
    required this.chapter,
    required this.start,
    required this.nodes,
    this.initialClock,
  });

  final int chapter;
  final String start;
  final Map<String, StoryNode> nodes;
  final StoryClock? initialClock;

  factory StoryChapter.fromJson(Map<String, dynamic> json) {
    final rawNodes = json['nodes'] as Map<String, dynamic>;
    final parsedNodes = <String, StoryNode>{};
    for (final entry in rawNodes.entries) {
      parsedNodes[entry.key] = StoryNode.fromJson(
        entry.key,
        entry.value as Map<String, dynamic>,
      );
    }
    return StoryChapter(
      chapter: (json['chapter'] as num).toInt(),
      start: json['start'] as String,
      nodes: parsedNodes,
      initialClock: json['initialClock'] is Map<String, dynamic>
          ? StoryClock.fromJson(json['initialClock'] as Map<String, dynamic>)
          : null,
    );
  }
}

class StoryItem {
  const StoryItem({
    required this.id,
    required this.app,
    required this.title,
    this.category = 'item',
    this.startsUnlocked = false,
    this.caption = '',
    this.body = '',
    this.dateLabel,
    this.albumId,
    this.lockedByPuzzle,
  });

  final String id;
  final String app;
  final String title;
  final String category;
  final bool startsUnlocked;
  final String caption;
  final String body;
  final String? dateLabel;
  final String? albumId;
  final String? lockedByPuzzle;

  factory StoryItem.fromJson(Map<String, dynamic> json) {
    return StoryItem(
      id: json['id'] as String,
      app: json['app'] as String,
      title: json['title'] as String,
      category: json['category'] as String? ?? 'item',
      startsUnlocked: json['startsUnlocked'] as bool? ?? false,
      caption: json['caption'] as String? ?? '',
      body: json['body'] as String? ?? '',
      dateLabel: json['dateLabel'] as String?,
      albumId: json['albumId'] as String?,
      lockedByPuzzle: json['lockedByPuzzle'] as String?,
    );
  }
}

class ItemCatalog {
  const ItemCatalog({
    required this.items,
    this.playlistTitle = kDefaultPlaylistTitle,
    this.playlistTracks = const [],
  });

  final Map<String, StoryItem> items;
  final String playlistTitle;
  final List<String> playlistTracks;

  static const ItemCatalog empty = ItemCatalog(items: {});

  bool containsId(String id) => items.containsKey(id);

  StoryItem? operator [](String id) => items[id];

  Set<String> get startingItemIds => items.values
      .where((item) => item.startsUnlocked)
      .map((item) => item.id)
      .toSet();

  factory ItemCatalog.fromJson(Map<String, dynamic> json) {
    final rawItems = json['items'] as List<dynamic>? ?? const [];
    final map = <String, StoryItem>{};
    for (final raw in rawItems) {
      final item = StoryItem.fromJson(raw as Map<String, dynamic>);
      map[item.id] = item;
    }
    final tunes = json['tunes'] as Map<String, dynamic>?;
    final tracks = (tunes?['tracks'] as List<dynamic>? ?? const [])
        .map((e) => e as String)
        .toList(growable: false);
    return ItemCatalog(
      items: map,
      playlistTitle:
          tunes?['playlistTitle'] as String? ?? kDefaultPlaylistTitle,
      playlistTracks: tracks,
    );
  }
}

class ChatMessageEntry {
  const ChatMessageEntry({
    required this.nodeId,
    required this.messageIndex,
    required this.from,
    required this.text,
    this.status = MessageStatus.read,
    this.dateHeader,
    this.isDeletedHint = false,
    this.isUnavailable = false,
    this.isSilence = false,
  });

  final String nodeId;
  final int messageIndex;
  final String from;
  final String text;
  final MessageStatus status;
  final String? dateHeader;
  final bool isDeletedHint;
  final bool isUnavailable;
  final bool isSilence;

  Map<String, dynamic> toJson() => {
        'nodeId': nodeId,
        'messageIndex': messageIndex,
        'from': from,
        'text': text,
        'status': status.name,
        if (dateHeader != null) 'dateHeader': dateHeader,
        if (isDeletedHint) 'isDeletedHint': true,
        if (isUnavailable) 'isUnavailable': true,
        if (isSilence) 'isSilence': true,
      };

  factory ChatMessageEntry.fromJson(Map<String, dynamic> json) {
    return ChatMessageEntry(
      nodeId: json['nodeId'] as String,
      messageIndex: (json['messageIndex'] as num).toInt(),
      from: json['from'] as String,
      text: json['text'] as String? ?? '',
      status: MessageStatus.fromJson(json['status'] as String?),
      dateHeader: json['dateHeader'] as String?,
      isDeletedHint: json['isDeletedHint'] as bool? ?? false,
      isUnavailable: json['isUnavailable'] as bool? ?? false,
      isSilence: json['isSilence'] as bool? ?? false,
    );
  }
}

class NoteEntry {
  const NoteEntry({
    required this.id,
    required this.title,
    required this.body,
    this.pinned = false,
    this.hidden = false,
    this.strikethroughLine,
    this.appendedLine,
  });

  final String id;
  final String title;
  final String body;
  final bool pinned;
  final bool hidden;
  final String? strikethroughLine;
  final String? appendedLine;

  NoteEntry copyWith({
    String? title,
    String? body,
    bool? pinned,
    bool? hidden,
    String? strikethroughLine,
    String? appendedLine,
  }) {
    return NoteEntry(
      id: id,
      title: title ?? this.title,
      body: body ?? this.body,
      pinned: pinned ?? this.pinned,
      hidden: hidden ?? this.hidden,
      strikethroughLine: strikethroughLine ?? this.strikethroughLine,
      appendedLine: appendedLine ?? this.appendedLine,
    );
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'title': title,
        'body': body,
        'pinned': pinned,
        'hidden': hidden,
        if (strikethroughLine != null) 'strikethroughLine': strikethroughLine,
        if (appendedLine != null) 'appendedLine': appendedLine,
      };

  factory NoteEntry.fromJson(Map<String, dynamic> json) {
    return NoteEntry(
      id: json['id'] as String,
      title: json['title'] as String? ?? '',
      body: json['body'] as String? ?? '',
      pinned: json['pinned'] as bool? ?? false,
      hidden: json['hidden'] as bool? ?? false,
      strikethroughLine: json['strikethroughLine'] as String?,
      appendedLine: json['appendedLine'] as String?,
    );
  }
}

/// Snapshot captured at the start of a chapter so replaying restores
/// the exact pre-chapter state and prevents honesty farming.
class ChapterSnapshot {
  const ChapterSnapshot({
    required this.chapter,
    required this.honesty,
    required this.flags,
    required this.ownedItems,
    required this.lostItems,
    required this.solvedPuzzles,
    required this.badgedApps,
    required this.appliedChoiceKeys,
    required this.appliedNodeEffectKeys,
    required this.chatHistory,
    required this.notes,
    required this.clock,
    required this.playlistTitle,
  });

  final int chapter;
  final int honesty;
  final Map<String, dynamic> flags;
  final Set<String> ownedItems;
  final Set<String> lostItems;
  final Set<String> solvedPuzzles;
  final Set<String> badgedApps;
  final Set<String> appliedChoiceKeys;
  final Set<String> appliedNodeEffectKeys;
  final Map<String, List<ChatMessageEntry>> chatHistory;
  final List<NoteEntry> notes;
  final StoryClock clock;
  final String playlistTitle;

  factory ChapterSnapshot.fromState(int chapter, GameState state) {
    return ChapterSnapshot(
      chapter: chapter,
      honesty: state.honesty,
      flags: Map<String, dynamic>.from(state.flags),
      ownedItems: Set<String>.from(state.ownedItems),
      lostItems: Set<String>.from(state.lostItems),
      solvedPuzzles: Set<String>.from(state.solvedPuzzles),
      badgedApps: Set<String>.from(state.badgedApps),
      appliedChoiceKeys: Set<String>.from(state.appliedChoiceKeys),
      appliedNodeEffectKeys: Set<String>.from(state.appliedNodeEffectKeys),
      chatHistory: {
        for (final entry in state.chatHistory.entries)
          entry.key: List<ChatMessageEntry>.from(entry.value),
      },
      notes: List<NoteEntry>.from(state.notes),
      clock: state.clock,
      playlistTitle: state.playlistTitle,
    );
  }

  Map<String, dynamic> toJson() => {
        'chapter': chapter,
        'honesty': honesty,
        'flags': flags,
        'ownedItems': ownedItems.toList(),
        'lostItems': lostItems.toList(),
        'solvedPuzzles': solvedPuzzles.toList(),
        'badgedApps': badgedApps.toList(),
        'appliedChoiceKeys': appliedChoiceKeys.toList(),
        'appliedNodeEffectKeys': appliedNodeEffectKeys.toList(),
        'chatHistory': {
          for (final entry in chatHistory.entries)
            entry.key: entry.value.map((e) => e.toJson()).toList(),
        },
        'notes': notes.map((e) => e.toJson()).toList(),
        'clock': clock.toJson(),
        'playlistTitle': playlistTitle,
      };

  factory ChapterSnapshot.fromJson(Map<String, dynamic> json) {
    return ChapterSnapshot(
      chapter: (json['chapter'] as num).toInt(),
      honesty: ((json['honesty'] as num?)?.toInt() ?? 0)
          .clamp(kMinHonesty, kMaxHonesty),
      flags: Map<String, dynamic>.from(
        json['flags'] as Map<String, dynamic>? ?? const {},
      ),
      ownedItems: _stringSet(json['ownedItems']),
      lostItems: _stringSet(json['lostItems']),
      solvedPuzzles: _stringSet(json['solvedPuzzles']),
      badgedApps: _stringSet(json['badgedApps']),
      appliedChoiceKeys: _stringSet(json['appliedChoiceKeys']),
      appliedNodeEffectKeys: _stringSet(json['appliedNodeEffectKeys']),
      chatHistory: _chatHistoryFromJson(json['chatHistory']),
      notes: (json['notes'] as List<dynamic>? ?? const [])
          .map((e) => NoteEntry.fromJson(e as Map<String, dynamic>))
          .toList(),
      clock: json['clock'] is Map<String, dynamic>
          ? StoryClock.fromJson(json['clock'] as Map<String, dynamic>)
          : StoryClock.initial,
      playlistTitle:
          json['playlistTitle'] as String? ?? kDefaultPlaylistTitle,
    );
  }
}

/// Complete persisted game state.
///
/// PRIVACY INVARIANT (GAME_SPEC.md Section 10 Decision 12):
/// There is intentionally NO field for the final typed message anywhere in
/// GameState or its JSON representation.
class GameState {
  const GameState({
    this.schemaVersion = kSaveSchemaVersion,
    this.currentChapter = 1,
    this.highestReachedChapter = 1,
    this.currentNodeId,
    this.nextMessageIndex = 0,
    this.honesty = 0,
    this.flags = const {},
    this.ownedItems = const {},
    this.lostItems = const {},
    this.solvedPuzzles = const {},
    this.badgedApps = const {},
    this.appliedChoiceKeys = const {},
    this.appliedNodeEffectKeys = const {},
    this.chatHistory = const {},
    this.notes = const [],
    this.clock = StoryClock.initial,
    this.playlistTitle = kDefaultPlaylistTitle,
    this.activeTimerNodeId,
    this.activeTimerDurationMs,
    this.pendingSilenceChoiceId,
    this.dateHeaderExpandedForNode = const {},
    this.completedChapters = const {},
    this.endingId,
    this.chapterStartSnapshots = const {},
  });

  final int schemaVersion;
  final int currentChapter;
  final int highestReachedChapter;
  final String? currentNodeId;
  final int nextMessageIndex;
  final int honesty;
  final Map<String, dynamic> flags;
  final Set<String> ownedItems;
  final Set<String> lostItems;
  final Set<String> solvedPuzzles;
  final Set<String> badgedApps;
  final Set<String> appliedChoiceKeys;
  final Set<String> appliedNodeEffectKeys;
  final Map<String, List<ChatMessageEntry>> chatHistory;
  final List<NoteEntry> notes;
  final StoryClock clock;
  final String playlistTitle;
  final String? activeTimerNodeId;
  final int? activeTimerDurationMs;
  final String? pendingSilenceChoiceId;
  final Set<String> dateHeaderExpandedForNode;
  final Set<int> completedChapters;
  final String? endingId;
  final Map<int, ChapterSnapshot> chapterStartSnapshots;

  factory GameState.fresh({ItemCatalog catalog = ItemCatalog.empty}) {
    return GameState(
      ownedItems: catalog.startingItemIds,
      playlistTitle: catalog.playlistTitle,
    );
  }

  GameState copyWith({
    int? schemaVersion,
    int? currentChapter,
    int? highestReachedChapter,
    Object? currentNodeId = _unset,
    int? nextMessageIndex,
    int? honesty,
    Map<String, dynamic>? flags,
    Set<String>? ownedItems,
    Set<String>? lostItems,
    Set<String>? solvedPuzzles,
    Set<String>? badgedApps,
    Set<String>? appliedChoiceKeys,
    Set<String>? appliedNodeEffectKeys,
    Map<String, List<ChatMessageEntry>>? chatHistory,
    List<NoteEntry>? notes,
    StoryClock? clock,
    String? playlistTitle,
    Object? activeTimerNodeId = _unset,
    Object? activeTimerDurationMs = _unset,
    Object? pendingSilenceChoiceId = _unset,
    Set<String>? dateHeaderExpandedForNode,
    Set<int>? completedChapters,
    Object? endingId = _unset,
    Map<int, ChapterSnapshot>? chapterStartSnapshots,
  }) {
    return GameState(
      schemaVersion: schemaVersion ?? this.schemaVersion,
      currentChapter: currentChapter ?? this.currentChapter,
      highestReachedChapter:
          highestReachedChapter ?? this.highestReachedChapter,
      currentNodeId: identical(currentNodeId, _unset)
          ? this.currentNodeId
          : currentNodeId as String?,
      nextMessageIndex: nextMessageIndex ?? this.nextMessageIndex,
      honesty: (honesty ?? this.honesty).clamp(kMinHonesty, kMaxHonesty),
      flags: flags ?? this.flags,
      ownedItems: ownedItems ?? this.ownedItems,
      lostItems: lostItems ?? this.lostItems,
      solvedPuzzles: solvedPuzzles ?? this.solvedPuzzles,
      badgedApps: badgedApps ?? this.badgedApps,
      appliedChoiceKeys: appliedChoiceKeys ?? this.appliedChoiceKeys,
      appliedNodeEffectKeys:
          appliedNodeEffectKeys ?? this.appliedNodeEffectKeys,
      chatHistory: chatHistory ?? this.chatHistory,
      notes: notes ?? this.notes,
      clock: clock ?? this.clock,
      playlistTitle: playlistTitle ?? this.playlistTitle,
      activeTimerNodeId: identical(activeTimerNodeId, _unset)
          ? this.activeTimerNodeId
          : activeTimerNodeId as String?,
      activeTimerDurationMs: identical(activeTimerDurationMs, _unset)
          ? this.activeTimerDurationMs
          : activeTimerDurationMs as int?,
      pendingSilenceChoiceId: identical(pendingSilenceChoiceId, _unset)
          ? this.pendingSilenceChoiceId
          : pendingSilenceChoiceId as String?,
      dateHeaderExpandedForNode:
          dateHeaderExpandedForNode ?? this.dateHeaderExpandedForNode,
      completedChapters: completedChapters ?? this.completedChapters,
      endingId:
          identical(endingId, _unset) ? this.endingId : endingId as String?,
      chapterStartSnapshots:
          chapterStartSnapshots ?? this.chapterStartSnapshots,
    );
  }

  Map<String, dynamic> toJson() => {
        'schemaVersion': schemaVersion,
        'currentChapter': currentChapter,
        'highestReachedChapter': highestReachedChapter,
        'currentNodeId': currentNodeId,
        'nextMessageIndex': nextMessageIndex,
        'honesty': honesty.clamp(kMinHonesty, kMaxHonesty),
        'flags': flags,
        'ownedItems': ownedItems.toList(),
        'lostItems': lostItems.toList(),
        'solvedPuzzles': solvedPuzzles.toList(),
        'badgedApps': badgedApps.toList(),
        'appliedChoiceKeys': appliedChoiceKeys.toList(),
        'appliedNodeEffectKeys': appliedNodeEffectKeys.toList(),
        'chatHistory': {
          for (final entry in chatHistory.entries)
            entry.key: entry.value.map((e) => e.toJson()).toList(),
        },
        'notes': notes.map((e) => e.toJson()).toList(),
        'clock': clock.toJson(),
        'playlistTitle': playlistTitle,
        'activeTimerNodeId': activeTimerNodeId,
        'activeTimerDurationMs': activeTimerDurationMs,
        'pendingSilenceChoiceId': pendingSilenceChoiceId,
        'dateHeaderExpandedForNode': dateHeaderExpandedForNode.toList(),
        'completedChapters': completedChapters.toList(),
        'endingId': endingId,
        'chapterStartSnapshots': {
          for (final entry in chapterStartSnapshots.entries)
            entry.key.toString(): entry.value.toJson(),
        },
      };

  factory GameState.fromJson(Map<String, dynamic> json) {
    final version = (json['schemaVersion'] as num?)?.toInt();
    if (version != kSaveSchemaVersion) {
      throw FormatException('Unsupported save schemaVersion: $version');
    }
    if (json['currentChapter'] is! num) {
      throw const FormatException('Missing or invalid currentChapter');
    }
    final rawSnapshots =
        json['chapterStartSnapshots'] as Map<String, dynamic>? ?? const {};
    final snapshots = <int, ChapterSnapshot>{};
    for (final entry in rawSnapshots.entries) {
      final key = int.parse(entry.key);
      snapshots[key] =
          ChapterSnapshot.fromJson(entry.value as Map<String, dynamic>);
    }

    return GameState(
      schemaVersion: version!,
      currentChapter: (json['currentChapter'] as num).toInt(),
      highestReachedChapter:
          (json['highestReachedChapter'] as num?)?.toInt() ??
              (json['currentChapter'] as num).toInt(),
      currentNodeId: json['currentNodeId'] as String?,
      nextMessageIndex: (json['nextMessageIndex'] as num?)?.toInt() ?? 0,
      honesty: ((json['honesty'] as num?)?.toInt() ?? 0)
          .clamp(kMinHonesty, kMaxHonesty),
      flags: Map<String, dynamic>.from(
        json['flags'] as Map<String, dynamic>? ?? const {},
      ),
      ownedItems: _stringSet(json['ownedItems']),
      lostItems: _stringSet(json['lostItems']),
      solvedPuzzles: _stringSet(json['solvedPuzzles']),
      badgedApps: _stringSet(json['badgedApps']),
      appliedChoiceKeys: _stringSet(json['appliedChoiceKeys']),
      appliedNodeEffectKeys: _stringSet(json['appliedNodeEffectKeys']),
      chatHistory: _chatHistoryFromJson(json['chatHistory']),
      notes: (json['notes'] as List<dynamic>? ?? const [])
          .map((e) => NoteEntry.fromJson(e as Map<String, dynamic>))
          .toList(),
      clock: json['clock'] is Map<String, dynamic>
          ? StoryClock.fromJson(json['clock'] as Map<String, dynamic>)
          : StoryClock.initial,
      playlistTitle:
          json['playlistTitle'] as String? ?? kDefaultPlaylistTitle,
      activeTimerNodeId: json['activeTimerNodeId'] as String?,
      activeTimerDurationMs: (json['activeTimerDurationMs'] as num?)?.toInt(),
      pendingSilenceChoiceId: json['pendingSilenceChoiceId'] as String?,
      dateHeaderExpandedForNode: _stringSet(json['dateHeaderExpandedForNode']),
      completedChapters: (json['completedChapters'] as List<dynamic>? ?? const [])
          .map((e) => (e as num).toInt())
          .toSet(),
      endingId: json['endingId'] as String?,
      chapterStartSnapshots: snapshots,
    );
  }
}

sealed class EngineEvent {
  const EngineEvent();
}

final class ToastEvent extends EngineEvent {
  const ToastEvent(this.message);
  final String message;
}

final class RippleEvent extends EngineEvent {
  const RippleEvent({
    this.gain,
    this.lose,
    required this.affectedApps,
    this.toastText = 'Something changed.',
  });

  final String? gain;
  final String? lose;
  final Set<String> affectedApps;
  final String toastText;
}

final class SoundEvent extends EngineEvent {
  const SoundEvent(this.soundId);
  final String soundId;
}

final class TimerStartedEvent extends EngineEvent {
  const TimerStartedEvent({
    required this.nodeId,
    required this.durationMs,
    required this.restartedOnResume,
  });

  final String nodeId;
  final int durationMs;
  final bool restartedOnResume;
}

final class TimerCancelledEvent extends EngineEvent {
  const TimerCancelledEvent(this.nodeId);
  final String nodeId;
}

final class ChapterEndedEvent extends EngineEvent {
  const ChapterEndedEvent(this.chapter);
  final int chapter;
}

final class EndingPlayedEvent extends EngineEvent {
  const EndingPlayedEvent(this.endingId);
  final String endingId;
}

final class WarningEvent extends EngineEvent {
  const WarningEvent(this.message);
  final String message;
}

class ReplayChapterResult {
  const ReplayChapterResult({
    required this.started,
    required this.requiresConfirmation,
    this.warning,
  });

  final bool started;
  final bool requiresConfirmation;
  final String? warning;
}

const Object _unset = Object();

List<StoryCondition> _parseConditions(dynamic raw) {
  if (raw is! List) return const [];
  return raw
      .map((e) => StoryCondition.fromJson(e as Map<String, dynamic>))
      .toList(growable: false);
}

List<StoryEffect> _parseEffects(dynamic raw) {
  if (raw is! List) return const [];
  return raw
      .map((e) => StoryEffect.fromJson(e as Map<String, dynamic>))
      .toList(growable: false);
}

Set<String> _stringSet(dynamic raw) {
  if (raw is! List) return <String>{};
  return raw.map((e) => e as String).toSet();
}

Map<String, List<ChatMessageEntry>> _chatHistoryFromJson(dynamic raw) {
  if (raw is! Map<String, dynamic>) return <String, List<ChatMessageEntry>>{};
  return {
    for (final entry in raw.entries)
      entry.key: (entry.value as List<dynamic>)
          .map((e) => ChatMessageEntry.fromJson(e as Map<String, dynamic>))
          .toList(),
  };
}
