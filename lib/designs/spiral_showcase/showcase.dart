import 'package:flutter/widgets.dart';

import '../../core/showcase/showcase_driver.dart';

/// Widgets the showcase script targets. Put these keys on them in the screen.
abstract final class SpiralShowcaseKeys {
  static const stage = ValueKey('spiral-showcase/stage');
  static const hero = ValueKey('spiral-showcase/hero');
  static const chair = ValueKey('spiral-showcase/chair');
}

/// Scripted demo for screen recordings: the gallery's play button, or
/// /d/spiral-showcase?autoplay=1&loop=1. The deck unfurls on its own, a flick
/// spins the coil, the chair flies forward and back, a long press dives the
/// camera in, and a tap on the hero winds everything back into the deck.
Future<void> showcase(ShowcaseDriver d) async {
  // Hold + unfurl play on their own.
  await d.wait(2900);
  final stage = d.rectOf(SpiralShowcaseKeys.stage);
  await d.dragAt(
    stage.center + Offset(stage.width * 0.36, -stage.height * 0.12),
    Offset(-stage.width * 0.08, stage.height * 0.26),
    ms: 240,
    curve: Curves.easeIn,
  );
  await d.wait(800);
  await d.tap(SpiralShowcaseKeys.chair);
  await d.wait(900);
  await d.tapAt(stage.center + Offset(0, stage.height * 0.3));
  await d.wait(350);
  await d.longPress(SpiralShowcaseKeys.stage, holdMs: 600);
  await d.wait(1100);
  await d.tapAt(stage.center);
  await d.wait(800);
  await d.tap(SpiralShowcaseKeys.hero);
  await d.wait(1600);
}
