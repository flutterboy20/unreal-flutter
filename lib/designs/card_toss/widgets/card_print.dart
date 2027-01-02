import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter/painting.dart';

import '../model/wallet.dart';
import '../theme.dart';

const _size = CardTossSpace.card;

/// Both sides of every card, printed once. In the air they are just pictures,
/// however they are turned.
class CardPrints {
  CardPrints(double pixelRatio)
    : fronts = [for (final c in wallet) _print(pixelRatio, (canvas) => _front(canvas, c))],
      backs = [for (final c in wallet) _print(pixelRatio, (canvas) => _back(canvas, c))];

  final List<ui.Image> fronts;
  final List<ui.Image> backs;

  /// Clear space around the card in its picture, so its edges stay smooth
  /// when it is turned.
  static const bleed = 2.0;

  static Rect get bounds => Rect.fromCenter(
    center: Offset.zero,
    width: _size.width + bleed * 2,
    height: _size.height + bleed * 2,
  );

  void dispose() {
    for (final image in [...fronts, ...backs]) {
      image.dispose();
    }
  }
}

ui.Image _print(double scale, void Function(Canvas canvas) draw) {
  final recorder = ui.PictureRecorder();
  final canvas = Canvas(recorder)
    ..scale(scale)
    ..translate(CardPrints.bleed, CardPrints.bleed);
  final edge = RRect.fromRectAndRadius(Offset.zero & _size, const Radius.circular(CardTossSpace.radius));
  canvas
    ..save()
    ..clipRRect(edge);
  draw(canvas);
  canvas
    ..restore()
    // Light catching the rim of the plastic.
    ..drawRRect(
      edge.deflate(0.6),
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.2
        ..shader = ui.Gradient.linear(
          Offset.zero,
          Offset(_size.width * 0.5, _size.height),
          const [Color(0x8CFFFFFF), Color(0x1FFFFFFF), Color(0x2E000000)],
          const [0, 0.5, 1],
        ),
    );
  final picture = recorder.endRecording();
  final image = picture.toImageSync(
    (CardPrints.bounds.width * scale).ceil(),
    (CardPrints.bounds.height * scale).ceil(),
  );
  picture.dispose();
  return image;
}

void _text(Canvas canvas, String text, TextStyle style, Color color, Offset at, {bool right = false}) {
  final painter = TextPainter(
    text: TextSpan(text: text, style: style.copyWith(color: color)),
    textDirection: TextDirection.ltr,
  )..layout();
  painter
    ..paint(canvas, right ? at - Offset(painter.width, 0) : at)
    ..dispose();
}

void _front(Canvas canvas, BankCard c) {
  canvas.drawRect(Offset.zero & _size, Paint()..color = c.base);
  switch (c.art) {
    case CardArt.arcs:
      _arcs(canvas);
    case CardArt.shore:
      _shore(canvas);
    case CardArt.tiles:
      _tiles(canvas);
    case CardArt.rays:
      _rays(canvas);
    case CardArt.rings:
      _rings(canvas);
  }
  _text(canvas, c.bank, CardTossText.bank, c.ink, const Offset(24, 20));
  _chip(canvas, const Offset(24, 77));
  _contactless(canvas, const Offset(82, 93.5), c.ink);
  _text(canvas, '••••  ${c.last4}', CardTossText.number, c.ink, const Offset(24, 140));
  _text(canvas, holder, CardTossText.holder, c.ink, const Offset(24, 180));
}

void _back(Canvas canvas, BankCard c) {
  canvas
    ..drawRect(Offset.zero & _size, Paint()..color = c.base)
    ..drawRect(
      Offset.zero & _size,
      Paint()
        ..shader = ui.Gradient.linear(
          Offset.zero,
          Offset(_size.width, _size.height),
          const [Color(0x26FFFFFF), Color(0x00FFFFFF), Color(0x24000000)],
          const [0, 0.5, 1],
        ),
    )
    ..drawRect(const Rect.fromLTWH(0, 26, 353, 44), Paint()..color = CardTossColors.stripe)
    ..drawRRect(
      RRect.fromLTRBR(24, 92, 250, 126, const Radius.circular(5)),
      Paint()..color = CardTossColors.signature,
    );
  // A quick signature.
  final sign = Path()..moveTo(40, 112);
  for (var i = 0; i < 7; i++) {
    final x = 40.0 + i * 15, tall = const [13.0, 7.0, 11.0, 5.0, 12.0, 6.0, 4.0][i];
    sign.cubicTo(x + 5, 112 - tall, x + 11, 110 - tall, x + 8, 112);
    sign.quadraticBezierTo(x + 9, 117, x + 15, 111);
  }
  canvas.drawPath(
    sign,
    Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.7
      ..strokeCap = StrokeCap.round
      ..color = const Color(0xFF26307A),
  );
  _text(canvas, c.cvv, CardTossText.number, c.ink, const Offset(266, 99));
  final faint = c.ink.withValues(alpha: 0.78);
  _text(canvas, 'Valid thru', CardTossText.small, faint, const Offset(24, 156));
  _text(canvas, c.expires, CardTossText.number, c.ink, const Offset(24, 174));
  _text(canvas, c.bank, CardTossText.bank, c.ink, const Offset(329, 168), right: true);
}

void _chip(Canvas canvas, Offset at) {
  const w = 44.0, h = 33.0;
  final line = Paint()
    ..style = PaintingStyle.stroke
    ..strokeWidth = 1.2
    ..color = CardTossColors.chipLine;
  canvas
    ..save()
    ..translate(at.dx, at.dy)
    ..drawRRect(
      RRect.fromLTRBR(0, 0, w, h, const Radius.circular(7)),
      Paint()
        ..shader = ui.Gradient.linear(Offset.zero, const Offset(w, h), [
          const Color(0xFFFFEBB0),
          CardTossColors.chip,
          const Color(0xFFDDB461),
        ], const [0, 0.5, 1]),
    );
  for (final x in [15.0, 29.0]) {
    canvas
      ..drawLine(Offset(x, 0), Offset(x, h), line)
      ..drawLine(Offset(x < 20 ? 0 : 29, 11), Offset(x < 20 ? 15 : w, 11), line)
      ..drawLine(Offset(x < 20 ? 0 : 29, 22), Offset(x < 20 ? 15 : w, 22), line);
  }
  canvas.restore();
}

void _contactless(Canvas canvas, Offset at, Color ink) {
  final p = Paint()
    ..style = PaintingStyle.stroke
    ..strokeWidth = 2
    ..strokeCap = StrokeCap.round
    ..color = ink;
  for (var i = 0; i < 3; i++) {
    canvas.drawArc(Rect.fromCircle(center: at, radius: 5.0 + i * 5), -0.72, 1.44, false, p);
  }
}

/// Solstice: a low sun.
void _arcs(Canvas canvas) {
  const colors = [0xFFFF7A3D, 0xFFFFB02E, 0xFFFFE07A, 0xFFFF6FA3, 0xFFD91E4B, 0xFFFFF1C9];
  for (final (i, c) in colors.indexed) {
    canvas.drawCircle(Offset(_size.width, _size.height), 39.0 * (6 - i) - 10, Paint()..color = Color(c));
  }
}

/// Tidal: waves running up a beach, clear of the text on the left.
void _shore(Canvas canvas) {
  const bands = [
    (150.0, 0xFF2F56FF),
    (184.0, 0xFF4C86FF),
    (218.0, 0xFF57C4F5),
    (252.0, 0xFF8CF2D0),
    (286.0, 0xFFF2FFE9),
    (308.0, 0xFFFFD98A),
  ];
  double edge(double x, double y, int i) =>
      x + math.sin(y / 31 + i * 0.75) * (11 - i * 0.6) + math.sin(y / 14 + i * 1.9) * 3.2;
  for (final (i, (x, color)) in bands.indexed) {
    final path = Path()..moveTo(_size.width + 4, -4);
    for (var y = -4.0; y <= _size.height + 4; y += 3) {
      path.lineTo(edge(x, y, i), y);
    }
    path
      ..lineTo(_size.width + 4, _size.height + 4)
      ..close();
    canvas.drawPath(path, Paint()..color = Color(color));
  }
}

/// Meadow: quarter-circle petals.
void _tiles(Canvas canvas) {
  const colors = [0xFFFFD23F, 0xFF0B5C3C, 0xFFF7F3DF, 0xFFFF8FB8];
  const s = 55.5;
  for (var i = 0; i < 4; i++) {
    for (var j = 0; j < 4; j++) {
      final tile = Rect.fromLTWH(_size.width - s * (4 - i) + 19, j * s, s, s);
      final corner = [tile.topLeft, tile.topRight, tile.bottomRight, tile.bottomLeft][(i + 2 * j) % 4];
      canvas
        ..save()
        ..clipRect(tile)
        ..drawCircle(corner, s, Paint()..color = Color(colors[(i * 3 + j * 5) % 4]))
        ..restore();
    }
  }
}

/// Encore: a spotlight.
void _rays(Canvas canvas) {
  const center = Offset(268, 88);
  final ray = Paint()..color = const Color(0xFF5E22D6);
  for (var i = 0; i < 18; i++) {
    final a = i * math.pi / 9 + 0.06;
    canvas.drawPath(
      Path()
        ..moveTo(center.dx, center.dy)
        ..lineTo(center.dx + math.cos(a) * 500, center.dy + math.sin(a) * 500)
        ..lineTo(center.dx + math.cos(a + math.pi / 18) * 500, center.dy + math.sin(a + math.pi / 18) * 500)
        ..close(),
      ray,
    );
  }
  canvas
    ..drawCircle(center, 62, Paint()..color = const Color(0xFFFF7A5C))
    ..drawCircle(center, 45, Paint()..color = const Color(0xFFFFB7E6));
}

/// Halo: pearl, with rings pressed into it.
void _rings(Canvas canvas) {
  canvas.drawRect(
    Offset.zero & _size,
    Paint()
      ..shader = ui.Gradient.linear(
        Offset.zero,
        Offset(_size.width, _size.height),
        const [Color(0xFFBDF5FF), Color(0xFFE5C6FF), Color(0xFFFFC9DE), Color(0xFFFFF0B3), Color(0xFFB8FFD9)],
        const [0, 0.3, 0.55, 0.78, 1],
      ),
  );
  final ring = Paint()
    ..style = PaintingStyle.stroke
    ..strokeWidth = 1.5;
  for (var i = 0; i < 20; i++) {
    ring.color = const Color(0xFFFFFFFF).withValues(alpha: 0.95 - i * 0.042);
    canvas.drawCircle(const Offset(262, 111), 9.0 + i * 8, ring);
  }
}
