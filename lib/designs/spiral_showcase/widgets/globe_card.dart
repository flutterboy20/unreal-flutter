import 'dart:math' as math;

import 'package:flutter/widgets.dart';

import '../theme.dart';

/// Cobalt card with a white striped globe and a tilted orbit ring.
class GlobeCard extends StatelessWidget {
  const GlobeCard({super.key});

  @override
  Widget build(BuildContext context) {
    return const ColoredBox(
      color: SpiralShowcaseColors.globeBlue,
      child: CustomPaint(painter: _GlobePainter()),
    );
  }
}

class _GlobePainter extends CustomPainter {
  const _GlobePainter();

  @override
  void paint(Canvas canvas, Size size) {
    final c = size.center(Offset.zero);
    final r = size.width * 0.3;
    final white = Paint()..color = const Color(0xFFFFFFFF);

    // Sphere as horizontal bands, thinner toward the poles.
    canvas.save();
    canvas.clipPath(Path()..addOval(Rect.fromCircle(center: c, radius: r)));
    const bands = 7;
    for (var b = 0; b < bands; b++) {
      final y0 = -1 + 2 * b / bands;
      final y1 = -1 + 2 * (b + 0.55) / bands;
      canvas.drawRect(Rect.fromLTRB(c.dx - r, c.dy + r * y0, c.dx + r, c.dy + r * y1), white);
    }
    canvas.restore();

    final ring = Paint()
      ..color = const Color(0xFFFFFFFF)
      ..style = PaintingStyle.stroke
      ..strokeWidth = r * 0.16;
    canvas.save();
    canvas.translate(c.dx, c.dy);
    canvas.rotate(-math.pi / 9);
    canvas.drawOval(Rect.fromCenter(center: Offset.zero, width: r * 2.9, height: r * 0.95), ring);
    canvas.restore();
  }

  @override
  bool shouldRepaint(_GlobePainter old) => false;
}
