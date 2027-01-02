import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter/rendering.dart';

import '../model/deck.dart';
import '../model/wallet.dart';
import '../theme.dart';
import 'card_print.dart';

/// The stack, and the cards above it.
class StackPainter extends CustomPainter {
  StackPainter(this.deck, this.prints, {required this.origin, required this.scale}) : super(repaint: deck);

  final Deck deck;
  final CardPrints prints;

  /// Middle of the front card on screen, and screen pixels per card pixel.
  final Offset origin;
  final double scale;

  static final _edge = RRect.fromRectAndRadius(
    Rect.fromCenter(center: Offset.zero, width: CardTossSpace.card.width, height: CardTossSpace.card.height),
    const Radius.circular(CardTossSpace.radius),
  );
  static const _half = Size(176.5, 111);

  final _shadow = Paint();

  @override
  void paint(Canvas canvas, Size size) {
    canvas
      ..save()
      ..translate(origin.dx, origin.dy)
      ..scale(scale);
    for (final c in deck.order.reversed) {
      if (!c.above) _card(canvas, c);
    }
    for (final c in deck.air) {
      _card(canvas, c);
    }
    canvas.restore();
  }

  void _card(Canvas canvas, DeckCard c) {
    final pose = deck.poseOf(c);
    final turned = Matrix4.identity()
      ..setEntry(3, 2, 0.0011)
      ..rotateZ(pose.spin)
      ..rotateX(-pose.tumble)
      ..rotateY(pose.yaw);

    // Which side faces the viewer: the corners run clockwise, or don't.
    final a = MatrixUtils.transformPoint(turned, Offset(-_half.width, -_half.height));
    final b = MatrixUtils.transformPoint(turned, Offset(_half.width, -_half.height));
    final d = MatrixUtils.transformPoint(turned, Offset(-_half.width, _half.height));
    final ab = b - a, ad = d - a;
    final area = (ab.dx * ad.dy - ab.dy * ad.dx) / (4 * _half.width * _half.height);
    final back = area < 0, facing = area.abs().clamp(0.0, 1.0);

    canvas
      ..save()
      ..translate(pose.offset.dx, pose.offset.dy)
      ..scale(pose.scale);

    // The shadow falls further away, and gets softer, the higher the card is.
    final h = pose.height, soft = 9.0 + 17 * h;
    _shadow
      ..color = CardTossColors.shadow.withValues(alpha: (0.27 - 0.13 * h) * (0.35 + 0.65 * facing))
      ..maskFilter = MaskFilter.blur(BlurStyle.normal, soft);
    canvas
      ..save()
      ..translate(6 * h, 9 + 46 * h)
      ..transform(turned.storage)
      ..drawRRect(_edge.deflate(5), _shadow)
      ..restore()
      ..transform(turned.storage);
    if (back) canvas.transform((Matrix4.rotationY(math.pi)).storage);

    final image = (back ? prints.backs : prints.fronts)[c.index];
    canvas.drawImageRect(
      image,
      Offset.zero & Size(image.width.toDouble(), image.height.toDouble()),
      CardPrints.bounds,
      Paint()..filterQuality = FilterQuality.medium,
    );
    _light(canvas, c, pose, facing, back);
    canvas.restore();
  }

  void _light(Canvas canvas, DeckCard c, CardPose pose, double facing, bool back) {
    // Turned away from the light.
    if (facing < 0.98) {
      canvas.drawRRect(_edge, Paint()..color = CardTossColors.shadow.withValues(alpha: 0.30 * (1 - facing)));
    }
    final pearl = c.card.art == CardArt.rings && !back;
    final lean = pose.tumble + pose.yaw + pose.spin * 0.6 + pose.offset.dy / 500;
    if (pearl) {
      // Foil colors slide over the card with every move, and barely at rest.
      final s = lean * 420 + math.sin(deck.time * 0.5) * 60;
      canvas.drawRRect(
        _edge,
        Paint()
          ..blendMode = BlendMode.softLight
          ..shader = ui.Gradient.linear(
            Offset(-130 + s, -90),
            Offset(130 + s, 90),
            const [
              Color(0xB038E1FF), Color(0xB09B5CFF), Color(0xB0FF5CA8), //
              Color(0xB0FFC53D), Color(0xB04DFFB0), Color(0xB038E1FF),
            ],
            const [0, 0.2, 0.4, 0.6, 0.8, 1],
            TileMode.repeated,
          ),
      );
    }
    final strength = (math.sin(lean * 1.4).abs() * 0.45).clamp(0.0, 0.45) * facing;
    if (strength > 0.01) _sweep(canvas, 0.5 + 0.75 * math.sin(lean * 2.2), strength);
    final glint = deck.glint;
    if (glint != null && identical(c, deck.order.first)) {
      _sweep(canvas, -0.25 + 1.5 * glint, pearl ? 0.6 : 0.34);
    }
  }

  /// A slanted band of light, [at] 0..1 across the card.
  void _sweep(Canvas canvas, double at, double strength) {
    final x = (at - 0.5) * CardTossSpace.card.width * 1.3;
    final light = const Color(0xFFFFFFFF).withValues(alpha: strength);
    const clear = Color(0x00FFFFFF);
    canvas.drawRRect(
      _edge,
      Paint()
        ..shader = ui.Gradient.linear(
          Offset(x - 62, -24),
          Offset(x + 62, 24),
          [clear, light, light.withValues(alpha: strength * 0.35), clear],
          const [0, 0.45, 0.62, 1],
        ),
    );
  }

  @override
  bool shouldRepaint(StackPainter old) =>
      old.deck != deck || old.prints != prints || old.origin != origin || old.scale != scale;
}
