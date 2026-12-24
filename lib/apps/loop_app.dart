import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../app/pebble_app_id.dart';
import '../app/pebble_app_scaffold.dart';
import '../app/pebble_status_bar.dart';
import '../app/theme.dart';
import 'loop/loop_controller.dart';
import 'loop/loop_models.dart';
import 'loop/loop_widgets.dart';

/// Pebble OS Loop messaging app connected to the pure-Dart story engine.
///
/// Hosts both the chat list and active conversation screen with working back
/// navigation (active chat -> chat list -> Home). Debug-only test controls are
/// strictly gated behind [kDebugMode] and tree-shaken out of release builds.
class LoopAppScreen extends ConsumerStatefulWidget {
  const LoopAppScreen({super.key});

  @override
  ConsumerState<LoopAppScreen> createState() => _LoopAppScreenState();
}

class _LoopAppScreenState extends ConsumerState<LoopAppScreen> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      ref.read(loopControllerProvider.notifier).refreshOnResume();
    });
  }

  @override
  Widget build(BuildContext context) {
    final loopState = ref.watch(loopControllerProvider);
    final a11y = ref.watch(loopAccessibilityProvider);
    final activeChat = loopState.activeChatSummary;

    if (activeChat != null) {
      return PopScope(
        canPop: false,
        onPopInvokedWithResult: (didPop, _) {
          if (!didPop) {
            ref.read(loopControllerProvider.notifier).closeChat();
          }
        },
        child: LoopChatScreen(
          chat: activeChat,
          loopState: loopState,
          reducedMotion: a11y.reducedMotion,
          onBack: () => ref.read(loopControllerProvider.notifier).closeChat(),
        ),
      );
    }

    return _LoopChatListScreen(
      loopState: loopState,
      reducedMotion: a11y.reducedMotion,
    );
  }
}

class _LoopChatListScreen extends ConsumerWidget {
  const _LoopChatListScreen({
    required this.loopState,
    required this.reducedMotion,
  });

  final LoopViewState loopState;
  final bool reducedMotion;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final controller = ref.read(loopControllerProvider.notifier);
    final textTheme = Theme.of(context).textTheme;

    return PebbleAppScaffold(
      appId: PebbleAppId.loop,
      subtitle: 'Messages',
      body: Column(
        children: [
          if (kDebugMode)
            _DebugStoryBar(
              isLoaded: loopState.isStoryLoaded,
              isLoading: loopState.isLoading,
              onStartOrRestart: () => controller.startTestStory(
                restart: loopState.isStoryLoaded,
              ),
            ),
          if (loopState.loadError != null)
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 16, 20, 0),
              child: Text(
                loopState.loadError!,
                style: textTheme.bodyMedium?.copyWith(color: PebbleColors.lamp),
              ),
            ),
          Expanded(
            child: loopState.isLoading
                ? const Center(
                    child: SizedBox(
                      width: 24,
                      height: 24,
                      child: CircularProgressIndicator(
                        strokeWidth: 2,
                        color: PebbleColors.lamp,
                      ),
                    ),
                  )
                : loopState.chats.isEmpty
                    ? Center(
                        child: Padding(
                          padding: const EdgeInsets.all(24),
                          child: Text(
                            'No conversations yet.',
                            style: textTheme.bodyMedium?.copyWith(
                              color: PebbleColors.rain,
                            ),
                            textAlign: TextAlign.center,
                          ),
                        ),
                      )
                    : ListView.separated(
                        padding: const EdgeInsets.fromLTRB(16, 12, 16, 12),
                        itemCount: loopState.chats.length,
                        separatorBuilder: (_, _) => const SizedBox(height: 10),
                        itemBuilder: (context, index) {
                          final chat = loopState.chats[index];
                          return _ChatListTile(
                            key: ValueKey('chat_tile_${chat.chatId}'),
                            chat: chat,
                            reducedMotion: reducedMotion,
                            onTap: () => controller.openChat(chat.chatId),
                          );
                        },
                      ),
          ),
        ],
      ),
    );
  }
}

class _DebugStoryBar extends StatelessWidget {
  const _DebugStoryBar({
    required this.isLoaded,
    required this.isLoading,
    required this.onStartOrRestart,
  });

  final bool isLoaded;
  final bool isLoading;
  final VoidCallback onStartOrRestart;

  @override
  Widget build(BuildContext context) {
    final label = isLoaded ? 'Restart test chat' : 'Start test chat';
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.fromLTRB(16, 10, 16, 10),
      decoration: const BoxDecoration(
        color: PebbleColors.nightDeep,
        border: Border(
          bottom: BorderSide(color: PebbleColors.hairline, width: 1),
        ),
      ),
      child: Wrap(
        alignment: WrapAlignment.spaceBetween,
        crossAxisAlignment: WrapCrossAlignment.center,
        spacing: 8,
        runSpacing: 6,
        children: [
          Text(
            'DEBUG · TEST STORY',
            style: Theme.of(context).textTheme.labelMedium?.copyWith(
                  color: PebbleColors.rain,
                  letterSpacing: 0.7,
                ),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
          Semantics(
            button: true,
            label: label,
            child: TextButton.icon(
              onPressed: isLoading ? null : onStartOrRestart,
              style: TextButton.styleFrom(
                foregroundColor: PebbleColors.lamp,
                backgroundColor: PebbleColors.lampDim,
                minimumSize: const Size(48, 48),
                padding: const EdgeInsets.symmetric(horizontal: 14),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(14),
                ),
              ),
              icon: Icon(
                isLoaded ? Icons.refresh_rounded : Icons.play_arrow_rounded,
                size: 18,
              ),
              label: Text(
                label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _ChatListTile extends StatelessWidget {
  const _ChatListTile({
    super.key,
    required this.chat,
    required this.reducedMotion,
    required this.onTap,
  });

  final LoopChatSummary chat;
  final bool reducedMotion;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final preview = chat.isTyping
        ? 'typing...'
        : (chat.lastMessage.isEmpty ? 'Quiet right now' : chat.lastMessage);
    final italicPreview =
        chat.isTyping || chat.isLastDeletedHint || chat.isLastUnavailable;

    final semanticParts = <String>[
      chat.contact.name,
      chat.timeText,
      if (chat.hasUnread) '${chat.unreadCount} unread',
      preview,
    ];

    return Semantics(
      button: true,
      label: semanticParts.join(', '),
      excludeSemantics: true,
      child: Material(
        color: PebbleColors.slate.withValues(alpha: 0.9),
        borderRadius: BorderRadius.circular(20),
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(20),
          child: AnimatedContainer(
            duration: reducedMotion
                ? Duration.zero
                : const Duration(milliseconds: 220),
            constraints: const BoxConstraints(minHeight: 72),
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(20),
              border: Border.all(
                color: chat.hasUnread
                    ? PebbleColors.lamp.withValues(alpha: 0.42)
                    : PebbleColors.hairline,
                width: 1,
              ),
            ),
            child: Row(
              children: [
                LoopAvatar(
                  initials: chat.contact.initials,
                  size: 46,
                  accent: chat.hasUnread || chat.isTyping,
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Row(
                        children: [
                          Expanded(
                            child: Text(
                              chat.contact.name,
                              style: textTheme.titleMedium?.copyWith(
                                fontWeight: chat.hasUnread
                                    ? FontWeight.w700
                                    : FontWeight.w600,
                              ),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                          const SizedBox(width: 8),
                          Text(
                            chat.timeText,
                            style: textTheme.labelMedium?.copyWith(
                              color: chat.hasUnread
                                  ? PebbleColors.lamp
                                  : PebbleColors.rain,
                            ),
                            maxLines: 1,
                          ),
                        ],
                      ),
                      const SizedBox(height: 4),
                      Row(
                        children: [
                          Expanded(
                            child: Text(
                              preview,
                              style: textTheme.bodyMedium?.copyWith(
                                color: chat.hasUnread || chat.isTyping
                                    ? PebbleColors.mist
                                    : PebbleColors.rain,
                                fontStyle: italicPreview
                                    ? FontStyle.italic
                                    : FontStyle.normal,
                                fontWeight: chat.hasUnread
                                    ? FontWeight.w600
                                    : FontWeight.w400,
                              ),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                          if (chat.hasUnread) ...[
                            const SizedBox(width: 10),
                            Container(
                              width: 10,
                              height: 10,
                              decoration: const BoxDecoration(
                                color: PebbleColors.lamp,
                                shape: BoxShape.circle,
                              ),
                            ),
                          ],
                        ],
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// Active conversation view inside Loop.
class LoopChatScreen extends ConsumerStatefulWidget {
  const LoopChatScreen({
    super.key,
    required this.chat,
    required this.loopState,
    required this.reducedMotion,
    required this.onBack,
  });

  final LoopChatSummary chat;
  final LoopViewState loopState;
  final bool reducedMotion;
  final VoidCallback onBack;

  @override
  ConsumerState<LoopChatScreen> createState() => _LoopChatScreenState();
}

class _LoopChatScreenState extends ConsumerState<LoopChatScreen> {
  final ScrollController _scrollController = ScrollController();
  bool _isNearBottom = true;
  bool _showNewMessagePill = false;

  @override
  void initState() {
    super.initState();
    _scrollController.addListener(_onScroll);
    WidgetsBinding.instance.addPostFrameCallback((_) => _jumpToBottom());
  }

  @override
  void didUpdateWidget(covariant LoopChatScreen oldWidget) {
    super.didUpdateWidget(oldWidget);
    final newCount = widget.loopState.messages.length;
    final oldCount = oldWidget.loopState.messages.length;
    final typingAppeared = widget.loopState.isTypingInActiveChat &&
        !oldWidget.loopState.isTypingInActiveChat;
    final choicesAppeared = widget.loopState.choices.isNotEmpty &&
        oldWidget.loopState.choices.isEmpty;

    if (newCount > oldCount || typingAppeared || choicesAppeared) {
      if (_isNearBottom) {
        WidgetsBinding.instance.addPostFrameCallback((_) => _scrollToBottom());
      } else if (newCount > oldCount) {
        final lastIsIncoming = widget.loopState.messages.last.entry.from != 'aarav' &&
            !widget.loopState.messages.last.isSilence;
        if (lastIsIncoming && !_showNewMessagePill) {
          setState(() => _showNewMessagePill = true);
        }
      }
    }
  }

  @override
  void dispose() {
    _scrollController.removeListener(_onScroll);
    _scrollController.dispose();
    super.dispose();
  }

  void _onScroll() {
    if (!_scrollController.hasClients) return;
    final pos = _scrollController.position;
    final distanceFromBottom = pos.maxScrollExtent - pos.pixels;
    final near = distanceFromBottom <= 64;
    if (near != _isNearBottom || (near && _showNewMessagePill)) {
      setState(() {
        _isNearBottom = near;
        if (near) _showNewMessagePill = false;
      });
    }
  }

  void _jumpToBottom() {
    if (!_scrollController.hasClients) return;
    _scrollController.jumpTo(_scrollController.position.maxScrollExtent);
  }

  void _scrollToBottom() {
    if (!_scrollController.hasClients) return;
    final target = _scrollController.position.maxScrollExtent;
    if (widget.reducedMotion) {
      _scrollController.jumpTo(target);
    } else {
      _scrollController.animateTo(
        target,
        duration: const Duration(milliseconds: 220),
        curve: Curves.easeOutCubic,
      );
    }
    if (_showNewMessagePill) {
      setState(() => _showNewMessagePill = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final controller = ref.read(loopControllerProvider.notifier);
    final messages = widget.loopState.messages;
    final showReplies =
        widget.loopState.choices.isNotEmpty || widget.loopState.isComposing;
    final subtitle = widget.loopState.isTypingInActiveChat
        ? 'typing...'
        : widget.chat.contact.subtitle;

    return Scaffold(
      backgroundColor: PebbleColors.night,
      body: SafeArea(
        child: Column(
          children: [
            const PebbleStatusBar(),
            _ChatHeader(
              contact: widget.chat.contact,
              subtitle: subtitle,
              isTyping: widget.loopState.isTypingInActiveChat,
              onBack: widget.onBack,
              onDebugRestart: kDebugMode
                  ? () => controller.startTestStory(restart: true)
                  : null,
            ),
            const Divider(),
            Expanded(
              child: Stack(
                children: [
                  GestureDetector(
                    behavior: HitTestBehavior.translucent,
                    onTap: controller.skipTyping,
                    child: ListView.builder(
                      controller: _scrollController,
                      padding: const EdgeInsets.only(top: 10, bottom: 20),
                      itemCount: messages.length +
                          (widget.loopState.isTypingInActiveChat ? 1 : 0),
                      itemBuilder: (context, index) {
                        if (index == messages.length) {
                          return LoopTypingIndicator(
                            contactName: widget.chat.contact.name,
                            reducedMotion: widget.reducedMotion,
                          );
                        }
                        final item = messages[index];
                        return Column(
                          key: ValueKey(item.key),
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            if (item.entry.dateHeader != null)
                              LoopDateHeader(
                                text: item.entry.dateHeader!,
                                expandedText: item.dateHeaderExpandedText,
                                isExpanded: item.isDateHeaderExpanded,
                                reducedMotion: widget.reducedMotion,
                                onTap: item.dateHeaderExpandedText != null
                                    ? () => controller.tapDateHeader(
                                          item.entry.nodeId,
                                        )
                                    : null,
                              ),
                            if (item.isSystem)
                              LoopSystemLine(entry: item.entry)
                            else
                              LoopMessageBubble(
                                message: item,
                                senderLabel: widget.chat.contact.name,
                              ),
                          ],
                        );
                      },
                    ),
                  ),
                  if (widget.loopState.toastMessage != null)
                    Positioned(
                      top: 12,
                      left: 24,
                      right: 24,
                      child: Center(
                        child: Semantics(
                          liveRegion: true,
                          label: widget.loopState.toastMessage!,
                          child: Material(
                            color: PebbleColors.slateSoft.withValues(alpha: 0.96),
                            borderRadius: BorderRadius.circular(99),
                            child: InkWell(
                              onTap: controller.dismissToast,
                              borderRadius: BorderRadius.circular(99),
                              child: Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 16,
                                  vertical: 9,
                                ),
                                decoration: BoxDecoration(
                                  borderRadius: BorderRadius.circular(99),
                                  border: Border.all(
                                    color: PebbleColors.lamp
                                        .withValues(alpha: 0.45),
                                  ),
                                ),
                                child: Text(
                                  widget.loopState.toastMessage!,
                                  style: Theme.of(context)
                                      .textTheme
                                      .labelMedium
                                      ?.copyWith(color: PebbleColors.mist),
                                  textAlign: TextAlign.center,
                                ),
                              ),
                            ),
                          ),
                        ),
                      ),
                    ),
                  if (_showNewMessagePill)
                    Positioned(
                      bottom: 12,
                      left: 0,
                      right: 0,
                      child: Center(
                        child: Semantics(
                          button: true,
                          label: 'Jump to new message',
                          child: Material(
                            color: PebbleColors.lamp,
                            borderRadius: BorderRadius.circular(99),
                            elevation: 2,
                            child: InkWell(
                              onTap: _scrollToBottom,
                              borderRadius: BorderRadius.circular(99),
                              child: ConstrainedBox(
                                constraints: const BoxConstraints(
                                  minHeight: 48,
                                  minWidth: 48,
                                ),
                                child: Padding(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 16,
                                    vertical: 10,
                                  ),
                                  child: Row(
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      const Icon(
                                        Icons.arrow_downward_rounded,
                                        size: 16,
                                        color: PebbleColors.lampText,
                                      ),
                                      const SizedBox(width: 6),
                                      Text(
                                        'New message',
                                        style: Theme.of(context)
                                            .textTheme
                                            .labelLarge
                                            ?.copyWith(
                                              color: PebbleColors.lampText,
                                              fontSize: 13,
                                            ),
                                      ),
                                    ],
                                  ),
                                ),
                              ),
                            ),
                          ),
                        ),
                      ),
                    ),
                ],
              ),
            ),
            if (showReplies)
              LoopReplyTray(
                choices: widget.loopState.choices,
                isComposing: widget.loopState.isComposing,
                composingText: widget.loopState.composingText,
                composingIsSilence: widget.loopState.composingIsSilence,
                showTimerLine: widget.loopState.showTimerLine,
                timerDurationMs: widget.loopState.activeTimerDurationMs,
                timerRunId: widget.loopState.timerRunId,
                reducedMotion: widget.reducedMotion,
                onSelectChoice: controller.selectChoice,
              )
            else if (widget.loopState.chapterEnded)
              Container(
                width: double.infinity,
                padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 14),
                decoration: const BoxDecoration(
                  color: PebbleColors.nightDeep,
                  border: Border(
                    top: BorderSide(color: PebbleColors.hairline, width: 1),
                  ),
                ),
                child: Text(
                  'End of test chat',
                  style: Theme.of(context).textTheme.labelMedium?.copyWith(
                        color: PebbleColors.rain,
                      ),
                  textAlign: TextAlign.center,
                ),
              ),
          ],
        ),
      ),
    );
  }
}

class _ChatHeader extends StatelessWidget {
  const _ChatHeader({
    required this.contact,
    required this.subtitle,
    required this.isTyping,
    required this.onBack,
    this.onDebugRestart,
  });

  final LoopContact contact;
  final String subtitle;
  final bool isTyping;
  final VoidCallback onBack;
  final VoidCallback? onDebugRestart;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;

    return Padding(
      padding: const EdgeInsets.fromLTRB(8, 4, 12, 10),
      child: Row(
        children: [
          Semantics(
            button: true,
            label: 'Back to messages',
            child: IconButton(
              constraints: const BoxConstraints(minWidth: 48, minHeight: 48),
              onPressed: onBack,
              icon: const Icon(
                Icons.arrow_back_rounded,
                color: PebbleColors.mist,
              ),
            ),
          ),
          const SizedBox(width: 4),
          LoopAvatar(
            initials: contact.initials,
            size: 38,
            accent: isTyping,
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  contact.name,
                  style: textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.w700,
                  ),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
                if (subtitle.isNotEmpty)
                  Text(
                    subtitle,
                    style: textTheme.labelMedium?.copyWith(
                      color: isTyping ? PebbleColors.lamp : PebbleColors.rain,
                      fontStyle: isTyping ? FontStyle.italic : FontStyle.normal,
                    ),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
              ],
            ),
          ),
          if (onDebugRestart != null)
            Semantics(
              button: true,
              label: 'Restart test chat',
              child: IconButton(
                constraints: const BoxConstraints(minWidth: 48, minHeight: 48),
                tooltip: 'Restart test chat',
                onPressed: onDebugRestart,
                icon: const Icon(
                  Icons.refresh_rounded,
                  color: PebbleColors.rain,
                ),
              ),
            ),
        ],
      ),
    );
  }
}
