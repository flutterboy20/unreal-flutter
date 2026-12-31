import 'dart:math' as math;
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flutter/widgets.dart';

import '../model/card_art.dart';
import '../model/postcard.dart';
import '../model/rack_scene.dart';
import '../model/space.dart';
import '../theme.dart';
import 'light.dart';

/// The wire rack and the cards in it, drawn back to front.
class RackPainter extends CustomPainter {
  RackPainter(this.scene) : super(repaint: scene.rack);

  final RackScene scene;

  static const _h = RackSize.half;
  static const _d = RackSize.depth;

  late RackCamera _cam;

  @override
  void paint(Canvas canvas, Size size) {
    _cam = scene.camera;
    final parts = <(double, VoidCallback)>[
      (0, () => _paintPole(canvas, size)),
      for (var i = 0; i < 4; i++) _post(canvas, i),
      for (var s = 0; s < sideCount; s++) (math.cos(scene.sideYaw(s)) * (_h + _d / 2), () => _paintSide(canvas, s)),
    ]..sort((a, b) => a.$1.compareTo(b.$1));

    _paintFloor(canvas, behindPole: true);
    for (final (_, paint) in parts) {
      paint();
    }
    _paintFloor(canvas, behindPole: false);
  }

  Offset _at(double x, double y, double z, double yaw) => _cam.project(turn((x: x, y: y, z: z), yaw));

  // --- Metal ---

  void _paintPole(Canvas canvas, Size size) {
    final w = 18.0 * _cam.scale;
    final rect = Rect.fromLTRB(_cam.eye.dx - w / 2, 0, _cam.eye.dx + w / 2, size.height);
    canvas.drawRect(
      rect,
      Paint()
        ..shader = const LinearGradient(
          colors: [
            Color(0xFF8D7B6C),
            PostcardRackColors.poleLight,
            Color(0xFF75665C),
            PostcardRackColors.pole,
            Color(0xFF5E5049),
          ],
          stops: [0, 0.16, 0.42, 0.72, 1],
        ).createShader(rect),
    );
  }

  (double, VoidCallback) _post(Canvas canvas, int corner) {
    final x = corner == 0 || corner == 3 ? -_h : _h;
    final z = corner < 2 ? _h : -_h;
    final depth = turn((x: x, y: 0, z: z), scene.yaw).z;
    return (
      depth,
      () {
        final a = _at(x, RackSize.top, z, scene.yaw);
        final b = _at(x, RackSize.floor, z, scene.yaw);
        final near = ((depth / (_h * 1.42)) + 1) / 2;
        final w = (2.6 + near * 1.1) * _cam.scale;
        final line = Paint()..strokeCap = StrokeCap.round;
        canvas
          ..drawLine(a, b, line..color = Color.lerp(const Color(0xFFA08C76), const Color(0xFF7A6C61), near)!..strokeWidth = w)
          ..drawLine(
            a.translate(-w * 0.2, 0),
            b.translate(-w * 0.2, 0),
            line
              ..color = PostcardRackColors.wireLight.withValues(alpha: 0.35 + near * 0.35)
              ..strokeWidth = w * 0.3,
          );
      },
    );
  }

  /// One stroke for the wire's body and a thin one where it catches the sun.
  void _wires(Canvas canvas, List<Offset> points, {required double near}) {
    final data = Float32List(points.length * 2);
    for (var i = 0; i < points.length; i++) {
      data[i * 2] = points[i].dx;
      data[i * 2 + 1] = points[i].dy;
    }
    final s = _cam.scale;
    canvas
      ..drawRawPoints(
        ui.PointMode.lines,
        data,
        Paint()
          ..strokeWidth = (1.25 + near * 0.55) * s
          ..strokeCap = StrokeCap.round
          ..color = Color.lerp(const Color(0xFFB39A7E), PostcardRackColors.wire, near)!,
      )
      ..save()
      ..translate(-0.3 * s, -0.45 * s)
      ..drawRawPoints(
        ui.PointMode.lines,
        data,
        Paint()
          ..strokeWidth = 0.65 * s
          ..color = PostcardRackColors.wireLight.withValues(alpha: 0.3 + near * 0.55),
      )
      ..restore();
  }

  void _paintFloor(Canvas canvas, {required bool behindPole}) {
    const y = RackSize.floor;
    final yaw = scene.yaw;
    Offset p(double x, double z) => _at(x, y, z, yaw);
    double depthOf(double x, double z) => turn((x: x, y: y, z: z), yaw).z;
    final edges = [
      (p(-_h, _h), p(_h, _h), depthOf(0, _h)),
      (p(_h, _h), p(_h, -_h), depthOf(_h, 0)),
      (p(_h, -_h), p(-_h, -_h), depthOf(0, -_h)),
      (p(-_h, -_h), p(-_h, _h), depthOf(-_h, 0)),
      // The cross under the pole, as four spokes.
      (p(0, 0), p(0, _h), depthOf(0, _h / 2)),
      (p(0, 0), p(0, -_h), depthOf(0, -_h / 2)),
      (p(0, 0), p(_h, 0), depthOf(_h / 2, 0)),
      (p(0, 0), p(-_h, 0), depthOf(-_h / 2, 0)),
    ];
    final points = [
      for (final (a, b, z) in edges)
        if ((z < 0) == behindPole) ...[a, b],
    ];
    if (points.isNotEmpty) _wires(canvas, points, near: behindPole ? 0.35 : 0.9);
  }

  // --- Sides ---

  void _paintSide(Canvas canvas, int side) {
    final a = scene.sideYaw(side);
    final facing = math.cos(a);
    final near = (facing + 1) / 2;
    final inner = <Offset>[], outer = <Offset>[];
    Offset p(double u, double y, double w) => _at(u, y, _h + w, a);

    for (final tier in RackSize.tiers) {
      final top = tier - RackSize.basketHeight;
      // Rails between the posts, behind the cards.
      inner.addAll([
        p(-_h, tier, 0), p(_h, tier, 0), //
        p(-_h, tier - 74, 0), p(_h, tier - 74, 0),
      ]);
      for (final (l, r) in const [(-_h + 1, -2.0), (2.0, _h - 1)]) {
        inner.addAll([
          p(l, tier, 0), p(l, tier, _d), //
          p(r, tier, 0), p(r, tier, _d),
          p(l, top, 0), p(l, top, _d),
          p(r, top, 0), p(r, top, _d),
          p(l, tier, _d * 0.5), p(r, tier, _d * 0.5),
        ]);
        outer.addAll([
          p(l, tier, _d), p(r, tier, _d), //
          p(l, top, _d), p(r, top, _d),
          p(l, tier, _d), p(l, top, _d),
          p(r, tier, _d), p(r, top, _d),
        ]);
      }
    }

    final faces = facing >= 0;
    _wires(canvas, faces ? inner : outer, near: near * 0.8);
    final cards = [for (var i = 0; i < cardsPerSide; i++) side * cardsPerSide + i]
      // The column nearer the viewer goes last. It only matters edge-on.
      ..sort((x, y) => (x % 2 == 0 ? 1 : -1) * (math.sin(a) >= 0 ? 1 : -1) - (y % 2 == 0 ? 1 : -1) * (math.sin(a) >= 0 ? 1 : -1));
    for (final i in cards) {
      if (i == scene.out && !scene.outInRack) continue;
      _paintCard(canvas, i, i == scene.out ? scene.lift : 0);
    }
    _wires(canvas, faces ? outer : inner, near: near);
  }

  void _paintCard(Canvas canvas, int i, double lift) {
    final pose = scene.slotPose(i, lift: lift);
    final corners = _cam.cardCorners(pose);
    // Which face is showing follows from the way the corners run on screen.
    final u = corners[1] - corners[0], v = corners[3] - corners[0];
    final cross = u.dx * v.dy - u.dy * v.dx;
    if (cross.abs() < 60) {
      // Edge-on: just the thickness of the paper.
      canvas.drawLine(
        corners[0],
        corners[3],
        Paint()
          ..strokeWidth = 1.1 * _cam.scale
          ..color = const Color(0xFFCDB595),
      );
      return;
    }
    final back = cross < 0;
    final front = scene.deck.fronts[i], rear = scene.deck.backs[i];
    final face = back ? rear : front;
    if (face == null) return;

    canvas.save();
    canvas.transform(_cam.cardMatrix(pose).storage);
    if (back) {
      // Seen from behind, so it is mirrored back to be readable.
      canvas
        ..translate(cardSize.width, 0)
        ..scale(-1, 1);
    }
    final light = ColorFilter.mode(Sunlight.on(pose, back: back, indoors: back ? 0.42 : 0), BlendMode.modulate);
    final old = scene.deck.undeveloped[i];
    final develop = scene.developOf(i);
    if (!back && old != null && develop < 1) {
      _drawFace(canvas, old, light, 1);
      _drawFace(canvas, face, light, Curves.easeOut.transform(develop));
    } else {
      _drawFace(canvas, face, light, 1);
    }
    if (!back) _paintGlint(canvas, pose, i);
    canvas.restore();
  }

  static void _drawFace(Canvas canvas, ui.Image image, ColorFilter light, double opacity) {
    canvas.drawImageRect(
      image,
      Rect.fromLTWH(0, 0, image.width.toDouble(), image.height.toDouble()),
      Offset.zero & cardSize,
      Paint()
        ..filterQuality = FilterQuality.medium
        ..isAntiAlias = true
        ..color = Color.fromRGBO(255, 255, 255, opacity)
        ..colorFilter = light,
    );
  }

  /// Window light on the glossy print. It slides across as the rack turns.
  void _paintGlint(Canvas canvas, CardPose pose, int i) {
    final angle = wrapAngle(pose.yaw) + pose.roll * 2;
    final x = 0.18 + (angle - RackSize.restYaw) * 1.5 + (i % 2) * 0.62 + ((i % cardsPerSide) ~/ 2) * 0.07;
    if (x < -0.6 || x > 1.6) return;
    final rect = CardArt.photoRect;
    canvas.drawRect(
      rect,
      Paint()
        ..blendMode = BlendMode.screen
        ..shader = LinearGradient(
          begin: Alignment(x * 2 - 1.55, -0.55),
          end: Alignment(x * 2 - 0.45, 0.05),
          colors: const [Color(0x00FFE9C4), Color(0x38FFE9C4), Color(0x38FFE9C4), Color(0x00FFE9C4)],
          stops: const [0, 0.12, 0.88, 1],
        ).createShader(rect),
    );
  }

  @override
  bool shouldRepaint(RackPainter old) => old.scene != scene;
}
