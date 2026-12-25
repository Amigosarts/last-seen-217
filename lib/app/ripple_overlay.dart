import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import 'phone_state.dart';
import 'settings_state.dart';
import 'theme.dart';

/// App-wide ripple overlay triggered by story ripples (GAME_SPEC.md Section 3.2).
/// - Standard motion: 600 ms calm screen flicker.
/// - Reduced motion: gentle fade instead of flicker.
/// - Shows the "Something changed." toast pill above content.
class PebbleRippleOverlay extends ConsumerStatefulWidget {
  const PebbleRippleOverlay({
    super.key,
    required this.child,
  });

  final Widget child;

  @override
  ConsumerState<PebbleRippleOverlay> createState() =>
      _PebbleRippleOverlayState();
}

class _PebbleRippleOverlayState extends ConsumerState<PebbleRippleOverlay>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;
  int _lastRunId = 0;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 600),
    );
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  double _overlayOpacity(double t, bool reducedMotion) {
    if (!_controller.isAnimating && t == 0) return 0;
    if (reducedMotion) {
      // Gentle single fade in and out (no flashing).
      return Curves.easeInOut.transform(t < 0.5 ? t * 2 : (1 - t) * 2) * 0.16;
    }
    // Calm 600 ms double flicker.
    if (t < 0.18) return (t / 0.18) * 0.24;
    if (t < 0.34) return 0.24 * (1 - ((t - 0.18) / 0.16) * 0.7);
    if (t < 0.52) return 0.07 + ((t - 0.34) / 0.18) * 0.22;
    return 0.29 * (1 - ((t - 0.52) / 0.48));
  }

  @override
  Widget build(BuildContext context) {
    final phone = ref.watch(phoneStateProvider);
    final reducedMotion = ref.watch(pebbleSettingsProvider).reducedMotion;

    if (phone.rippleRunId != _lastRunId) {
      _lastRunId = phone.rippleRunId;
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!mounted) return;
        _controller.forward(from: 0);
      });
    }

    return Stack(
      children: [
        widget.child,
        IgnorePointer(
          child: AnimatedBuilder(
            animation: _controller,
            builder: (context, _) {
              final opacity = _overlayOpacity(_controller.value, reducedMotion);
              if (opacity <= 0.001) return const SizedBox.shrink();
              return ColoredBox(
                color: PebbleColors.lamp.withValues(alpha: opacity),
                child: const SizedBox.expand(),
              );
            },
          ),
        ),
        if (phone.rippleToastText != null)
          Positioned(
            top: MediaQuery.paddingOf(context).top + 52,
            left: 24,
            right: 24,
            child: Center(
              child: Semantics(
                liveRegion: true,
                label: phone.rippleToastText!,
                child: Material(
                  color: PebbleColors.slateSoft.withValues(alpha: 0.96),
                  borderRadius: BorderRadius.circular(99),
                  elevation: 3,
                  child: InkWell(
                    borderRadius: BorderRadius.circular(99),
                    onTap: () =>
                        ref.read(phoneStateProvider.notifier).dismissToast(),
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 18,
                        vertical: 10,
                      ),
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(99),
                        border: Border.all(
                          color: PebbleColors.lamp.withValues(alpha: 0.55),
                        ),
                      ),
                      child: Text(
                        phone.rippleToastText!,
                        style: Theme.of(context).textTheme.labelLarge?.copyWith(
                              color: PebbleColors.mist,
                              fontSize: 13,
                            ),
                        textAlign: TextAlign.center,
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
      ],
    );
  }
}
