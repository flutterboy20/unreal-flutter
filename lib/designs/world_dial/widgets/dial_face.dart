import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../theme.dart';

/// Static part of the dial: ring, faint fill, 24 numerals, moon and sun.
/// Painted once and cached behind a RepaintBoundary.
class DialFace extends StatelessWidget {
  const DialFace({super.key, required this.size});

  final double size;

  @override
  Widget build(BuildContext context) {
    final r = size / 2;
    final glyphR = r - 46;
    return RepaintBoundary(
      child: SizedBox.square(
        dimension: size,
        child: Stack(
          children: [
            Positioned.fill(
              child: CustomPaint(painter: _FacePainter(WorldDialText.numeral)),
            ),
            // Moon under midnight, sun above noon.
            Positioned(
              left: r - 9,
              top: r - glyphR - 9,
              child: const Icon(
                Icons.contrast_rounded,
                size: 18,
                color: WorldDialColors.textMuted,
              ),
            ),
            Positioned(
              left: r - 9,
              top: r + glyphR - 9,
              child: const Icon(
                Icons.wb_sunny_outlined,
                size: 18,
                color: WorldDialColors.textMuted,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _FacePainter extends CustomPainter {
  _FacePainter(this.style);
  final TextStyle style;

  @override
  void paint(Canvas canvas, Size size) {
    final c = size.center(Offset.zero);
    final r = size.width / 2;
    canvas.drawCircle(c, r - 1, Paint()..color = WorldDialColors.dialFill);
    canvas.drawCircle(
      c,
      r - 1,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1
        ..color = WorldDialColors.ring,
    );
    final nr = r - 21;
    for (var h = 0; h < 24; h++) {
      final a = h / 24 * 2 * math.pi;
      final label = h % 12 == 0 ? 12 : h % 12;
      final tp = TextPainter(
        text: TextSpan(text: '$label', style: style),
        textDirection: TextDirection.ltr,
      )..layout();
      final p = c + Offset(math.sin(a), -math.cos(a)) * nr;
      tp.paint(canvas, p - Offset(tp.width / 2, tp.height / 2));
    }
  }

  @override
  bool shouldRepaint(_FacePainter old) => old.style != style;
}

/// The white arc on the ring from "now" to the scrubbed time.
class DialArcPainter extends CustomPainter {
  DialArcPainter({
    required this.start,
    required this.sweep,
    required this.opacity,
  });

  final double start;
  final double sweep;
  final double opacity;

  @override
  void paint(Canvas canvas, Size size) {
    if (sweep.abs() < 0.002 || opacity <= 0) return;
    final r = size.width / 2 - 1;
    final rect = Rect.fromCircle(center: size.center(Offset.zero), radius: r);
    final paint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2.6
      ..strokeCap = StrokeCap.round
      ..color = WorldDialColors.arc.withValues(alpha: 0.9 * opacity);
    // Soft glow under the stroke.
    canvas.drawArc(
      rect,
      start - math.pi / 2,
      sweep,
      false,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 8
        ..strokeCap = StrokeCap.round
        ..color = WorldDialColors.arc.withValues(alpha: 0.12 * opacity)
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 4),
    );
    canvas.drawArc(rect, start - math.pi / 2, sweep, false, paint);
  }

  @override
  bool shouldRepaint(DialArcPainter old) =>
      old.start != start || old.sweep != sweep || old.opacity != opacity;
}
