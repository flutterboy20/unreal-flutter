import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter/widgets.dart';

import '../theme.dart';
import 'postcard.dart';
import 'space.dart';

/// Prints postcards. Faces are drawn at [cardSize] and baked into images, so
/// the rack only has to move pictures around while it spins.
abstract final class CardArt {
  static const _photoInset = 13.75;
  static final photoRect = (Offset.zero & cardSize).deflate(_photoInset);
  static final _card = RRect.fromRectAndRadius(Offset.zero & cardSize, const Radius.circular(3));
  static const _stampRect = Rect.fromLTWH(157, 19, 72, 53);
  static const _margin = 20.0;

  /// Old print stock: soft blacks and a little yellow in the whites.
  static const _fadedInk = ColorFilter.matrix([
    0.995, 0.020, -0.015, 0, 12, //
    -0.030, 0.985, 0.005, 0, 9, //
    -0.020, 0.010, 0.860, 0, 14, //
    0, 0, 0, 1, 0,
  ]);

  static ui.Image bake(double pixelRatio, void Function(Canvas) paint) {
    final recorder = ui.PictureRecorder();
    final canvas = Canvas(recorder)..scale(pixelRatio);
    paint(canvas);
    final picture = recorder.endRecording();
    final image = picture.toImageSync(
      (cardSize.width * pixelRatio).round(),
      (cardSize.height * pixelRatio).round(),
    );
    picture.dispose();
    return image;
  }

  static void paintFront(Canvas canvas, Postcard card, ui.Image? photo) {
    canvas.drawRRect(_card, Paint()..color = PostcardRackColors.paperEdge);
    if (photo == null) {
      canvas.drawRect(
        photoRect,
        Paint()
          ..colorFilter = _fadedInk
          ..shader = LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [card.sky, card.ground],
            stops: const [0.25, 0.85],
          ).createShader(photoRect),
      );
    } else {
      canvas.drawImageRect(
        photo,
        _cover(photo, photoRect.size, 0.5),
        photoRect,
        Paint()
          ..filterQuality = FilterQuality.medium
          ..colorFilter = _fadedInk,
      );
    }
    // Keeps the lettering readable on a bright sky.
    canvas.drawRect(
      photoRect,
      Paint()
        ..shader = const LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [Color(0x66221408), Color(0x2E221408), Color(0x00221408)],
          stops: [0, 0.24, 0.42],
        ).createShader(photoRect),
    );
    _text('GREETINGS FROM', PostcardRackText.greetings).paint(canvas, const Offset(24, 25));
    _text(card.place, PostcardRackText.place).paint(canvas, const Offset(22, 38));
    canvas.drawRRect(
      _card.deflate(0.4),
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 0.8
        ..color = const Color(0x1F5B3A1E),
    );
  }

  /// [written] adds the note and the postmark, as on a card that was sent.
  static void paintBack(Canvas canvas, Postcard card, Postcard stamp, ui.Image? stampPhoto, {required bool written}) {
    canvas
      ..drawRRect(_card, Paint()..color = PostcardRackColors.paper)
      ..drawRRect(
        _card,
        Paint()
          ..shader = const RadialGradient(
            center: Alignment(-0.3, -0.5),
            radius: 1.2,
            colors: [Color(0x00000000), Color(0x12663A10)],
          ).createShader(Offset.zero & cardSize),
      );
    _text('POST CARD', PostcardRackText.postCard).paint(canvas, const Offset(_margin, 20));
    _paintStamp(canvas, card, stamp, stampPhoto);

    final rule = Paint()
      ..color = const Color(0x4D5B4634)
      ..strokeWidth = 0.7;
    const address = ['Noor & Ellis', '14 Linden Row', 'Bristol BS6 5QA'];
    for (var i = 0; i < address.length; i++) {
      final y = 98.5 + i * 21.3;
      canvas.drawLine(Offset(_margin, y), Offset(137, y), rule);
      _text(address[i], PostcardRackText.address).paint(canvas, Offset(26, y - 17));
    }
    canvas.drawLine(
      const Offset(_margin, 176),
      Offset(cardSize.width - _margin, 176),
      Paint()
        ..color = const Color(0x8A6B5747)
        ..strokeWidth = 1.1,
    );
    _text('Photo by ${card.photographer} on Unsplash', PostcardRackText.credit)
        .paint(canvas, const Offset(_margin, 331));

    if (written) {
      NoteInk(card).paint(canvas, 1);
      paintPostmark(canvas, card, 1);
    }
  }

  static void _paintStamp(Canvas canvas, Postcard card, Postcard stamp, ui.Image? photo) {
    // Paper with a row of holes torn through along each edge.
    var paper = Path()..addRect(_stampRect);
    final holes = Path();
    const pitch = 4.5;
    for (var x = _stampRect.left; x <= _stampRect.right + 0.1; x += pitch) {
      holes
        ..addOval(Rect.fromCircle(center: Offset(x, _stampRect.top), radius: 1.3))
        ..addOval(Rect.fromCircle(center: Offset(x, _stampRect.bottom), radius: 1.3));
    }
    for (var y = _stampRect.top; y <= _stampRect.bottom + 0.1; y += _stampRect.height / 12) {
      holes
        ..addOval(Rect.fromCircle(center: Offset(_stampRect.left, y), radius: 1.3))
        ..addOval(Rect.fromCircle(center: Offset(_stampRect.right, y), radius: 1.3));
    }
    paper = Path.combine(PathOperation.difference, paper, holes);
    canvas
      ..drawPath(
        paper.shift(const Offset(0.4, 1)),
        Paint()
          ..color = const Color(0x40402810)
          ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 1.2),
      )
      ..drawPath(paper, Paint()..color = const Color(0xFFF6EBDA));

    final art = _stampRect.deflate(3.6);
    if (photo == null) {
      canvas.drawRect(art, Paint()..color = Color.lerp(stamp.sky, stamp.ground, 0.5)!);
    } else {
      canvas.drawImageRect(
        photo,
        _cover(photo, art.size, 0.62),
        art,
        Paint()
          ..filterQuality = FilterQuality.medium
          ..colorFilter = _fadedInk,
      );
    }
    final value = _text(card.postage, PostcardRackText.postage);
    value.paint(canvas, Offset(art.left + 4, art.bottom - value.height - 3));
  }

  /// [press] goes from 0, the hand stamp in the air, to 1, inked on the card.
  static void paintPostmark(Canvas canvas, Postcard card, double press) {
    if (press <= 0) return;
    const center = Offset(142, 57);
    final lift = 1 + (1 - press) * 0.55;
    canvas
      ..save()
      ..translate(center.dx, center.dy)
      ..rotate(-0.09)
      ..scale(lift)
      ..translate(-center.dx, -center.dy);
    final ink = PostcardRackColors.postmark.withValues(alpha: 0.82 * press);
    final line = Paint()
      ..color = ink
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.15
      ..strokeCap = StrokeCap.round;
    canvas
      ..drawCircle(center, 27.5, line)
      ..drawCircle(center, 24.8, line..strokeWidth = 0.5);
    line.strokeWidth = 1.1;
    for (var i = 0; i < 4; i++) {
      final y = 36.0 + i * 6.3;
      final wave = Path()..moveTo(center.dx + 26, y);
      for (var x = center.dx + 26; x <= 232; x += 2) {
        wave.lineTo(x, y + math.sin((x - 142) * 0.32) * 2.1);
      }
      canvas.drawPath(wave, line);
    }
    final label = TextPainter(
      text: TextSpan(
        text: '${card.place.toUpperCase()}\n${card.date}',
        style: PostcardRackText.postmark.copyWith(color: ink),
      ),
      textAlign: TextAlign.center,
      textDirection: TextDirection.ltr,
    )..layout(maxWidth: 54);
    label.paint(canvas, center - Offset(label.width / 2, label.height / 2));
    canvas.restore();
  }

  static TextPainter _text(String text, TextStyle style) => TextPainter(
    text: TextSpan(text: text, style: style),
    textDirection: TextDirection.ltr,
    maxLines: 1,
  )..layout();

  /// The part of [image] that fills [box], [focus] down from its top.
  static Rect _cover(ui.Image image, Size box, double focus) {
    final w = image.width.toDouble(), h = image.height.toDouble();
    final k = math.min(w / box.width, h / box.height);
    final cw = box.width * k, ch = box.height * k;
    return Rect.fromLTWH((w - cw) / 2, (h - ch) * focus, cw, ch);
  }
}

/// The handwritten note, which can be drawn as far as the pen has come.
class NoteInk {
  NoteInk(Postcard card) {
    // Lines are laid out one by one, so each can be cut off where the pen is
    // without showing pieces of the next.
    var y = 194.0;
    void add(String text) {
      final line = _layout(text);
      _lines.add((text: line, area: Offset(CardArt._margin + 1, y) & line.size));
      y += line.height;
    }

    var line = '';
    for (final word in card.note.split(' ')) {
      final longer = line.isEmpty ? word : '$line $word';
      if (line.isNotEmpty && _layout(longer).width > 208) {
        add(line);
        line = word;
      } else {
        line = longer;
      }
    }
    add(line);
    final sign = _layout('– love, Ana');
    _lines.add((text: sign, area: Offset(cardSize.width - 26 - sign.width, y + 5) & sign.size));
    _length = _lines.fold(0, (sum, l) => sum + l.area.width);
  }

  static TextPainter _layout(String text) => TextPainter(
    text: TextSpan(text: text, style: PostcardRackText.note),
    textDirection: TextDirection.ltr,
  )..layout();

  final _lines = <({TextPainter text, Rect area})>[];
  late final double _length;

  void paint(Canvas canvas, double progress) {
    var ink = _length * progress;
    for (final (:text, :area) in _lines) {
      if (ink <= 0) return;
      final done = ink >= area.width;
      if (!done) {
        // The pen leans, so the edge of the ink does too.
        canvas
          ..save()
          ..clipPath(
            Path()
              ..moveTo(area.left - 6, area.top - 6)
              ..lineTo(area.left + ink + 4, area.top - 6)
              ..lineTo(area.left + ink - 4, area.bottom + 6)
              ..lineTo(area.left - 6, area.bottom + 6)
              ..close(),
          );
      }
      text.paint(canvas, area.topLeft);
      if (!done) canvas.restore();
      ink -= area.width;
    }
  }
}
