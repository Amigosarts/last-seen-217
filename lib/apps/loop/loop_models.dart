import '../../engine/engine.dart';

/// Lightweight accessibility flags used by Loop until Settings UI (Prompt 4) is built.
class LoopAccessibilityState {
  const LoopAccessibilityState({
    this.timerOff = false,
    this.reducedMotion = false,
    this.vibrationOff = false,
    this.fasterMessages = false,
  });

  final bool timerOff;
  final bool reducedMotion;
  final bool vibrationOff;
  final bool fasterMessages;

  LoopAccessibilityState copyWith({
    bool? timerOff,
    bool? reducedMotion,
    bool? vibrationOff,
    bool? fasterMessages,
  }) {
    return LoopAccessibilityState(
      timerOff: timerOff ?? this.timerOff,
      reducedMotion: reducedMotion ?? this.reducedMotion,
      vibrationOff: vibrationOff ?? this.vibrationOff,
      fasterMessages: fasterMessages ?? this.fasterMessages,
    );
  }
}

/// Contact presentation metadata loaded from story JSON (never hardcoded story text).
class LoopContact {
  const LoopContact({
    required this.id,
    required this.name,
    required this.initials,
    this.subtitle = '',
  });

  final String id;
  final String name;
  final String initials;
  final String subtitle;

  factory LoopContact.fromJson(String id, Map<String, dynamic> json) {
    final name = json['name'] as String? ?? _fallbackName(id);
    final rawInitials = json['initials'] as String?;
    final initials = (rawInitials != null && rawInitials.trim().isNotEmpty)
        ? rawInitials.trim()
        : name.substring(0, 1).toUpperCase();
    return LoopContact(
      id: id,
      name: name,
      initials: initials,
      subtitle: json['subtitle'] as String? ?? '',
    );
  }

  factory LoopContact.fallback(String id) {
    final name = _fallbackName(id);
    return LoopContact(
      id: id,
      name: name,
      initials: name.isEmpty ? '?' : name.substring(0, 1).toUpperCase(),
    );
  }

  static String _fallbackName(String id) {
    if (id.isEmpty) return 'Chat';
    final clean = id.replaceAll('_', ' ');
    return clean[0].toUpperCase() + clean.substring(1);
  }
}

/// Summary row shown in the Loop chat list.
class LoopChatSummary {
  const LoopChatSummary({
    required this.chatId,
    required this.contact,
    required this.lastMessage,
    required this.timeText,
    required this.unreadCount,
    required this.orderSeq,
    this.isTyping = false,
    this.isLastDeletedHint = false,
    this.isLastUnavailable = false,
  });

  final String chatId;
  final LoopContact contact;
  final String lastMessage;
  final String timeText;
  final int unreadCount;
  final int orderSeq;
  final bool isTyping;
  final bool isLastDeletedHint;
  final bool isLastUnavailable;

  bool get hasUnread => unreadCount > 0;
}

/// UI-ready chat message with live status dot and expandable date header info.
class LoopDisplayMessage {
  const LoopDisplayMessage({
    required this.key,
    required this.entry,
    required this.status,
    required this.groupedWithPrevious,
    required this.groupedWithNext,
    this.dateHeaderExpandedText,
    this.isDateHeaderExpanded = false,
  });

  final String key;
  final ChatMessageEntry entry;
  final MessageStatus status;
  final bool groupedWithPrevious;
  final bool groupedWithNext;
  final String? dateHeaderExpandedText;
  final bool isDateHeaderExpanded;

  bool get isOutgoing => entry.from == 'aarav';
  bool get isSilence => entry.isSilence;
  bool get isSystem => entry.isDeletedHint || entry.isUnavailable;
}

/// Immutable snapshot driving Loop chat list & active chat screens.
class LoopViewState {
  const LoopViewState({
    this.isStoryLoaded = false,
    this.isLoading = false,
    this.loadError,
    this.activeChatId,
    this.chats = const [],
    this.messages = const [],
    this.choices = const [],
    this.isTypingInActiveChat = false,
    this.composingChoiceId,
    this.composingText = '',
    this.composingIsSilence = false,
    this.activeTimerNodeId,
    this.activeTimerDurationMs,
    this.timerRunId = 0,
    this.toastMessage,
    this.hasNewMessageWhileScrolledUp = false,
    this.messageRevision = 0,
    this.chapterEnded = false,
  });

  final bool isStoryLoaded;
  final bool isLoading;
  final String? loadError;
  final String? activeChatId;
  final List<LoopChatSummary> chats;
  final List<LoopDisplayMessage> messages;
  final List<StoryChoice> choices;
  final bool isTypingInActiveChat;
  final String? composingChoiceId;
  final String composingText;
  final bool composingIsSilence;
  final String? activeTimerNodeId;
  final int? activeTimerDurationMs;
  final int timerRunId;
  final String? toastMessage;
  final bool hasNewMessageWhileScrolledUp;
  final int messageRevision;
  final bool chapterEnded;

  bool get isComposing => composingChoiceId != null;

  bool get showTimerLine =>
      !isComposing &&
      activeTimerNodeId != null &&
      activeTimerDurationMs != null &&
      activeTimerDurationMs! > 0 &&
      choices.isNotEmpty;

  LoopChatSummary? get activeChatSummary {
    final id = activeChatId;
    if (id == null) return null;
    for (final chat in chats) {
      if (chat.chatId == id) return chat;
    }
    return null;
  }
}
