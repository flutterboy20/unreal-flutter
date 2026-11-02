import 'dart:math' as math;

import 'package:flutter/widgets.dart';

import '../theme.dart';

/// Warm sunlight spilling in from the top-right edge: a hot core, a thin
/// horizontal streak and a few faint lens ghosts, breathing slowly.
class SunFlare extends StatelessWidget {
  const SunFlare({super.key, required this.pulse, required this.y});

  final Animation<double> pulse;
  final double y;

  @override
  Widget build(BuildContext context) {
    return RepaintBoundary(child: CustomPaint(painter: _FlarePainter(pulse, y)));
  }
}

class _FlarePainter extends CustomPainter {
  _FlarePainter(this.pulse, this.y) : super(repaint: pulse);

  final Animation<double> pulse;
  final double y;

  static const _ghosts = [(0.62, 0.30, 16.0), (0.44, 0.38, 9.0), (0.30, 0.52, 22.0), (0.78, 0.22, 6.0)];

  @override
  void paint(Canvas canvas, Size size) {
    final p = 0.9 + 0.1 * math.sin(2 * math.pi * pulse.value);
    final core = Offset(size.width + 6, y);
    const c = AstroPlanetsColors.flare;

    // Wide warm wash over the top of the screen.
    canvas.drawRect(
      Offset.zero & size,
      Paint()
        ..shader = RadialGradient(
          center: Alignment(1.05, -1 + 2 * y / size.height),
          radius: 1.1,
          colors: [
            c.withValues(alpha: 0.22 * p),
            c.withValues(alpha: 0.05 * p),
            c.withValues(alpha: 0),
          ],
          stops: const [0, 0.45, 1],
        ).createShader(Offset.zero & size),
    );

    // Hot core.
    canvas.drawCircle(
      core,
      90,
      Paint()
        ..shader = RadialGradient(
          colors: [
            const Color(0xFFFFF1D6).withValues(alpha: 0.95 * p),
            c.withValues(alpha: 0.55 * p),
            c.withValues(alpha: 0),
          ],
          stops: const [0, 0.25, 1],
        ).createShader(Rect.fromCircle(center: core, radius: 90)),
    );

    // Horizontal streak, brightest at the sun.
    for (final (height, alpha) in [(26.0, 0.10), (2.4, 0.85)]) {
      final rect = Rect.fromLTWH(0, y - height / 2, size.width + 6, height);
      canvas.drawRect(
        rect,
        Paint()
          ..shader = LinearGradient(
            colors: [
              c.withValues(alpha: 0),
              c.withValues(alpha: alpha * 0.35 * p),
              c.withValues(alpha: alpha * p),
            ],
            stops: const [0.05, 0.6, 1],
          ).createShader(rect),
      );
    }

    // Lens ghosts drifting down-left from the sun.
    for (final (fx, fy, r) in _ghosts) {
      final o = Offset(size.width * fx, y + size.height * fy * 0.6);
      canvas.drawCircle(o, r, Paint()..color = c.withValues(alpha: 0.05 * p));
    }
  }

  @override
  bool shouldRepaint(_FlarePainter old) => old.pulse != pulse || old.y != y;
}
