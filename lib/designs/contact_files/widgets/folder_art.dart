import 'dart:ui' as ui;

import 'package:flutter/widgets.dart';

import '../model/contacts.dart';
import '../model/layout.dart';
import '../theme.dart';
import 'lettering.dart';

/// A manila folder with its name tab at y 0. Shapes traced from the reference.
abstract final class FolderArt {
  static final _back = Path()
    ..moveTo(18, 16)
    ..quadraticBezierTo(15, 0, 30, 0)
    ..lineTo(97, 0)
    ..quadraticBezierTo(103, 0, 108, 4)
    ..lineTo(131, 22)
    ..quadraticBezierTo(136, 26, 143, 26)
    ..lineTo(366, 26)
    ..quadraticBezierTo(379, 26, 377, 40)
    ..lineTo(363, 195)
    ..lineTo(34, 195)
    ..close();

  static final _pocket = Path()
    ..moveTo(22, 14)
    ..quadraticBezierTo(20, 0, 35, 0)
    ..lineTo(363, 0)
    ..quadraticBezierTo(378, 0, 376, 14)
    ..lineTo(364, 168)
    ..quadraticBezierTo(362, 182, 348, 182)
    ..lineTo(50, 182)
    ..quadraticBezierTo(36, 182, 34, 168)
    ..close();

  /// A sheet as wide as the folder, with its tab on the other side.
  static final _card = Path()
    ..moveTo(23, 40)
    ..quadraticBezierTo(21, 26, 35, 26)
    ..lineTo(248, 26)
    ..quadraticBezierTo(254, 26, 259, 22)
    ..lineTo(284, 4)
    ..quadraticBezierTo(289, 0, 296, 0)
    ..lineTo(364, 0)
    ..quadraticBezierTo(379, 0, 377, 14)
    ..lineTo(361, 195)
    ..lineTo(38, 195)
    ..close();

  static final _paints = <(SectionColors, int), _FolderPaints>{};

  /// The index card behind the first folder of a letter.
  static void card(Canvas canvas, Contact contact, Lettering text) {
    final colors = contact.colors;
    canvas.drawPath(_card, Paint()..color = colors.tab);
    final letter = text(contact.section, ContactFilesText.letter, colors.folders.last);
    letter.paint(canvas, Offset(332 - letter.width / 2, 13.5 - letter.height / 2));
  }

  static void back(Canvas canvas, Contact contact, Lettering text) {
    final paints = _of(contact);
    canvas
      ..drawPath(_back, paints.back)
      ..drawPath(_back, paints.edge);
    text(contact.name, ContactFilesText.name, contact.colors.ink).paint(canvas, const Offset(29, 5.5));
  }

  /// The front of the folder, with its top edge at y 0.
  static void pocket(Canvas canvas, Contact contact) {
    final paints = _of(contact);
    canvas
      ..drawPath(_pocket, paints.pocket)
      ..drawPath(_pocket, paints.edge)
      ..drawLine(const Offset(33, 1.1), const Offset(365, 1.1), paints.shine);
  }

  static _FolderPaints _of(Contact c) => _paints[(c.colors, c.shade)] ??= _FolderPaints(c.colors, c.shade);
}

class _FolderPaints {
  _FolderPaints(SectionColors colors, int shade) {
    final face = colors.folder(shade), deep = Color.lerp(face, colors.tab, 0.16)!;
    back.shader = ui.Gradient.linear(const Offset(0, 24), const Offset(0, FileLayout.pocketOpen + 8), [face, deep]);
    pocket.shader = ui.Gradient.linear(Offset.zero, const Offset(0, FileLayout.pocketHeight), [
      Color.lerp(face, const Color(0xFFFFFFFF), 0.05)!,
      Color.lerp(face, colors.tab, 0.1)!,
    ]);
    edge.color = colors.tab.withValues(alpha: 0.6);
  }

  final back = Paint();
  final pocket = Paint();
  final edge = Paint()
    ..style = PaintingStyle.stroke
    ..strokeWidth = 0.8;
  final shine = Paint()
    ..color = const Color(0x4DFFFFFF)
    ..strokeWidth = 0.8;
}
