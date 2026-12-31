import 'package:flutter/widgets.dart';

import '../model/file_scene.dart';
import '../model/layout.dart';
import '../theme.dart';
import 'lettering.dart';

/// The room behind the drawer. It takes the tint of the folder that is held
/// up, and is flooded with its color once the letters are out. The title is
/// written on the wall, so the color uncovers the new one as it spreads.
class RoomPainter extends CustomPainter {
  RoomPainter(this.scene, this.text) : super(repaint: scene);

  final FileScene scene;
  final Lettering text;

  @override
  void paint(Canvas canvas, Size size) {
    final colors = scene.active?.contact.colors;
    final room = Offset.zero & size;
    if (colors == null) {
      canvas.drawRect(room, Paint()..color = ContactFilesColors.home);
      _title(canvas, 'contact files', ContactFilesColors.homeInk, scene.headerShift);
      return;
    }
    final title = scene.title.x;
    if (scene.flood.x < 1) {
      final tint = scene.tint.x.clamp(0.0, 1.0);
      canvas.drawRect(room, Paint()..color = Color.lerp(ContactFilesColors.home, colors.tint, tint)!);
      final ink = tint > 0.5 ? colors.ink : ContactFilesColors.homeInk;
      _title(canvas, 'contact files', ink, scene.headerShift - 12 * title, 1 - title * 0.9);
    }
    if (scene.flood.x <= 0) return;
    final from = scene.floodFrom * scene.layout.scale;
    final reach = [room.topLeft, room.topRight, room.bottomLeft, room.bottomRight]
        .map((c) => (c - from).distance)
        .reduce((a, b) => a > b ? a : b);
    final circle = Rect.fromCircle(center: from, radius: scene.flood.x * (reach + 2));
    canvas
      ..clipRect(room)
      ..drawOval(circle, Paint()..color = colors.flood)
      ..clipPath(Path()..addOval(circle));
    _title(canvas, 'letters from ${scene.active!.contact.name}', colors.onFlood, 16 * (1 - title), title);
  }

  void _title(Canvas canvas, String title, Color ink, double shift, [double opacity = 1]) {
    if (opacity <= 0) return;
    final words = text(title, ContactFilesText.header, ink);
    final at = Offset(FileLayout.margin, scene.layout.headerTop + shift);
    canvas
      ..save()
      ..scale(scene.layout.scale);
    if (opacity < 1) {
      canvas.saveLayer((at & words.size).inflate(4), Paint()..color = Color.fromRGBO(0, 0, 0, opacity.clamp(0, 1)));
    }
    words.paint(canvas, at);
    if (opacity < 1) canvas.restore();
    canvas.restore();
  }

  @override
  bool shouldRepaint(RoomPainter old) => old.scene != scene || old.text != text;
}
