import 'package:flutter/widgets.dart';

import '../../core/showcase/showcase_driver.dart';
import 'widgets/fabric.dart';

/// Widgets the showcase script targets. Put these keys on them in the screen.
abstract final class ZipperUnlockKeys {
  static const pull = ValueKey('zipper-unlock/pull');
  static ValueKey<String> card(Fabric fabric) => ValueKey('zipper-unlock/card-${fabric.name}');
}

/// Scripted demo for screen recordings: the gallery's play button, or
/// /d/zipper-unlock?autoplay=1&loop=1. Idle nudge, a half-hearted tug that
/// zips back, the full unzip to "Hello!", pick leather, unzip that too.
Future<void> showcase(ShowcaseDriver d) async {
  await d.wait(700);
  await d.drag(ZipperUnlockKeys.pull, const Offset(26, 210), ms: 550);
  await d.wait(350);
  await d.drag(ZipperUnlockKeys.pull, const Offset(-18, 640), ms: 850, curve: Curves.easeIn);
  await d.wait(1600);
  await d.tap(ZipperUnlockKeys.card(Fabric.leather), at: const Alignment(0.3, -0.8));
  await d.wait(1500);
  await d.drag(ZipperUnlockKeys.pull, const Offset(20, 640), ms: 850, curve: Curves.easeIn);
  await d.wait(2000);
}
