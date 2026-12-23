import 'package:material_ui/material_ui.dart';

import 'pebble_app_id.dart';
import 'theme.dart';

/// Original geometric icons for Pebble OS apps.
/// Designed from scratch so no real OS or chat app iconography is copied.
class PebbleAppIcon extends StatelessWidget {
  const PebbleAppIcon({
    super.key,
    required this.appId,
    this.size = 56,
    this.showBadge = false,
  });

  final PebbleAppId appId;
  final double size;
  final bool showBadge;

  @override
  Widget build(BuildContext context) {
    final radius = BorderRadius.circular(size * 0.34);

    return SizedBox(
      width: size,
      height: size,
      child: Stack(
        clipBehavior: Clip.none,
        children: [
          DecoratedBox(
            decoration: BoxDecoration(
              color: PebbleColors.slateSoft,
              borderRadius: radius,
              border: Border.all(
                color: PebbleColors.hairline,
                width: 1,
              ),
            ),
            child: Center(
              child: CustomPaint(
                size: Size.square(size * 0.56),
                painter: _PebbleGlyphPainter(appId: appId),
              ),
            ),
          ),
          if (showBadge)
            Positioned(
              top: -2,
              right: -2,
              child: Container(
                width: 12,
                height: 12,
                decoration: BoxDecoration(
                  color: PebbleColors.lamp,
                  shape: BoxShape.circle,
                  border: Border.all(
                    color: PebbleColors.night,
                    width: 2,
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}

class _PebbleGlyphPainter extends CustomPainter {
  const _PebbleGlyphPainter({required this.appId});

  final PebbleAppId appId;

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;
    final stroke = Paint()
      ..color = PebbleColors.mist
      ..style = PaintingStyle.stroke
      ..strokeWidth = w * 0.085
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;

    final accentFill = Paint()
      ..color = PebbleColors.lamp
      ..style = PaintingStyle.fill;

    final softStroke = Paint()
      ..color = PebbleColors.rain
      ..style = PaintingStyle.stroke
      ..strokeWidth = w * 0.075
      ..strokeCap = StrokeCap.round;

    switch (appId) {
      case PebbleAppId.loop:
        // Two gently overlapping rings suggesting a quiet radio loop.
        canvas.drawCircle(Offset(w * 0.37, h * 0.52), w * 0.25, stroke);
        canvas.drawCircle(Offset(w * 0.65, h * 0.48), w * 0.22, softStroke);
        canvas.drawCircle(Offset(w * 0.65, h * 0.48), w * 0.065, accentFill);

      case PebbleAppId.gallery:
        // Rounded window frame with a gentle horizon arc and warm dot.
        final rect = RRect.fromRectAndRadius(
          Rect.fromLTWH(w * 0.1, h * 0.16, w * 0.8, h * 0.68),
          Radius.circular(w * 0.16),
        );
        canvas.drawRRect(rect, stroke);
        final path = Path()
          ..moveTo(w * 0.16, h * 0.72)
          ..quadraticBezierTo(w * 0.42, h * 0.48, w * 0.62, h * 0.64)
          ..quadraticBezierTo(w * 0.74, h * 0.54, w * 0.84, h * 0.66);
        canvas.drawPath(path, softStroke);
        canvas.drawCircle(Offset(w * 0.66, h * 0.35), w * 0.075, accentFill);

      case PebbleAppId.recorder:
        // Concentric pulse arcs radiating from a tiny dot.
        final center = Offset(w * 0.5, h * 0.5);
        canvas.drawCircle(center, w * 0.09, accentFill);
        canvas.drawArc(
          Rect.fromCircle(center: center, radius: w * 0.24),
          -2.2,
          1.35,
          false,
          stroke,
        );
        canvas.drawArc(
          Rect.fromCircle(center: center, radius: w * 0.24),
          0.95,
          1.35,
          false,
          stroke,
        );
        canvas.drawArc(
          Rect.fromCircle(center: center, radius: w * 0.40),
          -2.35,
          1.6,
          false,
          softStroke,
        );
        canvas.drawArc(
          Rect.fromCircle(center: center, radius: w * 0.40),
          0.8,
          1.6,
          false,
          softStroke,
        );

      case PebbleAppId.tunes:
        // Three rounded vertical bars inside a quiet open ring.
        canvas.drawLine(
          Offset(w * 0.26, h * 0.42),
          Offset(w * 0.26, h * 0.72),
          softStroke,
        );
        canvas.drawLine(
          Offset(w * 0.50, h * 0.22),
          Offset(w * 0.50, h * 0.78),
          stroke,
        );
        canvas.drawLine(
          Offset(w * 0.74, h * 0.36),
          Offset(w * 0.74, h * 0.68),
          stroke,
        );
        canvas.drawCircle(Offset(w * 0.50, h * 0.22), w * 0.06, accentFill);

      case PebbleAppId.notes:
        // Soft rounded card with three uneven lines.
        final rect = RRect.fromRectAndRadius(
          Rect.fromLTWH(w * 0.16, h * 0.12, w * 0.68, h * 0.76),
          Radius.circular(w * 0.15),
        );
        canvas.drawRRect(rect, stroke);
        canvas.drawLine(
          Offset(w * 0.31, h * 0.35),
          Offset(w * 0.69, h * 0.35),
          softStroke,
        );
        canvas.drawLine(
          Offset(w * 0.31, h * 0.52),
          Offset(w * 0.64, h * 0.52),
          softStroke,
        );
        canvas.drawLine(
          Offset(w * 0.31, h * 0.69),
          Offset(w * 0.50, h * 0.69),
          Paint()
            ..color = PebbleColors.lamp
            ..strokeWidth = w * 0.075
            ..strokeCap = StrokeCap.round,
        );

      case PebbleAppId.settings:
        // Three minimalist horizontal pebble sliders.
        canvas.drawLine(
          Offset(w * 0.14, h * 0.27),
          Offset(w * 0.86, h * 0.27),
          softStroke,
        );
        canvas.drawCircle(Offset(w * 0.36, h * 0.27), w * 0.09, accentFill);
        canvas.drawLine(
          Offset(w * 0.14, h * 0.51),
          Offset(w * 0.86, h * 0.51),
          stroke,
        );
        canvas.drawCircle(
          Offset(w * 0.68, h * 0.51),
          w * 0.09,
          Paint()..color = PebbleColors.mist,
        );
        canvas.drawLine(
          Offset(w * 0.14, h * 0.75),
          Offset(w * 0.86, h * 0.75),
          softStroke,
        );
        canvas.drawCircle(
          Offset(w * 0.48, h * 0.75),
          w * 0.09,
          Paint()..color = PebbleColors.mist,
        );
    }
  }

  @override
  bool shouldRepaint(covariant _PebbleGlyphPainter oldDelegate) {
    return oldDelegate.appId != appId;
  }
}
