import 'package:flutter/widgets.dart';

import '../../core/showcase/showcase_driver.dart';

/// Widgets the showcase script targets. Put these keys on them in the screen.
abstract final class CrowdConnectKeys {
  static const field = ValueKey('crowd-connect/field');
  static const cta = ValueKey('crowd-connect/cta');
}

/// Scripted demo for screen recordings: the gallery's play button, or
/// /d/crowd-connect?autoplay=1&loop=1. The crowd cylinder turns and an avatar
/// pops, a finger flicks it into a fast spin, then CONNECT spirals everyone
/// into a code wrapped on the cylinder that unrolls flat, pulses and shimmers,
/// and SHARE lets them loose again.
Future<void> showcase(ShowcaseDriver d) async {
  await d.wait(2200);
  await d.swipe(CrowdConnectKeys.field, const Offset(-230, 0), ms: 260);
  await d.wait(1300);
  await d.tap(CrowdConnectKeys.cta);
  await d.wait(4000);
  await d.tap(CrowdConnectKeys.cta);
  await d.wait(2000);
}
