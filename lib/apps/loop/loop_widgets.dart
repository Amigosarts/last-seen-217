import 'package:material_ui/material_ui.dart';

import '../../app/theme.dart';
import '../../engine/engine.dart';
import 'loop_models.dart';

/// Original soft-rounded geometric monogram avatar for Loop contacts.
/// Intentionally distinct from circular chat avatars in real messaging apps.
class LoopAvatar extends StatelessWidget {
  const LoopAvatar({
    super.key,
    required this.initials,
    this.size = 44,
    this.accent = false,
  });

  final String initials;
  final double size;
  final bool accent;

  @override
  Widget build(BuildContext context) {
    return ExcludeSemantics(
      child: Container(
        width: size,
        height: size,
        decoration: BoxDecoration(
          color: accent ? PebbleColors.lampDim : PebbleColors.slateSoft,
          borderRadius: BorderRadius.circular(size * 0.34),
          border: Border.all(
            color: accent
                ? PebbleColors.lamp.withValues(alpha: 0.55)
                : PebbleColors.hairline,
            width: 1,
          ),
        ),
        alignment: Alignment.center,
        child: Text(
          initials,
          style: Theme.of(context).textTheme.titleMedium?.copyWith(
                color: accent ? PebbleColors.lamp : PebbleColors.mist,
                fontWeight: FontWeight.w700,
                fontSize: size * 0.38,
              ),
          maxLines: 1,
        ),
      ),
    );
  }
}

/// Dot-based message status indicator defined in GAME_SPEC.md Section 3.
/// - sent: hollow dot
/// - delivered: filled dot
/// - read: filled dot with outer ring
/// Never uses ticks.
class LoopStatusDot extends StatelessWidget {
  const LoopStatusDot({
    super.key,
    required this.status,
    this.color = PebbleColors.lampText,
    this.size = 11,
  });

  final MessageStatus status;
  final Color color;
  final double size;

  @override
  Widget build(BuildContext context) {
    final label = switch (status) {
      MessageStatus.sent => 'sent',
      MessageStatus.delivered => 'delivered',
      MessageStatus.read => 'read',
    };

    return Semantics(
      label: label,
      child: SizedBox(
        width: size,
        height: size,
        child: CustomPaint(
          painter: _StatusDotPainter(status: status, color: color),
        ),
      ),
    );
  }
}

class _StatusDotPainter extends CustomPainter {
  const _StatusDotPainter({
    required this.status,
    required this.color,
  });

  final MessageStatus status;
  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);
    final outerRadius = size.shortestSide * 0.42;

    switch (status) {
      case MessageStatus.sent:
        final ring = Paint()
          ..color = color.withValues(alpha: 0.72)
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1.4;
        canvas.drawCircle(center, outerRadius * 0.85, ring);

      case MessageStatus.delivered:
        final fill = Paint()
          ..color = color.withValues(alpha: 0.85)
          ..style = PaintingStyle.fill;
        canvas.drawCircle(center, outerRadius * 0.82, fill);

      case MessageStatus.read:
        final ring = Paint()
          ..color = color.withValues(alpha: 0.9)
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1.3;
        final inner = Paint()
          ..color = color
          ..style = PaintingStyle.fill;
        canvas.drawCircle(center, outerRadius, ring);
        canvas.drawCircle(center, outerRadius * 0.48, inner);
    }
  }

  @override
  bool shouldRepaint(covariant _StatusDotPainter oldDelegate) {
    return oldDelegate.status != status || oldDelegate.color != color;
  }
}

/// Centered date divider pill. Supports calm tap-to-expand dates with >= 48 dp height.
class LoopDateHeader extends StatelessWidget {
  const LoopDateHeader({
    super.key,
    required this.text,
    this.expandedText,
    required this.isExpanded,
    required this.reducedMotion,
    this.onTap,
  });

  final String text;
  final String? expandedText;
  final bool isExpanded;
  final bool reducedMotion;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final tappable = expandedText != null && onTap != null;
    final shownText = (isExpanded && expandedText != null) ? expandedText! : text;
    final labelStyle = Theme.of(context).textTheme.labelMedium?.copyWith(
          color: (isExpanded && expandedText != null)
              ? PebbleColors.lamp
              : PebbleColors.rain,
          letterSpacing: 0.4,
        );

    final pill = AnimatedContainer(
      duration: reducedMotion
          ? Duration.zero
          : const Duration(milliseconds: 220),
      curve: Curves.easeOutCubic,
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 7),
      decoration: BoxDecoration(
        color: (isExpanded && expandedText != null)
            ? PebbleColors.lampDim
            : PebbleColors.slate.withValues(alpha: 0.72),
        borderRadius: BorderRadius.circular(99),
        border: Border.all(
          color: (isExpanded && expandedText != null)
              ? PebbleColors.lamp.withValues(alpha: 0.45)
              : PebbleColors.hairline,
          width: 1,
        ),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Flexible(
            child: Text(
              shownText,
              style: labelStyle,
              textAlign: TextAlign.center,
            ),
          ),
          if (tappable && !isExpanded) ...[
            const SizedBox(width: 6),
            Icon(
              Icons.unfold_more_rounded,
              size: 14,
              color: PebbleColors.rain.withValues(alpha: 0.85),
            ),
          ],
        ],
      ),
    );

    if (!tappable) {
      return Padding(
        padding: const EdgeInsets.symmetric(vertical: 12),
        child: Center(
          child: Semantics(
            header: true,
            label: 'Date $shownText',
            child: pill,
          ),
        ),
      );
    }

    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: Center(
        child: Semantics(
          button: true,
          label: isExpanded
              ? 'Date $shownText'
              : 'Date $shownText, tap to show full date',
          child: InkWell(
            onTap: onTap,
            borderRadius: BorderRadius.circular(99),
            child: ConstrainedBox(
              constraints: const BoxConstraints(minHeight: 48, minWidth: 48),
              child: Center(
                widthFactor: 1,
                child: pill,
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// System status lines inside the conversation ("deleted a message" / "unavailable").
class LoopSystemLine extends StatelessWidget {
  const LoopSystemLine({
    super.key,
    required this.entry,
  });

  final ChatMessageEntry entry;

  @override
  Widget build(BuildContext context) {
    final isUnavailable = entry.isUnavailable;
    final textStyle = Theme.of(context).textTheme.bodyMedium?.copyWith(
          color: PebbleColors.rain,
          fontStyle: FontStyle.italic,
          fontSize: 13,
        );

    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 16),
      child: Center(
        child: Semantics(
          label: entry.text,
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
            decoration: BoxDecoration(
              color: isUnavailable
                  ? PebbleColors.nightDeep.withValues(alpha: 0.9)
                  : PebbleColors.slate.withValues(alpha: 0.42),
              borderRadius: BorderRadius.circular(14),
              border: Border.all(
                color: PebbleColors.rain.withValues(
                  alpha: isUnavailable ? 0.36 : 0.22,
                ),
                width: 1,
              ),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(
                  isUnavailable
                      ? Icons.remove_circle_outline_rounded
                      : Icons.radio_button_unchecked_rounded,
                  size: 14,
                  color: PebbleColors.rain.withValues(alpha: 0.8),
                ),
                const SizedBox(width: 8),
                Flexible(
                  child: Text(
                    entry.text,
                    style: textStyle,
                    textAlign: TextAlign.center,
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

/// Message bubble with grouped corners, warm outgoing lamp tint, and quiet silence pill.
class LoopMessageBubble extends StatelessWidget {
  const LoopMessageBubble({
    super.key,
    required this.message,
    required this.senderLabel,
  });

  final LoopDisplayMessage message;
  final String senderLabel;

  @override
  Widget build(BuildContext context) {
    final entry = message.entry;
    final topPad = message.groupedWithPrevious ? 3.0 : 12.0;

    if (message.isSilence) {
      return Padding(
        padding: EdgeInsets.fromLTRB(48, topPad, 16, 2),
        child: Align(
          alignment: Alignment.centerRight,
          child: Semantics(
            label: 'You chose to say nothing',
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 9),
              decoration: BoxDecoration(
                color: Colors.transparent,
                borderRadius: BorderRadius.circular(18),
                border: Border.all(
                  color: PebbleColors.rain.withValues(alpha: 0.42),
                  width: 1,
                ),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(
                    Icons.circle_outlined,
                    size: 11,
                    color: PebbleColors.rain.withValues(alpha: 0.7),
                  ),
                  const SizedBox(width: 7),
                  Flexible(
                    child: Text(
                      entry.text,
                      style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                            color: PebbleColors.rain,
                            fontStyle: FontStyle.italic,
                          ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      );
    }

    final isOut = message.isOutgoing;
    const outerRadius = 20.0;
    const innerRadius = 7.0;
    final borderRadius = isOut
        ? BorderRadius.only(
            topLeft: const Radius.circular(outerRadius),
            bottomLeft: const Radius.circular(outerRadius),
            topRight: Radius.circular(
              message.groupedWithPrevious ? innerRadius : outerRadius,
            ),
            bottomRight: Radius.circular(
              message.groupedWithNext ? innerRadius : 6.0,
            ),
          )
        : BorderRadius.only(
            topRight: const Radius.circular(outerRadius),
            bottomRight: const Radius.circular(outerRadius),
            topLeft: Radius.circular(
              message.groupedWithPrevious ? innerRadius : outerRadius,
            ),
            bottomLeft: Radius.circular(
              message.groupedWithNext ? innerRadius : 6.0,
            ),
          );

    final bgColor = isOut
        ? PebbleColors.lamp
        : PebbleColors.slate.withValues(alpha: 0.94);
    final fgColor = isOut ? PebbleColors.lampText : PebbleColors.mist;
    final maxBubbleWidth = MediaQuery.sizeOf(context).width * 0.78;

    return Padding(
      padding: EdgeInsets.fromLTRB(
        isOut ? 48 : 16,
        topPad,
        isOut ? 16 : 48,
        0,
      ),
      child: Align(
        alignment: isOut ? Alignment.centerRight : Alignment.centerLeft,
        child: Semantics(
          label: isOut
              ? 'You said: ${entry.text}, ${_statusWord(message.status)}'
              : '$senderLabel said: ${entry.text}',
          excludeSemantics: true,
          child: ConstrainedBox(
            constraints: BoxConstraints(maxWidth: maxBubbleWidth),
            child: Container(
              padding: EdgeInsets.fromLTRB(14, 10, isOut ? 11 : 14, 10),
              decoration: BoxDecoration(
                color: bgColor,
                borderRadius: borderRadius,
                border: isOut
                    ? null
                    : Border.all(
                        color: PebbleColors.hairline,
                        width: 1,
                      ),
              ),
              child: isOut
                  ? Wrap(
                      alignment: WrapAlignment.end,
                      crossAxisAlignment: WrapCrossAlignment.end,
                      spacing: 8,
                      runSpacing: 4,
                      children: [
                        Text(
                          entry.text,
                          style:
                              Theme.of(context).textTheme.bodyLarge?.copyWith(
                                    color: fgColor,
                                    height: 1.35,
                                  ),
                        ),
                        Padding(
                          padding: const EdgeInsets.only(bottom: 3),
                          child: LoopStatusDot(
                            status: message.status,
                            color: PebbleColors.lampText,
                            size: 11,
                          ),
                        ),
                      ],
                    )
                  : Text(
                      entry.text,
                      style: Theme.of(context).textTheme.bodyLarge?.copyWith(
                            color: fgColor,
                            height: 1.35,
                          ),
                    ),
            ),
          ),
        ),
      ),
    );
  }

  String _statusWord(MessageStatus status) => switch (status) {
        MessageStatus.sent => 'sent',
        MessageStatus.delivered => 'delivered',
        MessageStatus.read => 'read',
      };
}

/// Calm three-dot typing indicator that respects reduced motion.
class LoopTypingIndicator extends StatefulWidget {
  const LoopTypingIndicator({
    super.key,
    required this.contactName,
    required this.reducedMotion,
  });

  final String contactName;
  final bool reducedMotion;

  @override
  State<LoopTypingIndicator> createState() => _LoopTypingIndicatorState();
}

class _LoopTypingIndicatorState extends State<LoopTypingIndicator>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1200),
    );
    if (!widget.reducedMotion) {
      _controller.repeat();
    }
  }

  @override
  void didUpdateWidget(covariant LoopTypingIndicator oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.reducedMotion && _controller.isAnimating) {
      _controller.stop();
    } else if (!widget.reducedMotion && !_controller.isAnimating) {
      _controller.repeat();
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 12, 48, 4),
      child: Align(
        alignment: Alignment.centerLeft,
        child: Semantics(
          liveRegion: true,
          label: '${widget.contactName} is typing',
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
            decoration: BoxDecoration(
              color: PebbleColors.slate.withValues(alpha: 0.9),
              borderRadius: const BorderRadius.only(
                topLeft: Radius.circular(20),
                topRight: Radius.circular(20),
                bottomRight: Radius.circular(20),
                bottomLeft: Radius.circular(6),
              ),
              border: Border.all(color: PebbleColors.hairline),
            ),
            child: AnimatedBuilder(
              animation: _controller,
              builder: (context, _) {
                return Row(
                  mainAxisSize: MainAxisSize.min,
                  children: List.generate(3, (index) {
                    final double opacity;
                    if (widget.reducedMotion) {
                      opacity = 0.55 + (index == 1 ? 0.25 : 0.0);
                    } else {
                      final phase = (_controller.value + (1 - index * 0.22)) % 1.0;
                      final wave = (1 - (phase - 0.5).abs() * 2).clamp(0.0, 1.0);
                      opacity = 0.28 + wave * 0.67;
                    }
                    return Padding(
                      padding: EdgeInsets.only(right: index < 2 ? 5 : 0),
                      child: Container(
                        width: 6,
                        height: 6,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          color: PebbleColors.mist.withValues(alpha: opacity),
                        ),
                      ),
                    );
                  }),
                );
              },
            ),
          ),
        ),
      ),
    );
  }
}

/// Calm shrinking line for timed replies. Intentionally displays NO number.
class LoopTimerLine extends StatefulWidget {
  const LoopTimerLine({
    super.key,
    required this.durationMs,
    required this.runId,
  });

  final int durationMs;
  final int runId;

  @override
  State<LoopTimerLine> createState() => _LoopTimerLineState();
}

class _LoopTimerLineState extends State<LoopTimerLine>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: Duration(milliseconds: widget.durationMs),
    )..forward();
  }

  @override
  void didUpdateWidget(covariant LoopTimerLine oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.runId != widget.runId ||
        oldWidget.durationMs != widget.durationMs) {
      _controller
        ..duration = Duration(milliseconds: widget.durationMs)
        ..forward(from: 0);
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Semantics(
      label: 'Timed reply',
      child: Padding(
        padding: const EdgeInsets.fromLTRB(20, 0, 20, 10),
        child: Container(
          height: 3,
          width: double.infinity,
          decoration: BoxDecoration(
            color: PebbleColors.rain.withValues(alpha: 0.2),
            borderRadius: BorderRadius.circular(99),
          ),
          child: AnimatedBuilder(
            animation: _controller,
            builder: (context, _) {
              final remaining = (1.0 - _controller.value).clamp(0.0, 1.0);
              return Align(
                alignment: Alignment.centerLeft,
                child: FractionallySizedBox(
                  widthFactor: remaining,
                  heightFactor: 1,
                  child: DecoratedBox(
                    decoration: BoxDecoration(
                      color: PebbleColors.lamp.withValues(alpha: 0.85),
                      borderRadius: BorderRadius.circular(99),
                    ),
                  ),
                ),
              );
            },
          ),
        ),
      ),
    );
  }
}

/// Bottom tray presenting 2 to 3 reply options, or the active reply typing itself out.
class LoopReplyTray extends StatelessWidget {
  const LoopReplyTray({
    super.key,
    required this.choices,
    required this.isComposing,
    required this.composingText,
    required this.composingIsSilence,
    required this.showTimerLine,
    required this.timerDurationMs,
    required this.timerRunId,
    required this.reducedMotion,
    required this.onSelectChoice,
  });

  final List<StoryChoice> choices;
  final bool isComposing;
  final String composingText;
  final bool composingIsSilence;
  final bool showTimerLine;
  final int? timerDurationMs;
  final int timerRunId;
  final bool reducedMotion;
  final ValueChanged<String> onSelectChoice;

  @override
  Widget build(BuildContext context) {
    return AnimatedSize(
      duration: reducedMotion
          ? Duration.zero
          : const Duration(milliseconds: 180),
      curve: Curves.easeOutCubic,
      alignment: Alignment.bottomCenter,
      child: Container(
        width: double.infinity,
        decoration: const BoxDecoration(
          color: PebbleColors.nightDeep,
          border: Border(
            top: BorderSide(color: PebbleColors.hairline, width: 1),
          ),
        ),
        padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
        child: isComposing
            ? _ComposingStrip(
                text: composingText,
                isSilence: composingIsSilence,
              )
            : ConstrainedBox(
                constraints: BoxConstraints(
                  maxHeight: MediaQuery.sizeOf(context).height * 0.46,
                ),
                child: SingleChildScrollView(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      if (showTimerLine && timerDurationMs != null)
                        LoopTimerLine(
                          durationMs: timerDurationMs!,
                          runId: timerRunId,
                        ),
                      for (var i = 0; i < choices.length; i++) ...[
                        if (i > 0) const SizedBox(height: 8),
                        _ReplyOptionButton(
                          choice: choices[i],
                          onTap: () => onSelectChoice(choices[i].id),
                        ),
                      ],
                    ],
                  ),
                ),
              ),
      ),
    );
  }
}

class _ComposingStrip extends StatelessWidget {
  const _ComposingStrip({
    required this.text,
    required this.isSilence,
  });

  final String text;
  final bool isSilence;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      liveRegion: true,
      label: isSilence ? 'Staying silent' : 'Typing reply: $text',
      child: Container(
        width: double.infinity,
        constraints: const BoxConstraints(minHeight: 48),
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
        decoration: BoxDecoration(
          color: isSilence
              ? Colors.transparent
              : PebbleColors.slate.withValues(alpha: 0.9),
          borderRadius: BorderRadius.circular(18),
          border: Border.all(
            color: isSilence
                ? PebbleColors.rain.withValues(alpha: 0.4)
                : PebbleColors.lamp.withValues(alpha: 0.4),
          ),
        ),
        child: Row(
          children: [
            Expanded(
              child: Text(
                text.isEmpty ? '...' : text,
                style: Theme.of(context).textTheme.bodyLarge?.copyWith(
                      color: isSilence ? PebbleColors.rain : PebbleColors.mist,
                      fontStyle: isSilence ? FontStyle.italic : FontStyle.normal,
                    ),
              ),
            ),
            if (!isSilence)
              Container(
                width: 2,
                height: 18,
                color: PebbleColors.lamp.withValues(alpha: 0.85),
              ),
          ],
        ),
      ),
    );
  }
}

class _ReplyOptionButton extends StatelessWidget {
  const _ReplyOptionButton({
    required this.choice,
    required this.onTap,
  });

  final StoryChoice choice;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final isSilence = choice.isSilence;
    final bgColor = isSilence
        ? Colors.transparent
        : PebbleColors.slateSoft.withValues(alpha: 0.9);
    final borderColor = isSilence
        ? PebbleColors.rain.withValues(alpha: 0.42)
        : PebbleColors.hairline;
    final textStyle = Theme.of(context).textTheme.bodyLarge?.copyWith(
          color: isSilence ? PebbleColors.rain : PebbleColors.mist,
          fontStyle: isSilence ? FontStyle.italic : FontStyle.normal,
          fontWeight: isSilence ? FontWeight.w500 : FontWeight.w600,
          height: 1.3,
        );

    return Semantics(
      button: true,
      label: isSilence
          ? 'Stay silent: ${choice.text}'
          : 'Reply: ${choice.text}',
      child: Material(
        color: bgColor,
        borderRadius: BorderRadius.circular(18),
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(18),
          child: Container(
            width: double.infinity,
            constraints: const BoxConstraints(minHeight: 48),
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(18),
              border: Border.all(color: borderColor, width: 1),
            ),
            child: Row(
              children: [
                if (isSilence) ...[
                  Icon(
                    Icons.circle_outlined,
                    size: 14,
                    color: PebbleColors.rain.withValues(alpha: 0.78),
                  ),
                  const SizedBox(width: 8),
                ],
                Expanded(
                  child: Text(
                    choice.text,
                    style: textStyle,
                  ),
                ),
                if (!isSilence) ...[
                  const SizedBox(width: 8),
                  Icon(
                    Icons.north_east_rounded,
                    size: 16,
                    color: PebbleColors.lamp.withValues(alpha: 0.8),
                  ),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }
}
