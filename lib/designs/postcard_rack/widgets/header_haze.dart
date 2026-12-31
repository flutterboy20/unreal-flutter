import 'package:flutter/widgets.dart';

import '../theme.dart';

/// Warm haze behind the title. The top of the rack dissolves into it.
class HeaderHaze extends StatelessWidget {
  const HeaderHaze({super.key, required this.height});

  /// Where the haze has fully cleared.
  final double height;

  @override
  Widget build(BuildContext context) {
    return IgnorePointer(
      child: RepaintBoundary(
        child: CustomPaint(size: Size(double.infinity, height), painter: const _HazePainter()),
      ),
    );
  }
}

class _HazePainter extends CustomPainter {
  const _HazePainter();

  @override
  void paint(Canvas canvas, Size size) {
    final rect = Offset.zero & size;
    canvas.drawRect(
      rect,
      Paint()
        ..shader = LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [
            PostcardRackColors.haze,
            const Color(0xFFEBC9A6),
            const Color(0xFFE6BE92),
            const Color(0xFFEBC596).withValues(alpha: 0.93),
            const Color(0xFFEBBF8B).withValues(alpha: 0.42),
            const Color(0x00E9B87C),
          ],
          stops: const [0, 0.35, 0.66, 0.78, 0.89, 1],
        ).createShader(rect),
    );
    void glow(Alignment center, double width, double height, Color color) {
      const circle = Rect.fromLTRB(-1, -1, 1, 1);
      final at = center.withinRect(rect);
      canvas
        ..save()
        ..translate(at.dx, at.dy)
        ..scale(width / 2, height / 2)
        ..drawCircle(
          Offset.zero,
          1,
          Paint()
            // Falls off like a blur would, without a bright middle.
            ..shader = RadialGradient(
              colors: [
                for (final a in const [1.0, 0.92, 0.7, 0.4, 0.15, 0.0]) color.withValues(alpha: color.a * a),
              ],
            ).createShader(circle),
        )
        ..restore();
    }

    glow(
      const Alignment(0.42, -0.14),
      size.width * 1.4,
      size.height * 0.8,
      PostcardRackColors.hazePink.withValues(alpha: 0.78),
    );
    glow(
      const Alignment(0.35, 0.3),
      size.width * 1.7,
      size.height * 0.56,
      PostcardRackColors.hazeMauve.withValues(alpha: 0.5),
    );
  }

  @override
  bool shouldRepaint(_HazePainter old) => false;
}
