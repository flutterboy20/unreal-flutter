import 'dart:math' as math;
import 'dart:typed_data';

import 'package:flutter/widgets.dart';

import '../orb_engine.dart';
import 'digit_atlas.dart';

/// Full-screen ambient layer: tiny digits drifting around the screen (they
/// keep clear of the globe and flip value now and then), plus a few digits
/// that fly straight across the globe with a faint trail.
class FloatingDigits extends StatelessWidget {
  const FloatingDigits({
    super.key,
    required this.engine,
    required this.atlas,
    required this.center,
    required this.ringRadius,
  });

  final OrbEngine engine;
  final DigitAtlas atlas;

  /// Globe centre in this widget's coordinates.
  final Offset center;
  final double ringRadius;

  @override
  Widget build(BuildContext context) {
    return IgnorePointer(
      child: RepaintBoundary(
        child: CustomPaint(
          painter: _FloatingPainter(engine, atlas, center, ringRadius),
          size: Size.infinite,
        ),
      ),
    );
  }
}

class _Drifter {
  _Drifter(math.Random r)
      : x = r.nextDouble(),
        y = r.nextDouble(),
        vx = (r.nextDouble() - 0.5) * 18,
        vy = -3 - r.nextDouble() * 9,
        size = 5 + math.pow(r.nextDouble(), 2) * 7,
        alpha = 0.07 + r.nextDouble() * 0.2,
        spin = (r.nextDouble() - 0.5) * 0.5,
        phase = r.nextDouble() * 100,
        flip = 2.5 + r.nextDouble() * 4,
        digit = r.nextInt(10);

  final double x, y, vx, vy, size, alpha, spin, phase, flip;
  final int digit;
}

class _Crosser {
  _Crosser(math.Random r, int i)
      : angle = (i * 0.9 + r.nextDouble() * 0.5) * math.pi,
        offset = (r.nextDouble() - 0.5) * 150,
        speed = 75 + r.nextDouble() * 55,
        period = 2.5 + r.nextDouble() * 4,
        phase = r.nextDouble() * 11,
        size = 9 + r.nextDouble() * 4,
        digit = r.nextInt(10);

  final double angle, offset, speed, period, phase, size;
  final int digit;
}

class _FloatingPainter extends CustomPainter {
  _FloatingPainter(this.engine, this.atlas, this.center, this.ringRadius)
      : super(repaint: Listenable.merge([engine, atlas]));

  final OrbEngine engine;
  final DigitAtlas atlas;
  final Offset center;
  final double ringRadius;

  static const _trail = 4;
  static final _rng = math.Random(23);
  static final List<_Drifter> _drifters = List.generate(48, (_) => _Drifter(_rng));
  static final List<_Crosser> _crossers = List.generate(5, (i) => _Crosser(_rng, i));
  static final _n = _drifters.length + _crossers.length * (_trail + 1);
  static final _xform = Float32List(_n * 4);
  static final _rects = Float32List(_n * 4);
  static final _colors = Int32List(_n);
  static final _paint = Paint()
    ..blendMode = BlendMode.plus
    ..filterQuality = FilterQuality.medium;

  @override
  void paint(Canvas canvas, Size size) {
    final image = atlas.value;
    if (image == null) return;
    final t = engine.time;
    final show = _smooth(0.6, 1.8, t);
    if (show <= 0) return;
    final lit = 1 + 0.8 * engine.energy;
    var k = 0;

    // Drifters: wrap around the screen, rise slowly, fade out near the globe.
    final w = size.width + 40, h = size.height + 40;
    for (final d in _drifters) {
      final wob = math.sin(t * 0.6 + d.phase) * 6;
      final x = _wrap(d.x * w + d.vx * t + wob, w) - 20;
      final y = _wrap(d.y * h + d.vy * t, h) - 20;
      final p = Offset(x, y);
      // Keep clear of the globe, and nearly vanish behind the text block.
      var clear = _smooth(ringRadius + 2, ringRadius + 34, (p - center).distance);
      final textTop = center.dy + ringRadius + 24, textBottom = center.dy + ringRadius + 330;
      final inText = _smooth(textTop - 16, textTop, y) * (1 - _smooth(textBottom, textBottom + 16, y)) *
          _smooth(18, 48, x) * (1 - _smooth(size.width - 48, size.width - 18, x));
      clear *= 1 - 0.85 * inText;
      final twinkle = 0.65 + 0.35 * math.sin(t * 1.3 + d.phase * 2);
      final a = d.alpha * twinkle * clear * show * lit;
      final digit = (d.digit + ((t + d.phase) / d.flip).floor()) % 10;
      DigitAtlas.writeRect(_rects, k, digit);
      DigitAtlas.writeXform(_xform, k, p, d.size, math.sin(t * 0.4 + d.phase) * d.spin);
      _colors[k++] = _white(a);
    }

    // Crossers: straight lines through the globe, brighter while inside it.
    final reach = size.longestSide * 0.75;
    for (final c in _crossers) {
      final dir = Offset(math.cos(c.angle), math.sin(c.angle));
      final perp = Offset(-dir.dy, dir.dx);
      final travel = 2 * reach / c.speed;
      final tau = (t + c.phase) % (travel + c.period);
      final active = tau < travel;
      for (var j = 0; j <= _trail; j++) {
        var a = 0.0;
        var at = Offset.zero;
        if (active) {
          final along = -reach + c.speed * tau - j * 9;
          at = center + perp * c.offset + dir * along;
          final ends = _smooth(reach, reach * 0.7, along.abs());
          final inside = 1 - _smooth(ringRadius - 10, ringRadius + 10, (at - center).distance);
          a = (0.3 + 0.55 * inside) * ends * math.pow(0.5, j) * show;
        }
        DigitAtlas.writeRect(_rects, k, c.digit);
        DigitAtlas.writeXform(_xform, k, at, c.size * (1 - 0.12 * j));
        _colors[k++] = _white(a);
      }
    }

    canvas.drawRawAtlas(image, _xform, _rects, _colors, BlendMode.modulate, null, _paint);
  }

  static int _white(double a) => ((a.clamp(0.0, 1.0) * 255).round() << 24) | 0xFFFFFF;

  static double _wrap(double v, double m) => ((v % m) + m) % m;

  static double _smooth(double a, double b, double x) {
    final t = ((x - a) / (b - a)).clamp(0.0, 1.0);
    return t * t * (3 - 2 * t);
  }

  @override
  bool shouldRepaint(_FloatingPainter old) =>
      old.center != center || old.ringRadius != ringRadius || old.engine != engine || old.atlas != atlas;
}
