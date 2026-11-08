import 'package:flutter/widgets.dart';

import '../../core/showcase/showcase_driver.dart';

/// Widgets the showcase script targets. Put these keys on them in the screen.
abstract final class PinchPagesKeys {
  static const stage = ValueKey('pinch-pages/stage');
  static ValueKey<String> card(int i) => ValueKey('pinch-pages/card-$i');
}

/// Scripted demo for screen recordings: the gallery's play button, or
/// /d/pinch-pages?autoplay=1&loop=1.
///
/// Good Morning settles in → pinch it into the stack → press-and-open the quiz
/// → pinch back → spread Good Morning open → pinch to end on the stack.
Future<void> showcase(ShowcaseDriver d) async {
  await d.wait(1500);
  final stage = d.rectOf(PinchPagesKeys.stage);
  final mid = stage.center;

  await d.pinch(mid, fromSpan: 300, toSpan: 120, ms: 620);
  await d.wait(900);

  await d.tap(PinchPagesKeys.card(1));
  await d.wait(1300);

  await d.pinch(mid + const Offset(0, 40), fromSpan: 290, toSpan: 120, ms: 600);
  await d.wait(900);

  final morning = d.rectOf(PinchPagesKeys.card(2));
  await d.pinch(morning.center, fromSpan: 90, toSpan: 300, ms: 560);
  await d.wait(1300);

  await d.pinch(mid, fromSpan: 300, toSpan: 120, ms: 620);
  await d.wait(1400);
}
