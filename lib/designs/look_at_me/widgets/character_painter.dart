import 'dart:math' as math;

import 'package:flutter/widgets.dart';

import '../motion.dart';
import '../theme.dart';
import 'poses.dart';
import 'rig.dart';

/// The line-art guy. Body and cap morph between keyframes; the face is
/// projected on a sphere so features slide and foreshorten like a real turn.
/// Paints in the 402-wide design frame and scales to the widget width.
class CharacterPainter extends CustomPainter {
  CharacterPainter(this.rig) : super(repaint: rig);

  final LookRig rig;

  static const _head = Offset(201, 222);
  static const _headRadius = 103.0;
  static const _faceRadius = 104.0;
  static const _earRadius = 22.0;
  static const _earOrbit = 129.0;
  static const _eyeAngle = 25.3 * math.pi / 180;
  static const _smileAngle = 13.3 * math.pi / 180;

  final _ink = Paint()
    ..style = PaintingStyle.stroke
    ..strokeWidth = LookAtMeSpace.stroke
    ..strokeCap = StrokeCap.round
    ..strokeJoin = StrokeJoin.round;
  final _paper = Paint()..color = LookAtMeColors.background;
  final _solid = Paint();

  @override
  void paint(Canvas canvas, Size size) {
    canvas.save();
    canvas.scale(size.width / LookAtMeSpace.frameWidth);

    final pose = Pose.at(rig.turn);
    final yaw = rig.turn * LookAtMeMotion.maxYaw;
    final nod = rig.pitch;
    _ink.color = LookAtMeColors.ink;
    _solid.color = LookAtMeColors.ink.withValues(alpha: rig.fill);

    _body(canvas, pose);
    _neck(canvas, pose);
    for (final side in const [-1.0, 1.0]) {
      _ear(canvas, side, yaw, nod, 1);
    }
    _headShape(canvas);
    _face(canvas, yaw, nod);
    _hair(canvas, pose);
    _cap(canvas, pose, nod);
    for (final side in const [-1.0, 1.0]) {
      final z = math.cos(side * math.pi / 2 + yaw);
      final front = _smooth(0.12, 0.4, z);
      if (front > 0) _ear(canvas, side, yaw, nod, front);
    }
    _snore(canvas, pose);

    canvas.restore();
  }

  void _body(Canvas canvas, Pose p) {
    final l = p.shoulderLeft;
    final r = p.shoulderRight;
    final torso = Path()
      ..moveTo(l[0].dx, l[0].dy)
      ..cubicTo(l[1].dx, l[1].dy, l[2].dx, l[2].dy, l[3].dx, l[3].dy);
    _quadThrough(torso, p.collarOuter, move: false);
    torso
      ..lineTo(r[3].dx, r[3].dy)
      ..cubicTo(r[2].dx, r[2].dy, r[1].dx, r[1].dy, r[0].dx, r[0].dy);
    _trace(canvas, torso);
    _trace(canvas, _quadThrough(Path(), p.collarInner));

    for (final (line, edge) in [(p.cuffLeft, l[0].dx), (p.cuffRight, r[0].dx)]) {
      _trace(
        canvas,
        Path()
          ..moveTo(line, 499)
          ..lineTo(line, 560)
          ..moveTo(edge, 515)
          ..lineTo(line, 515)
          ..moveTo(edge, 535)
          ..lineTo(line, 535),
      );
    }
  }

  void _neck(Canvas canvas, Pose p) {
    final neck = Path();
    for (final n in p.neck) {
      neck
        ..moveTo(n.dx, 300)
        ..lineTo(n.dx, 383);
    }
    _trace(canvas, neck);
  }

  void _headShape(Canvas canvas) {
    canvas.drawCircle(_head, _headRadius, _paper);
    _trace(canvas, Path()..addOval(Rect.fromCircle(center: _head, radius: _headRadius)));
  }

  /// [alpha] < 1 is the near ear fading in on top of the head outline.
  void _ear(Canvas canvas, double side, double yaw, double nod, double alpha) {
    final a = side * math.pi / 2 + yaw;
    final c = Offset(_head.dx + _earOrbit * math.sin(a), 226 - nod * 3);
    final ear = Path()..addOval(Rect.fromCircle(center: c, radius: _earRadius));
    final curl = Path()
      ..moveTo(c.dx + side * 4, c.dy - 4)
      ..quadraticBezierTo(c.dx - side * 9, c.dy + 3, c.dx - side * 23, c.dy + 20);
    if (alpha < 1) {
      canvas.saveLayer(
        Rect.fromCircle(center: c, radius: _earRadius + 12),
        Paint()..color = Color.fromRGBO(0, 0, 0, alpha),
      );
    }
    canvas.drawPath(ear, _paper);
    _trace(canvas, ear);
    _trace(canvas, curl);
    if (alpha < 1) canvas.restore();
  }

  void _face(Canvas canvas, double yaw, double nod) {
    final dy = nod * 8;
    double x(double angle) => _head.dx + _faceRadius * math.sin(angle + yaw);

    final open = rig.eyeOpen;
    final eyes = Path();
    for (final side in const [-1.0, 1.0]) {
      final ex = x(side * _eyeAngle);
      final ey = 216 + dy;
      if (open > 0.35) {
        final h = 8 * (open - 0.35) / 0.65 * (1 + 0.35 * rig.pop);
        eyes
          ..moveTo(ex, ey - h)
          ..lineTo(ex, ey + h);
      } else {
        eyes
          ..moveTo(ex - 8, ey + 1)
          ..quadraticBezierTo(ex, ey + 8, ex + 8, ey + 1);
      }
    }
    _trace(canvas, eyes);

    final sag = 11 * (1 - 0.55 * rig.sleep + 0.35 * rig.pop);
    final smile = <Offset>[];
    for (var i = 0; i <= 6; i++) {
      final u = -1 + i / 3;
      smile.add(Offset(x(u * _smileAngle), 243 + sag * (1 - u * u) + dy));
    }
    _trace(canvas, _smoothOpen(smile));
  }

  void _hair(Canvas canvas, Pose p) {
    final hair = Paint()
      ..color = _solid.color
      ..style = PaintingStyle.fill;
    final edge = Paint()
      ..color = _solid.color
      ..style = PaintingStyle.stroke
      ..strokeWidth = 4
      ..strokeJoin = StrokeJoin.round;
    for (final wedge in [p.hairLeft, p.hairRight]) {
      final path = Path()..addPolygon(wedge, true);
      canvas
        ..drawPath(path, hair)
        ..drawPath(path, edge);
    }
  }

  /// The crown is keyframed. The visor, seam and strap are 3D geometry
  /// turned by the cap yaw and seen from just above, so the visor swings
  /// round the crown as a solid bill and the seam wraps with it.
  void _cap(Canvas canvas, Pose p, double nod) {
    canvas.save();
    canvas.translate(0, rig.capLift + nod * 3);

    final from = p.domeFrom * math.pi / 180;
    final to = p.domeTo * math.pi / 180;
    final outline = <Offset>[];
    for (var i = 0; i <= 14; i++) {
      final a = from + (to - from) * i / 14;
      outline.add(p.domeCenter + Offset(math.cos(a), -math.sin(a)) * p.domeRadius);
    }
    outline.addAll(p.capBottom.reversed);
    final crown = _smoothClosed(outline);

    final cam = _CapCamera(
      pivot: p.domeCenter.dx,
      yaw: rig.turn * LookAtMeMotion.capYaw,
      elevation: LookAtMeMotion.capElevation + nod * LookAtMeMotion.nodElevation,
    );
    final visor = _Visor(cam, p.domeRadius);

    // Outline first, so the seam is never cut by it.
    _trace(canvas, crown);
    _trace(canvas, visor.rim);

    canvas.saveLayer(null, Paint()..color = Color.fromRGBO(0, 0, 0, rig.fill));
    final black = Paint()..color = LookAtMeColors.ink;
    canvas
      ..drawPath(crown, black)
      ..drawPath(visor.skirt, black)
      ..drawPath(visor.top, black)
      ..drawPath(visor.underside, black)
      ..drawPath(visor.edge, black)
      ..drawPath(
        visor.rim,
        Paint()
          ..color = LookAtMeColors.ink
          ..style = PaintingStyle.stroke
          ..strokeWidth = 11
          ..strokeJoin = StrokeJoin.round
          ..strokeCap = StrokeCap.round,
      );

    final white = Paint()
      ..color = LookAtMeColors.background
      ..style = PaintingStyle.stroke
      ..strokeWidth = LookAtMeSpace.stroke
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;
    canvas
      ..drawPath(visor.seam, white)
      ..drawPath(_strap(cam, p), white);
    canvas.restore();
    canvas.restore();
  }

  /// White strap on the crown, on a sphere around the dome centre. It turns
  /// at half the cap yaw, as if it sat higher up the crown than it is drawn.
  Path _strap(_CapCamera cam, Pose p) {
    final strap = _CapCamera(
      pivot: cam.pivot,
      yaw: cam.yaw * 0.5,
      elevation: cam.elevation,
    );
    const lat = 33.7 * math.pi / 180;
    final r = p.domeRadius;
    final path = Path();
    var first = true;
    for (var i = 0; i <= 8; i++) {
      final a = (-0.21 + 0.42 * i / 8);
      final pt = strap.project(
        r * math.cos(lat) * math.sin(a),
        p.domeCenter.dy - r * math.sin(lat),
        r * math.cos(lat) * math.cos(a),
      );
      if (pt.z < 8) continue;
      first ? path.moveTo(pt.dx, pt.dy) : path.lineTo(pt.dx, pt.dy);
      first = false;
    }
    return path;
  }

  /// Three monoline z's drifting up off the cap while he sleeps.
  void _snore(Canvas canvas, Pose p) {
    if (rig.sleep <= 0.01) return;
    final paint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 5
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;
    final origin = p.domeCenter + const Offset(96, -62);
    for (var i = 0; i < 3; i++) {
      final f = (rig.snore * 0.5 + i / 3) % 1;
      final h = 6 + 9 * f;
      final c = origin + Offset(44 * f + 7 * math.sin(f * 7), -96 * f);
      paint.color = LookAtMeColors.ink.withValues(alpha: rig.sleep * math.sin(math.pi * f));
      canvas.drawPath(
        Path()
          ..moveTo(c.dx - h, c.dy - h)
          ..lineTo(c.dx + h, c.dy - h)
          ..lineTo(c.dx - h, c.dy + h)
          ..lineTo(c.dx + h, c.dy + h),
        paint,
      );
    }
  }

  /// Draws [path] with the entrance trace applied.
  void _trace(Canvas canvas, Path path) {
    final t = rig.trace;
    if (t >= 1) {
      canvas.drawPath(path, _ink);
      return;
    }
    if (t <= 0) return;
    for (final m in path.computeMetrics()) {
      canvas.drawPath(m.extractPath(0, m.length * t), _ink);
    }
  }

  /// A quadratic curve that passes through the middle of three points.
  static Path _quadThrough(Path path, List<Offset> p, {bool move = true}) {
    final control = p[1] * 2 - (p[0] + p[2]) / 2;
    if (move) path.moveTo(p[0].dx, p[0].dy);
    return path..quadraticBezierTo(control.dx, control.dy, p[2].dx, p[2].dy);
  }

  /// Rounds a polyline by curving through segment midpoints.
  static Path _smoothOpen(List<Offset> p) {
    final path = Path()..moveTo(p.first.dx, p.first.dy);
    for (var i = 1; i < p.length - 1; i++) {
      final m = (p[i] + p[i + 1]) / 2;
      path.quadraticBezierTo(p[i].dx, p[i].dy, m.dx, m.dy);
    }
    return path..lineTo(p.last.dx, p.last.dy);
  }

  static Path _smoothClosed(List<Offset> p) {
    final n = p.length;
    final start = (p[n - 1] + p[0]) / 2;
    final path = Path()..moveTo(start.dx, start.dy);
    for (var i = 0; i < n; i++) {
      final m = (p[i] + p[(i + 1) % n]) / 2;
      path.quadraticBezierTo(p[i].dx, p[i].dy, m.dx, m.dy);
    }
    return path..close();
  }

  static double _smooth(double a, double b, double x) {
    final t = ((x - a) / (b - a)).clamp(0.0, 1.0);
    return t * t * (3 - 2 * t);
  }

  @override
  bool shouldRepaint(CharacterPainter old) => old.rig != rig;
}

/// Orthographic camera for the cap: turns points about a vertical axis
/// through [pivot], then tilts by [elevation] (positive is from above).
class _CapCamera {
  _CapCamera({required this.pivot, required this.yaw, required this.elevation})
    : _sy = math.sin(yaw),
      _cy = math.cos(yaw),
      _se = math.sin(elevation),
      _ce = math.cos(elevation);

  final double pivot;
  final double yaw;
  final double elevation;
  final double _sy, _cy, _se, _ce;

  static const _horizon = 151.0;

  /// [x] across, [y] down (frame points), [z] toward the viewer.
  ({double dx, double dy, double z}) project(double x, double y, double z) {
    final rx = x * _cy + z * _sy;
    final rz = -x * _sy + z * _cy;
    return (dx: pivot + rx, dy: _horizon + (y - _horizon) * _ce + rz * _se, z: rz);
  }
}

/// The visor: a plate from the crown's front rim, which rises toward the
/// middle, out to an elliptical lip. It tips down further as it turns side
/// on, like the drawn side poses, so the bill reads fat in profile.
class _Visor {
  _Visor(_CapCamera cam, double radius) {
    const steps = 28;
    const span = 88 * math.pi / 180;
    const depth = 85.0;
    const rise = 54.0;
    const thick = 9.0;
    final droop = 12 + 32 * (math.sin(cam.yaw) / math.sin(LookAtMeMotion.capYaw)).abs();
    final inner = <Offset>[];
    final outer = <Offset>[];
    final low = <Offset>[];
    final seamPts = <({double dx, double dy, double z})>[];
    for (var i = 0; i <= steps; i++) {
      final a = -span + 2 * span * i / steps;
      final s = math.sin(a);
      final c = math.cos(a);
      final y = 151 - rise * c * c;
      final pIn = cam.project(radius * s, y, radius * c);
      final pOut = cam.project(radius * s, y + droop * c, (radius + depth) * c);
      inner.add(Offset(pIn.dx, pIn.dy));
      outer.add(Offset(pOut.dx, pOut.dy));
      low.add(Offset(pOut.dx, pOut.dy + thick));
      if (a.abs() < 76 * math.pi / 180) seamPts.add(pIn);
    }
    // The rim ring the visor hangs off, filled so the crown meets the visor
    // all the way round. Only the front of the rim rises.
    skirt = Path()
      ..addPolygon([
        for (var k = 0; k < 40; k++)
          () {
            final a = 2 * math.pi * k / 40;
            final c = math.max(0.0, math.cos(a));
            final pt = cam.project(radius * math.sin(a), 151 - rise * c * c, radius * math.cos(a));
            return Offset(pt.dx, pt.dy);
          }(),
      ], true);
    top = Path()..addPolygon([...inner, ...outer.reversed], true);
    underside = Path()..addPolygon([for (final o in inner) o.translate(0, thick), ...low.reversed], true);
    edge = Path()..addPolygon([...outer, ...low.reversed], true);
    rim = Path()..addPolygon(low, false);

    // Only the part of the seam facing the viewer; the rest is behind the crown.
    seam = Path();
    var pen = false;
    for (final pt in seamPts) {
      if (pt.z < 6) {
        pen = false;
        continue;
      }
      pen ? seam.lineTo(pt.dx, pt.dy) : seam.moveTo(pt.dx, pt.dy);
      pen = true;
    }
  }

  late final Path skirt;
  late final Path top;
  late final Path underside;
  late final Path edge;
  late final Path rim;
  late final Path seam;
}
