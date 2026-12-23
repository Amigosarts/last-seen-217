import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import 'theme.dart';

/// Quiet bedroom-at-2-AM backdrop with optional subtle rain streaks.
class PebbleNightBackground extends StatelessWidget {
  const PebbleNightBackground({
    super.key,
    this.showRain = false,
    this.warmGlowOpacity = 0.09,
    required this.child,
  });

  final bool showRain;
  final double warmGlowOpacity;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Stack(
      fit: StackFit.expand,
      children: [
        const ColoredBox(color: PebbleColors.night),
        // Soft cool top vignette and faint warm lamp glow near the bottom.
        DecoratedBox(
          decoration: BoxDecoration(
            gradient: RadialGradient(
              center: const Alignment(0, 1.15),
              radius: 1.15,
              colors: [
                PebbleColors.lamp.withValues(alpha: warmGlowOpacity),
                PebbleColors.slate.withValues(alpha: 0.25),
                Colors.transparent,
              ],
              stops: const [0.0, 0.45, 1.0],
            ),
          ),
        ),
        if (showRain)
          const IgnorePointer(
            child: CustomPaint(
              painter: _StaticRainPainter(),
            ),
          ),
        child,
      ],
    );
  }
}

/// Deterministic faint diagonal rain lines (calm, reduced-motion friendly).
class _StaticRainPainter extends CustomPainter {
  const _StaticRainPainter();

  @override
  void paint(Canvas canvas, Size size) {
    final rng = math.Random(217);
    final paint = Paint()
      ..strokeWidth = 1.0
      ..strokeCap = StrokeCap.round;

    for (var i = 0; i < 42; i++) {
      final startX = rng.nextDouble() * size.width;
      final startY = rng.nextDouble() * size.height;
      final length = 18 + rng.nextDouble() * 44;
      final alpha = 0.04 + rng.nextDouble() * 0.08;
      paint.color = PebbleColors.rain.withValues(alpha: alpha);
      canvas.drawLine(
        Offset(startX, startY),
        Offset(startX - length * 0.16, startY + length),
        paint,
      );
    }
  }

  @override
  bool shouldRepaint(covariant _StaticRainPainter oldDelegate) => false;
}
