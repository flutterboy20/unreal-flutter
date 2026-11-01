import 'package:flutter/widgets.dart';

import '../../core/showcase/showcase_driver.dart';

/// Widgets the showcase script targets. Put these keys on them in the screen.
abstract final class VinylConstellationKeys {
  static const stack = ValueKey('vinyl-constellation/stack');
  static const graphToggle = ValueKey('vinyl-constellation/graph');
  static const stackToggle = ValueKey('vinyl-constellation/stack-toggle');
  static const history = ValueKey('vinyl-constellation/history');
  static const skip = ValueKey('vinyl-constellation/skip');
  static const heart = ValueKey('vinyl-constellation/heart');

  static ValueKey<String> slot(int i) => ValueKey('vinyl-constellation/slot/$i');
}

/// Scripted demo for screen recordings: the gallery's play button, or
/// /d/vinyl-constellation?autoplay=1&loop=1. Coins unfurl, the stack is
/// dragged and flung, then it bursts into the constellation and hops through
/// three related albums, leaving a gooey trail, and steps back once.
Future<void> showcase(ShowcaseDriver d) async {
  await d.wait(1600);
  await d.drag(VinylConstellationKeys.stack, const Offset(0, -150), ms: 700);
  await d.wait(500);
  await d.swipe(VinylConstellationKeys.stack, const Offset(0, 200));
  await d.wait(1100);
  await d.tap(VinylConstellationKeys.graphToggle);
  await d.wait(1400);
  await d.tap(VinylConstellationKeys.slot(1));
  await d.wait(1150);
  await d.tap(VinylConstellationKeys.slot(4));
  await d.wait(1100);
  await d.tap(VinylConstellationKeys.heart);
  await d.wait(400);
  await d.tap(VinylConstellationKeys.slot(2));
  await d.wait(1300);
  await d.tap(VinylConstellationKeys.history);
  await d.wait(1800);
}
