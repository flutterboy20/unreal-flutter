import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter/widgets.dart';

import '../model/layout.dart';
import '../model/photos.dart';
import '../theme.dart';
import 'lettering.dart';
import 'photo_art.dart';

/// Envelopes, drawn around their middle: the front with address and stamp, and
/// the back in layers, so a note can come out between them.
class EnvelopeArt {
  const EnvelopeArt(this.photos, this.text);

  final PhotoArt photos;
  final Lettering text;

  static const _ink = Color(0xFF1B1840);
  static const _w = 295.0 / 2, _h = 134.0 / 2;
  static final sheet = RRect.fromRectAndRadius(
    const Rect.fromLTRB(-_w, -_h, _w, _h),
    const Radius.circular(3),
  );

  /// The triangle that closes the envelope, hanging down from y 0.
  static Path _flap(double height) => Path()
    ..moveTo(-_w + 1, 0)
    ..lineTo(-15, height - 8)
    ..quadraticBezierTo(0, height + 2, 15, height - 8)
    ..lineTo(_w - 1, 0)
    ..close();

  static final _closing = _flap(80);

  /// Everything in front of the note: the bottom and side panels.
  static final _panels = Path()
    ..moveTo(-_w, -_h + 2)
    ..lineTo(-10, 4)
    ..quadraticBezierTo(0, 11, 10, 4)
    ..lineTo(_w, -_h + 2)
    ..lineTo(_w, _h - 3)
    ..quadraticBezierTo(_w, _h, _w - 3, _h)
    ..lineTo(-_w + 3, _h)
    ..quadraticBezierTo(-_w, _h, -_w, _h - 3)
    ..close();

  static final _seams = Path()
    ..moveTo(-_w + 2, _h - 2)
    ..lineTo(-14, 6)
    ..moveTo(_w - 2, _h - 2)
    ..lineTo(14, 6);

  /// Turns the envelope over around its long side. [angle] 0 is face up.
  static void turn(Canvas canvas, double angle) => canvas.transform(
    (Matrix4.identity()
          ..setEntry(3, 2, 0.0011)
          ..rotateX(angle))
        .storage,
  );

  void front(Canvas canvas, Color paper, String name, String subject, Photo stamp, double stuck) {
    canvas.drawRRect(sheet, _paper(paper));
    const left = -_w + 21.0, top = -_h + 17.0;
    text(name, ContactFilesText.name, _ink).paint(canvas, const Offset(left, top));
    text(subject, ContactFilesText.subject, _ink).paint(canvas, const Offset(left, top + 19));
    if (stuck <= 0) return;
    final lift = 1 - Curves.easeIn.transform(stuck);
    canvas
      ..save()
      ..translate(_w - 35, -_h + 38)
      ..rotate(0.02 + lift * 0.14)
      ..scale(1 + lift * 1.5);
    photos.paintStamp(canvas, stamp, lift: lift, opacity: math.min(1, stuck * 2.2));
    canvas.restore();
  }

  /// The part of the back that is behind the note. [open] is 0 with the flap
  /// down, 1 with it standing up.
  void behindNote(Canvas canvas, SectionColors colors, double open) {
    canvas.drawRRect(sheet, Paint()..color = Color.lerp(colors.tab, colors.ink, 0.15)!);
    if (open > 0.5) _drawFlap(canvas, colors.folders.first, open, inside: true);
  }

  void beforeNote(Canvas canvas, Color paper, SectionColors colors, double open) {
    canvas
      ..drawPath(
        _panels,
        Paint()
          ..color = ContactFilesColors.shadow.withValues(alpha: 0.22)
          ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 2.5),
      )
      ..drawPath(_panels, _paper(paper))
      ..drawPath(
        _seams,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 0.9
          ..color = ContactFilesColors.shadow.withValues(alpha: 0.13),
      );
    if (open <= 0.5) _drawFlap(canvas, paper, open, seal: colors.tab);
  }

  void _drawFlap(Canvas canvas, Color color, double open, {bool inside = false, Color? seal}) {
    final turn = math.cos(math.pi * open);
    canvas
      ..save()
      ..translate(0, -_h + 0.5)
      ..scale(1, turn);
    if (!inside) {
      canvas.drawPath(
        _closing.shift(const Offset(0, 2)),
        Paint()
          ..color = ContactFilesColors.shadow.withValues(alpha: 0.3)
          ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 3),
      );
    }
    final dark = inside ? 0.0 : (1 - turn) * 0.2;
    canvas.drawPath(_closing, Paint()..color = Color.lerp(color, ContactFilesColors.shadow, dark)!);
    if (seal != null) {
      canvas
        ..drawCircle(
          const Offset(0, 71.5),
          11,
          Paint()
            ..color = ContactFilesColors.shadow.withValues(alpha: 0.28)
            ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 1.6),
        )
        ..drawCircle(const Offset(0, 70), 11, Paint()..color = seal)
        ..drawCircle(
          const Offset(0, 70),
          8,
          Paint()
            ..style = PaintingStyle.stroke
            ..strokeWidth = 0.9
            ..color = const Color(0x66FFFFFF),
        );
    }
    canvas.restore();
  }

  static final _papers = <Color, Paint>{};

  static Paint _paper(Color color) => _papers[color] ??= Paint()
    ..shader = ui.Gradient.linear(const Offset(-60, -_h), const Offset(60, _h), [
      color,
      Color.lerp(color, ContactFilesColors.shadow, 0.045)!,
    ]);
}

/// The note inside. Its top edge is at y 0 and its middle at x 0.
class NoteArt {
  const NoteArt(this.text);

  final Lettering text;

  static const _size = FileLayout.note;
  static const _half = FileLayout.noteFold;
  static const _pad = FileLayout.notePadding;
  static const lineHeight = 31.0;

  static double get textWidth => _size.width - _pad * 2;

  /// [fold] is 0 folded in half and 1 lying flat; [ink] how much is written.
  /// [guide] shows the rest of the words faintly.
  void paint(
    Canvas canvas,
    SectionColors colors, {
    required double fold,
    String body = '',
    String sign = '',
    double ink = 0,
    bool guide = false,
    double shadow = 1,
  }) {
    final paper = Color.lerp(ContactFilesColors.paper, colors.tint, 0.32)!;
    final turn = -math.cos(math.pi * fold);
    final bottom = _half + (turn > 0 ? _half * turn : 0.0);
    if (shadow > 0) {
      sheetShadow(
        canvas,
        RRect.fromRectAndRadius(Rect.fromLTRB(-_size.width / 2, 0, _size.width / 2, bottom), const Radius.circular(3)),
        0,
        13,
        shadow,
      );
    }

    void page(double from, double to) {
      canvas
        ..save()
        ..clipRect(Rect.fromLTRB(-_size.width / 2, from, _size.width / 2, to))
        ..drawRRect(
          RRect.fromRectAndRadius(
            Rect.fromLTWH(-_size.width / 2, 0, _size.width, _size.height),
            const Radius.circular(3),
          ),
          Paint()..color = paper,
        );
      _lines(canvas, colors);
      _words(canvas, colors, body, sign, ink, guide);
      canvas.restore();
    }

    page(0, _half);
    canvas
      ..save()
      ..translate(0, _half)
      ..scale(1, turn);
    if (turn > 0) {
      canvas.translate(0, -_half);
      page(_half, _size.height);
      // The fold catches a little light and shade as it opens.
      canvas.drawRect(
        Rect.fromLTRB(-_size.width / 2, _half, _size.width / 2, _size.height),
        Paint()..color = ContactFilesColors.shadow.withValues(alpha: 0.2 * (1 - turn).clamp(0, 1)),
      );
    } else {
      canvas.drawRRect(
        RRect.fromRectAndCorners(
          Rect.fromLTWH(-_size.width / 2, 0, _size.width, _half),
          bottomLeft: const Radius.circular(3),
          bottomRight: const Radius.circular(3),
        ),
        Paint()..color = Color.lerp(paper, ContactFilesColors.shadow, 0.03 + 0.12 * (1 + turn))!,
      );
    }
    canvas.restore();
    canvas.drawRect(
      Rect.fromLTWH(-_size.width / 2, _half - 0.5, _size.width, 1),
      Paint()..color = ContactFilesColors.shadow.withValues(alpha: 0.06),
    );
  }

  void _lines(Canvas canvas, SectionColors colors) {
    final line = Paint()
      ..color = colors.tab.withValues(alpha: 0.17)
      ..strokeWidth = 0.8;
    for (var y = _pad + lineHeight - 4; y < _size.height - 12; y += lineHeight) {
      canvas.drawLine(Offset(-_size.width / 2 + _pad - 6, y), Offset(_size.width / 2 - _pad + 6, y), line);
    }
  }

  void _words(Canvas canvas, SectionColors colors, String body, String sign, double ink, bool guide) {
    if (body.isEmpty) return;
    final origin = Offset(-_size.width / 2 + _pad, _pad);
    final words = text(body, ContactFilesText.note, colors.ink, width: textWidth);
    if (guide && ink < 1) {
      text(body, ContactFilesText.note, colors.ink.withValues(alpha: 0.26), width: textWidth).paint(canvas, origin);
    }
    if (ink <= 0) return;
    final name = sign.isEmpty ? null : text(sign, ContactFilesText.note, colors.tab);
    final signAt = Offset(_size.width / 2 - _pad - (name?.width ?? 0), _size.height - _pad - lineHeight + 4);
    if (ink >= 1) {
      words.paint(canvas, origin);
      name?.paint(canvas, signAt);
      return;
    }
    // The pen runs along the lines, one after the other.
    final lines = words.computeLineMetrics();
    var left = ink * (lines.fold(0.0, (sum, l) => sum + l.width) + (name?.width ?? 0));
    for (final (i, line) in lines.indexed) {
      if (left <= 0) return;
      canvas
        ..save()
        ..clipRect(Rect.fromLTWH(origin.dx - 4, origin.dy + i * lineHeight - 4, 4 + math.min(left, line.width + 6), lineHeight + 4));
      words.paint(canvas, origin);
      canvas.restore();
      left -= line.width;
    }
    if (name == null || left <= 0) return;
    canvas
      ..save()
      ..clipRect(signAt - const Offset(4, 4) & Size(left + 4, lineHeight + 8));
    name.paint(canvas, signAt);
    canvas.restore();
  }
}
