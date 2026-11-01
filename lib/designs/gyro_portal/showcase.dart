import 'package:flutter/widgets.dart';

import '../../core/showcase/showcase_driver.dart';

/// Widgets the showcase script targets. Put these keys on them in the screen.
abstract final class GyroPortalKeys {
  static const card = ValueKey('gyro-portal/card');
}

/// Scripted demo for screen recordings: the gallery's play button, or
/// /d/gyro-portal?autoplay=1&loop=1. The portal traces in and opens, a finger
/// stands in for the gyro (look left and right, then up and down), a tap
/// knocks the tube back, and it ends on the idle drift.
Future<void> showcase(ShowcaseDriver d) async {
  await d.wait(2600);
  await d.drag(GyroPortalKeys.card, const Offset(120, 0), ms: 2600, curve: const _LookAround());
  await d.wait(500);
  await d.drag(GyroPortalKeys.card, const Offset(0, 150), ms: 2200, curve: const _LookAround());
  await d.wait(700);
  await d.tap(GyroPortalKeys.card, at: const Alignment(0.1, 0.05));
  await d.wait(2200);
}

/// One press: out to one side (-1), across to the other (+1), back near centre.
class _LookAround extends Curve {
  const _LookAround();

  @override
  double transformInternal(double t) {
    if (t < 0.3) return -Curves.easeInOut.transform(t / 0.3);
    if (t < 0.8) return -1 + 2 * Curves.easeInOut.transform((t - 0.3) / 0.5);
    return 1 - 0.7 * Curves.easeInOut.transform((t - 0.8) / 0.2);
  }
}
