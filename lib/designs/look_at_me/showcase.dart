import 'package:flutter/widgets.dart';

import '../../core/showcase/showcase_driver.dart';

/// Widgets the showcase script targets. Put these keys on them in the screen.
abstract final class LookAtMeKeys {
  static const stage = ValueKey('look-at-me/stage');
  static const menu = ValueKey('look-at-me/menu');
}

/// Scripted demo for screen recordings: the gallery's play button, or
/// /d/look-at-me?autoplay=1&loop=1. He draws himself in, follows one finger
/// sweep left then right, the menu folds, then he dozes off and snaps awake.
Future<void> showcase(ShowcaseDriver d) async {
  await d.wait(1600);
  await d.drag(
    LookAtMeKeys.stage,
    const Offset(165, -40),
    ms: 3000,
    curve: const _LookAround(),
    from: const Alignment(0, -0.22),
  );
  await d.wait(900);
  await d.tap(LookAtMeKeys.menu);
  await d.wait(700);
  await d.tap(LookAtMeKeys.menu);
  await d.wait(4700);
  await d.tap(LookAtMeKeys.stage, at: const Alignment(0, -0.22));
  await d.wait(1500);
}

/// One press: out to the left (-1), across to the right (+1), hold.
class _LookAround extends Curve {
  const _LookAround();

  @override
  double transformInternal(double t) {
    if (t < 0.3) return -Curves.easeInOut.transform(t / 0.3);
    if (t < 0.8) return -1 + 2 * Curves.easeInOut.transform((t - 0.3) / 0.5);
    return 1;
  }
}
