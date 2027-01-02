import 'package:flutter/widgets.dart';

import '../../core/showcase/showcase_driver.dart';

/// Widgets the showcase script targets.
abstract final class CardTossKeys {
  static const card = ValueKey('card-toss/card');
}

/// Scripted demo for screen recordings: peek under the front card, throw a few
/// from different corners, turn one over, then run through the stack quickly.
Future<void> showcase(ShowcaseDriver d) async {
  const left = Alignment(-0.6, 0.3), right = Alignment(0.65, -0.3);
  Future<void> flick(Alignment from, {double by = -190, int ms = 190}) =>
      d.drag(CardTossKeys.card, Offset(from.x * -14, by), from: from, ms: ms, curve: Curves.easeIn);

  await d.wait(1100);
  // Not far enough: it drops back.
  await d.drag(CardTossKeys.card, const Offset(-10, -84), from: right, ms: 520, curve: Curves.easeInOut);
  await d.wait(350);
  await flick(right, by: -170, ms: 260);
  await d.wait(1000);
  await flick(left, by: -200, ms: 220);
  await d.wait(1000);
  await d.tap(CardTossKeys.card);
  await d.wait(900);
  await flick(right, by: -210, ms: 200);
  await d.wait(900);
  for (final from in [left, right, left]) {
    await flick(from, by: -230, ms: 130);
  }
  await d.wait(1900);
}
