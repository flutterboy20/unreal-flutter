import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter/widgets.dart';

import '../model/card_art.dart';
import '../model/postcard.dart';
import '../model/rack_scene.dart';
import '../model/space.dart';
import 'light.dart';

/// The card that has been taken out, from leaving its basket to going back.
class OpenCardPainter extends CustomPainter {
  OpenCardPainter(this.scene) : super(repaint: scene.card);

  final RackScene scene;

  @override
  void paint(Canvas canvas, Size size) {
    final out = scene.out, faces = scene.faces;
    if (out == null || faces == null || scene.outInRack || scene.phase.value == RackPhase.browsing) return;
    final cam = scene.camera, pose = scene.outPose, fly = scene.fly;
    final corners = cam.cardCorners(pose);
    final u = corners[1] - corners[0], v = corners[3] - corners[0];
    final back = u.dx * v.dy - u.dy * v.dx < 0;

    final outline = Path()..addPolygon(corners, true);
    canvas
      ..drawPath(
        outline.shift(Offset(7 * fly, 17 * fly)),
        Paint()
          ..color = const Color(0xFF5A3413).withValues(alpha: 0.26 * fly)
          ..maskFilter = MaskFilter.blur(BlurStyle.normal, 5 + 15 * fly),
      )
      ..drawPath(
        outline.shift(Offset(1.5 * fly, 3 * fly)),
        Paint()
          ..color = const Color(0xFF5A3413).withValues(alpha: 0.24 * fly)
          ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 4),
      );

    // The thickness of the stock, on the side turned towards the viewer.
    final edge = math.sin(pose.yaw) * 1.6 * cam.scale;
    if (edge.abs() > 0.1) {
      canvas.drawPath(
        outline.shift(Offset(back ? edge : -edge, 0)),
        Paint()..color = Color.lerp(const Color(0xFF9B846C), const Color(0xFFD9C3A4), (1 - edge) / 2)!,
      );
    }

    canvas.save();
    canvas.transform(cam.cardMatrix(pose).storage);
    if (back) {
      canvas
        ..translate(cardSize.width, 0)
        ..scale(-1, 1);
    }
    final light = ColorFilter.mode(Sunlight.on(pose, back: back), BlendMode.modulate);
    final note = scene.note;
    final image = !back ? faces.front : (note == null ? faces.back : faces.blankBack);
    canvas.drawImageRect(
      image,
      Rect.fromLTWH(0, 0, image.width.toDouble(), image.height.toDouble()),
      Offset.zero & cardSize,
      Paint()
        ..filterQuality = FilterQuality.medium
        ..isAntiAlias = true
        ..colorFilter = light,
    );
    if (back && note != null) {
      note.paint(canvas, scene.written);
      canvas.clipRect(Offset.zero & cardSize);
      CardArt.paintPostmark(canvas, postcards[out], scene.stamped);
    }
    _paintSheen(canvas, pose, back, fly);
    canvas.restore();
  }

  /// Light on the card's surface: a soft pool that follows the finger, and a
  /// streak that crosses the print as it turns.
  void _paintSheen(Canvas canvas, CardPose pose, bool back, double fly) {
    final rect = Offset.zero & cardSize;
    final press = scene.pressure;
    final strength = press.distance.clamp(0.0, 1.0);
    if (strength > 0.01) {
      canvas.drawRect(
        rect,
        Paint()
          ..blendMode = BlendMode.softLight
          ..shader = RadialGradient(
            center: Alignment(back ? -press.dx : press.dx, press.dy),
            radius: 0.95,
            colors: [
              Color.fromRGBO(255, 244, 220, 0.75 * strength),
              const Color(0x00FFF4DC), //
            ],
          ).createShader(rect),
      );
    }
    if (back) return;
    final x = 0.12 + wrapAngle(pose.yaw) * 1.25 + press.dy * 0.1;
    if (x < -0.7 || x > 1.7) return;
    canvas.drawRect(
      CardArt.photoRect,
      Paint()
        ..blendMode = BlendMode.screen
        ..shader = ui.Gradient.linear(
          Offset(cardSize.width * (x - 0.3), 60),
          Offset(cardSize.width * (x + 0.3), 130),
          [
            const Color(0x00FFEFD2),
            Color.fromRGBO(255, 239, 210, 0.2 * fly),
            Color.fromRGBO(255, 239, 210, 0.13 * fly),
            const Color(0x00FFEFD2),
          ],
          const [0, 0.2, 0.75, 1],
        ),
    );
  }

  @override
  bool shouldRepaint(OpenCardPainter old) => old.scene != scene;
}
