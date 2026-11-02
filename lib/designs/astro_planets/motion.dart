import 'package:flutter/animation.dart';

import '../../core/motion/motion.dart';

/// Timings inferred from the reference still. See designs/astro-planets/reference/spec.md.
abstract final class AstroPlanetsMotion {
  /// One timeline for the whole entrance; elements take intervals of it.
  static const entrance = Duration(milliseconds: 1800);
  static const logo = Interval(0, 0.45, curve: Curves.easeOut);
  static const title = Interval(0.1, 0.6, curve: Motion.decelerate);
  static const helmet = Interval(0.16, 0.56, curve: Motion.decelerate);
  static const planet = Interval(0.3, 0.8, curve: Curves.easeOutCubic);
  static const arc = Interval(0.33, 0.78, curve: Curves.easeInOutCubic);
  static const dots = Interval(0.55, 0.85, curve: Motion.overshoot);
  static const label = Interval(0.6, 0.95, curve: Motion.decelerate);

  /// Moving the orbit by one planet.
  static const step = Duration(milliseconds: 750);
  static const Curve stepCurve = Curves.easeInOutCubic;

  /// Title letters swapping on a planet change.
  static const titleSwap = Duration(milliseconds: 1000);
  static const titleStagger = 0.06;

  static const labelSwap = Duration(milliseconds: 420);
  static const glint = Duration(milliseconds: 900);

  /// Ambient loops.
  static const float = Duration(seconds: 5);
  static const moons = Duration(seconds: 6);

  /// Logical px of horizontal drag that moves the orbit by one planet.
  static const dragPerSlot = 100.0;
}
