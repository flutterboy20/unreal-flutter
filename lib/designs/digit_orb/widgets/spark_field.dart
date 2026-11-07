import 'dart:math' as math;

import 'package:flutter/widgets.dart';

import '../orb_engine.dart';

/// Full-screen layer behind the content: burst sparks thrown off the orb and
/// faint dust that streaks outward while the sphere is lit.
class SparkField extends StatelessWidget {
  const SparkField({super.key, required this.engine, required this.center});

  final OrbEngine engine;

  /// Sphere centre in this widget's coordinates.
  final Offset center;

  @override
  Widget build(BuildContext context) {
    return IgnorePointer(
      child: RepaintBoundary(
        child: CustomPaint(painter: _SparkPainter(engine, center), size: Size.infinite),
      ),
    );
  }
}

class _Mote {
  const _Mote(this.dir, this.start, this.speed, this.size, this.phase);

  final Offset dir;
  final double start;
  final double speed;
  final double size;
  final double phase;
}

class _SparkPainter extends CustomPainter {
  _SparkPainter(this.engine, this.center) : super(repaint: engine);

  final OrbEngine engine;
  final Offset center;

  static final List<_Mote> _motes = () {
    final rng = math.Random(3);
    return List.generate(54, (_) {
      final a = rng.nextDouble() * math.pi * 2;
      return _Mote(
        Offset(math.cos(a), math.sin(a)),
        rng.nextDouble(),
        0.4 + rng.nextDouble() * 0.9,
        0.5 + rng.nextDouble() * 1.3,
        rng.nextDouble() * math.pi * 2,
      );
    });
  }();

  static final _glow = Paint()..maskFilter = const MaskFilter.blur(BlurStyle.normal, 3);
  static final _dot = Paint();
  static final _streak = Paint()..strokeCap = StrokeCap.round;

  @override
  void paint(Canvas canvas, Size size) {
    final t = engine.time;
    final energy = engine.energy;
    final maxR = size.longestSide * 0.75;
    final minR = engine.radius * 1.12;

    // Ambient dust, born at the ring and drifting outward.
    for (final m in _motes) {
      final span = maxR - minR;
      final d = minR + ((m.start * span + engine.dust * m.speed) % span);
      final p = center + m.dir * d;
      final twinkle = 0.55 + 0.45 * math.sin(t * 1.7 + m.phase);
      final fade = math.min(1.0, (d - minR) / 40);
      final a = ((0.05 + 0.4 * energy) * twinkle * fade).clamp(0.0, 1.0);
      if (energy > 0.05) {
        _streak
          ..strokeWidth = m.size
          ..color = Color.fromRGBO(255, 255, 255, a * 0.8);
        canvas.drawLine(p, p - m.dir * (2 + 22 * energy * m.speed), _streak);
      } else {
        _dot.color = Color.fromRGBO(255, 255, 255, a);
        canvas.drawCircle(p, m.size * 0.6, _dot);
      }
    }

    // Burst sparks: bokeh glow plus a bright core.
    for (final s in engine.sparks) {
      final age = t - s.born;
      final u = (age / s.life).clamp(0.0, 1.0);
      final p = center + s.origin + s.velocity * (age * (1 - 0.45 * u));
      final a = math.pow(1 - u, 1.6).toDouble();
      final rise = (age / 0.08).clamp(0.0, 1.0);
      _glow.color = Color.fromRGBO(255, 255, 255, 0.45 * a * rise);
      canvas.drawCircle(p, s.size * 2.2, _glow);
      _dot.color = Color.fromRGBO(255, 255, 255, 0.95 * a * rise);
      canvas.drawCircle(p, s.size * 0.65, _dot);
    }
  }

  @override
  bool shouldRepaint(_SparkPainter old) => old.center != center || old.engine != engine;
}
