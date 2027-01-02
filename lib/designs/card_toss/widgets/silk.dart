import 'dart:ui' as ui;

import 'package:flutter/rendering.dart';

import '../model/deck.dart';
import '../motion.dart';
import '../theme.dart';

/// Slow paint behind the cards, see shaders/card_toss/silk.frag.
class SilkPainter extends CustomPainter {
  SilkPainter(this.deck, this.shader, {required this.origin, required this.scale}) : super(repaint: deck);

  final Deck deck;
  final ui.FragmentShader shader;
  final Offset origin;
  final double scale;

  static Future<ui.FragmentProgram> load() => ui.FragmentProgram.fromAsset('shaders/card_toss/silk.frag');

  @override
  void paint(Canvas canvas, Size size) {
    final floods = deck.floods, held = deck.order.first;
    final a = deck.silk;
    final b = floods.isEmpty ? a : floods[0].silk;
    final c = floods.length < 2 ? b : floods[1].silk;
    final from = origin + Offset(0, -CardTossSpace.card.height * 0.3 * scale);
    final ripple = 1 - (1 - deck.ripple) * (1 - deck.ripple);

    var i = 0;
    void put(double v) => shader.setFloat(i++, v);
    void color(Color c) {
      put(c.r);
      put(c.g);
      put(c.b);
    }

    put(size.width);
    put(size.height);
    put(deck.time);
    put(from.dx);
    put(from.dy);
    put(floods.isEmpty ? 0 : floods[0].amount);
    put(floods.length < 2 ? 0 : floods[1].amount);
    put(origin.dx + held.x.value * scale);
    // Not further than a throw, so the next card doesn't drag the folds along.
    put(origin.dy + held.y.value.clamp(-CardTossMotion.apex, 200) * scale);
    put(deck.pull.value);
    put(deck.reduceMotion ? 1 : ripple);
    for (final s in [a, b, c]) {
      color(s.base);
      color(s.fold);
      color(s.glint);
    }
    canvas.drawRect(Offset.zero & size, Paint()..shader = shader);
  }

  @override
  bool shouldRepaint(SilkPainter old) =>
      old.deck != deck || old.shader != shader || old.origin != origin || old.scale != scale;
}
