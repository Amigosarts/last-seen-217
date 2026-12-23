import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import 'clock_state.dart';
import 'theme.dart';

/// Minimal fictional Pebble OS status bar drawn safely below the system notch.
/// Shows only the in-game clock and original dot-signal / battery indicators.
class PebbleStatusBar extends ConsumerWidget {
  const PebbleStatusBar({
    super.key,
    this.showTime = true,
  });

  final bool showTime;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final clock = ref.watch(inGameClockProvider);

    return Semantics(
      label: showTime
          ? 'In-game time ${clock.timeText}, battery ${clock.batteryPercent} percent'
          : 'Battery ${clock.batteryPercent} percent',
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 10),
        child: Row(
          children: [
            Expanded(
              child: showTime
                  ? Text(
                      clock.timeText,
                      style: Theme.of(context).textTheme.labelMedium?.copyWith(
                            color: clock.isHighlighted
                                ? PebbleColors.lamp
                                : PebbleColors.mist,
                            fontWeight: FontWeight.w700,
                          ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    )
                  : Text(
                      'Pebble OS',
                      style: Theme.of(context).textTheme.labelMedium?.copyWith(
                            color: PebbleColors.rain,
                            letterSpacing: 0.8,
                          ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
            ),
            const SizedBox(width: 8),
            // Original 4-dot signal indicator.
            Row(
              mainAxisSize: MainAxisSize.min,
              children: List.generate(4, (index) {
                final filled = index < clock.signalLevel;
                return Padding(
                  padding: const EdgeInsets.only(right: 3),
                  child: Container(
                    width: 4.5,
                    height: 4.5,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: filled
                          ? PebbleColors.mist.withValues(alpha: 0.85)
                          : PebbleColors.rain.withValues(alpha: 0.35),
                    ),
                  ),
                );
              }),
            ),
            const SizedBox(width: 8),
            // Original compact battery pill.
            Container(
              width: 24,
              height: 11,
              padding: const EdgeInsets.all(1.5),
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(4),
                border: Border.all(
                  color: PebbleColors.rain.withValues(alpha: 0.8),
                  width: 1,
                ),
              ),
              child: Align(
                alignment: Alignment.centerLeft,
                child: FractionallySizedBox(
                  widthFactor: (clock.batteryPercent / 100).clamp(0.1, 1.0),
                  heightFactor: 1.0,
                  child: DecoratedBox(
                    decoration: BoxDecoration(
                      color: PebbleColors.mist.withValues(alpha: 0.85),
                      borderRadius: BorderRadius.circular(2),
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
