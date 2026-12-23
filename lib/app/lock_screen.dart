import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import 'clock_state.dart';
import 'pebble_background.dart';
import 'pebble_status_bar.dart';
import 'theme.dart';

/// Pebble OS lock screen displaying only the in-game clock and date.
/// Supports both tapping and swiping upward to unlock.
class LockScreen extends ConsumerStatefulWidget {
  const LockScreen({
    super.key,
    required this.onUnlock,
  });

  final VoidCallback onUnlock;

  @override
  ConsumerState<LockScreen> createState() => _LockScreenState();
}

class _LockScreenState extends ConsumerState<LockScreen> {
  double _dragDistance = 0;

  void _handleDragUpdate(DragUpdateDetails details) {
    if (details.delta.dy < 0) {
      setState(() {
        _dragDistance = (_dragDistance - details.delta.dy).clamp(0, 120);
      });
    }
  }

  void _handleDragEnd(DragEndDetails details) {
    final velocity = details.primaryVelocity ?? 0;
    if (_dragDistance > 52 || velocity < -300) {
      _dragDistance = 0;
      widget.onUnlock();
      return;
    }
    setState(() {
      _dragDistance = 0;
    });
  }

  @override
  Widget build(BuildContext context) {
    final clock = ref.watch(inGameClockProvider);
    final textTheme = Theme.of(context).textTheme;
    final shiftY = -_dragDistance * 0.35;

    return Scaffold(
      body: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onVerticalDragUpdate: _handleDragUpdate,
        onVerticalDragEnd: _handleDragEnd,
        child: PebbleNightBackground(
          showRain: true,
          warmGlowOpacity: 0.11,
          child: SafeArea(
            child: Column(
              children: [
                const PebbleStatusBar(showTime: false),
                Expanded(
                  child: Transform.translate(
                    offset: Offset(0, shiftY),
                    child: Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 28),
                      child: Column(
                        children: [
                          const Spacer(flex: 2),
                          Semantics(
                            label: 'In-game time ${clock.timeText}',
                            child: Text(
                              clock.timeText,
                              style: textTheme.displayLarge?.copyWith(
                                fontSize: 60,
                                fontWeight: FontWeight.w400,
                                color: clock.isHighlighted
                                    ? PebbleColors.lamp
                                    : PebbleColors.mist,
                              ),
                              textAlign: TextAlign.center,
                            ),
                          ),
                          const SizedBox(height: 6),
                          Semantics(
                            label: 'In-game date ${clock.dateText}',
                            child: Text(
                              clock.dateText,
                              style: textTheme.titleMedium?.copyWith(
                                color: PebbleColors.rain,
                                fontWeight: FontWeight.w500,
                              ),
                              textAlign: TextAlign.center,
                            ),
                          ),
                          const Spacer(flex: 4),
                          Semantics(
                            button: true,
                            label: 'Unlock phone',
                            child: InkWell(
                              onTap: widget.onUnlock,
                              borderRadius: BorderRadius.circular(28),
                              child: Container(
                                constraints: const BoxConstraints(
                                  minHeight: 52,
                                  minWidth: 168,
                                ),
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 24,
                                  vertical: 12,
                                ),
                                decoration: BoxDecoration(
                                  color: PebbleColors.slate.withValues(
                                    alpha: 0.72,
                                  ),
                                  borderRadius: BorderRadius.circular(28),
                                  border: Border.all(
                                    color: PebbleColors.hairline,
                                  ),
                                ),
                                child: Row(
                                  mainAxisSize: MainAxisSize.min,
                                  mainAxisAlignment: MainAxisAlignment.center,
                                  children: [
                                    const Icon(
                                      Icons.keyboard_arrow_up_rounded,
                                      size: 20,
                                      color: PebbleColors.lamp,
                                    ),
                                    const SizedBox(width: 6),
                                    Flexible(
                                      child: Text(
                                        'Unlock',
                                        style: textTheme.labelLarge,
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ),
                          ),
                          const SizedBox(height: 22),
                          Container(
                            width: 96,
                            height: 4,
                            decoration: BoxDecoration(
                              color: PebbleColors.mist.withValues(alpha: 0.28),
                              borderRadius: BorderRadius.circular(99),
                            ),
                          ),
                          const SizedBox(height: 12),
                        ],
                      ),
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
}
