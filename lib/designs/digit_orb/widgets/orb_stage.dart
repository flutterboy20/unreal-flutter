import 'dart:math' as math;
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../orb_engine.dart';
import '../theme.dart';
import 'digit_atlas.dart';

/// The glass circle: a rotating sphere of digits inside a ring with a light
/// that circulates around it. Drag to spin it, tap to set off a light sweep.
class OrbStage extends StatelessWidget {
  const OrbStage({super.key, required this.engine, required this.atlas});

  final OrbEngine engine;
  final DigitAtlas atlas;

  /// Sphere radius as a share of the ring radius: digits sit close to the ring.
  static const fill = 0.9;

  @override
  Widget build(BuildContext context) {
    engine.radius = DigitOrbSpace.orb / 2 * fill;
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: () {
        HapticFeedback.mediumImpact();
        engine.kick(3.5);
        engine.burst();
      },
      onPanStart: (_) => engine.dragging = true,
      onPanUpdate: (d) => engine.dragBy(d.delta),
      onPanEnd: (d) {
        engine.dragging = false;
        engine.release(d.velocity.pixelsPerSecond.dx);
      },
      onPanCancel: () => engine.dragging = false,
      child: SizedBox.square(
        dimension: DigitOrbSpace.orb,
        child: RepaintBoundary(
          child: CustomPaint(painter: _SpherePainter(engine, atlas)),
        ),
      ),
    );
  }
}

class _SpherePainter extends CustomPainter {
  _SpherePainter(this.engine, this.atlas) : super(repaint: Listenable.merge([engine, atlas])) {
    final n = engine.points.length;
    _xform = Float32List(n * 4);
    _rects = Float32List(n * 4);
    _colors = Int32List(n);
    for (var i = 0; i < n; i++) {
      DigitAtlas.writeRect(_rects, i, engine.points[i].digit);
    }
  }

  final OrbEngine engine;
  final DigitAtlas atlas;

  late final Float32List _xform;
  late final Float32List _rects;
  late final Int32List _colors;

  static final _atlasPaint = Paint()
    ..blendMode = BlendMode.plus
    ..filterQuality = FilterQuality.medium;
  static final _ring = Paint()..style = PaintingStyle.stroke;
  static final _ringGlow = Paint()
    ..style = PaintingStyle.stroke
    ..strokeWidth = 7
    ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 5);
  static final _fill = Paint();
  static final _checkPaint = Paint()
    ..style = PaintingStyle.stroke
    ..strokeCap = StrokeCap.round
    ..strokeJoin = StrokeJoin.round
    ..strokeWidth = 2.6
    ..color = DigitOrbColors.ink;
  static final _checkGlow = Paint()
    ..style = PaintingStyle.stroke
    ..strokeCap = StrokeCap.round
    ..strokeJoin = StrokeJoin.round
    ..strokeWidth = 6
    ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 5);

  /// Tilt of the light band, so it sweeps diagonally like the reference.
  static const _bandTilt = -0.42;

  @override
  void paint(Canvas canvas, Size size) {
    final c = size.center(Offset.zero);
    final ringR = size.width / 2 - 0.7;
    final r = engine.radius;
    final t = engine.time;

    // Faint glass rim on the inside of the ring.
    _fill.shader = ui.Gradient.radial(c, ringR, const [
      Color(0x00FFFFFF),
      Color(0x00FFFFFF),
      Color(0x08FFFFFF),
    ], const [0, 0.9, 1]);
    canvas.drawCircle(c, ringR, _fill);
    _fill.shader = null;

    _paintDigits(canvas, c, r, t);
    _paintCheck(canvas, c);
    _paintRing(canvas, c, ringR, t);
  }

  void _paintDigits(Canvas canvas, Offset c, double r, double t) {
    final image = atlas.value;
    if (image == null) return;
    final pts = engine.points;
    final cy = math.cos(engine.rotY), sy = math.sin(engine.rotY);
    final cx = math.cos(engine.rotX), sx = math.sin(engine.rotX);
    final band = engine.band;
    final ca = math.cos(band.angle), sa = math.sin(band.angle);
    final ct = math.cos(_bandTilt), st = math.sin(_bandTilt);
    final pull = engine.pull;
    final bloom = engine.bloom;

    for (var i = 0; i < pts.length; i++) {
      final p = pts[i];

      // Entrance: fly in from a scattered shell.
      final e = Curves.easeOutCubic.transform(((t - p.delay - 0.05) / 1.15).clamp(0.0, 1.0));

      // Rotate: yaw then pitch.
      final x1 = p.x * cy + p.z * sy;
      final z1 = -p.x * sy + p.z * cy;
      var y2 = p.y * cx - z1 * sx;
      final z2 = p.y * sx + z1 * cx;
      var x2 = x1;

      // Converge swirl around the view axis.
      if (pull > 0) {
        final sw = pull * p.pull * (p.fine ? 1.8 : 0.5);
        final cs = math.cos(sw), ss = math.sin(sw);
        final nx = x2 * cs - y2 * ss;
        y2 = x2 * ss + y2 * cs;
        x2 = nx;
      }

      // Light band: half-meridian through the poles, sweeping right to left.
      var h = 0.0;
      if (band.strength > 0) {
        final xt = x2 * ct - y2 * st;
        final facing = xt * sa + z2 * ca;
        if (facing > -0.15) {
          final d = -xt * ca + z2 * sa;
          final w = d > 0 ? 0.1 : 0.26;
          h = math.exp(-(d / w) * (d / w)) * _smooth(-0.15, 0.35, facing) * band.strength;
        }
      }

      final persp = 1 / (1 - z2 * 0.1);
      final radial = _lerp(p.scatter, 1, e) * (1 - pull * p.pull * (p.fine ? 0.85 : 0.22)) * (1 + 0.05 * bloom + 0.04 * h);
      final px = c.dx + x2 * r * radial * persp;
      final py = c.dy + y2 * r * radial * persp;

      // Small, quiet digits: only the front cap reads as full size, the rim
      // stays mid-size, the back hemisphere is tiny and dim.
      // The fine layer is a dense texture of tiny, dim digits.
      final double glyph;
      double a;
      if (p.fine) {
        final depth = (z2 + 1) / 2;
        glyph = 3.6 * p.size * (0.75 + 0.45 * depth) * (1 + 1.4 * h) * (1 + 0.15 * bloom);
        a = 0.07 + 0.3 * depth * depth;
        a = a + (0.85 - a) * h + pull * p.pull * 0.2 + bloom * 0.12;
      } else {
        final s = z2 >= 0 ? 0.42 + 0.58 * math.pow(z2, 1.5) : 0.42 * (1 + 0.4 * z2);
        glyph = 10.2 * p.size * s * (1 + 1.5 * h) * (1 + 0.15 * bloom);
        a = z2 >= 0 ? 0.68 + 0.27 * z2 : 0.1 + 0.58 * (1 + z2) * (1 + z2);
        a = a + (1 - a) * h + pull * p.pull * 0.25 + bloom * 0.2;
      }
      a = (a * e).clamp(0.0, 1.0);

      DigitAtlas.writeXform(_xform, i, Offset(px, py), glyph);
      _colors[i] = ((a * 255).round() << 24) | 0xFFFFFF;
    }

    canvas.drawRawAtlas(image, _xform, _rects, _colors, BlendMode.modulate, null, _atlasPaint);

    // Bright cluster while the digits swirl into the centre.
    if (pull > 0.02) {
      _fill.shader = ui.Gradient.radial(c, r * 0.5, [
        Color.fromRGBO(255, 255, 255, 0.22 * pull),
        Color.fromRGBO(255, 255, 255, 0.05 * pull),
        const Color(0x00FFFFFF),
      ], const [0, 0.4, 1]);
      canvas.drawCircle(c, r * 0.5, _fill);
      _fill.shader = null;
    }
  }

  /// Success: digits part around the centre and a soft white check draws in.
  void _paintCheck(Canvas canvas, Offset c) {
    final k = engine.check;
    if (k <= 0) return;
    final clear = Curves.easeOut.transform((k * 2).clamp(0.0, 1.0));
    _fill.shader = ui.Gradient.radial(c, 46, [
      Color.fromRGBO(0, 0, 0, 0.92 * clear),
      Color.fromRGBO(0, 0, 0, 0.7 * clear),
      const Color(0x00000000),
    ], const [0, 0.55, 1]);
    canvas.drawCircle(c, 46, _fill);
    _fill.shader = null;

    const w = 30.0;
    final path = Path()
      ..moveTo(c.dx - w * 0.42, c.dy + w * 0.02)
      ..lineTo(c.dx - w * 0.12, c.dy + w * 0.32)
      ..lineTo(c.dx + w * 0.45, c.dy - w * 0.28);
    final metric = path.computeMetrics().first;
    final drawn = metric.extractPath(0, metric.length * k);
    _checkGlow.color = Color.fromRGBO(255, 255, 255, 0.55 * k);
    canvas.drawPath(drawn, _checkGlow);
    canvas.drawPath(drawn, _checkPaint);
  }
  /// A quiet base ring with two comets of light chasing round it: a bright
  /// one and a faint one opposite. They speed up while the sphere is lit.
  void _paintRing(Canvas canvas, Offset c, double ringR, double t) {
    final sweep = engine.ring * math.pi * 2;
    if (sweep <= 0) return;
    final rect = Rect.fromCircle(center: c, radius: ringR);
    final lift = engine.bloom * 0.4;

    _ring
      ..shader = null
      ..strokeWidth = 1.2
      ..color = Color.fromRGBO(255, 255, 255, 0.3 + lift);
    canvas.drawArc(rect, -math.pi / 2, sweep, false, _ring);

    final head = engine.ringPhase;
    final comets = ui.Gradient.sweep(
      c,
      const [
        Color(0x00FFFFFF),
        Color(0x00FFFFFF),
        Color(0x40FFFFFF),
        Color(0x80FFFFFF),
        Color(0x00FFFFFF),
        Color(0x00FFFFFF),
        Color(0xB0FFFFFF),
        Color(0xFFFFFFFF),
        Color(0x00FFFFFF),
      ],
      // Heads fade out over ~10° so no hard edge shows where the sweep wraps.
      const [0, 0.24, 0.44, 0.47, 0.5, 0.66, 0.93, 0.965, 1],
      TileMode.clamp,
      0,
      math.pi * 2,
      (Matrix4.translationValues(c.dx, c.dy, 0)
            ..multiply(Matrix4.rotationZ(head))
            ..multiply(Matrix4.translationValues(-c.dx, -c.dy, 0)))
          .storage,
    );
    _ringGlow.shader = comets;
    canvas.drawArc(rect, -math.pi / 2, sweep, false, _ringGlow);
    _ring
      ..shader = comets
      ..strokeWidth = 1.9;
    canvas.drawArc(rect, -math.pi / 2, sweep, false, _ring);
  }

  static double _lerp(double a, double b, double t) => a + (b - a) * t;

  static double _smooth(double a, double b, double x) {
    final t = ((x - a) / (b - a)).clamp(0.0, 1.0);
    return t * t * (3 - 2 * t);
  }

  @override
  bool shouldRepaint(_SpherePainter old) => old.atlas != atlas || old.engine != engine;
}
