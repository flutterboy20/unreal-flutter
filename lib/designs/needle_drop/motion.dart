import 'package:flutter/animation.dart';

import '../../core/motion/motion.dart';

/// Animation timings.
abstract final class NeedleDropMotion {
  /// Crate rises in on load.
  static const enter = Duration(milliseconds: 700);
  static const Curve enterCurve = Motion.decelerate;

  /// Whole pick-an-album sequence: crate exit, sleeve flip, hold, sleeve out,
  /// vinyl to the turntable. The intervals below are fractions of it.
  static const flow = Duration(milliseconds: 2900);
  static const crateExit = Interval(0, 0.13, curve: Motion.accelerate);
  static const flip = Interval(0.06, 0.30, curve: Cubic(0.2, 0.9, 0.3, 1.08));
  static const sleeveOut = Interval(0.58, 0.71, curve: Motion.accelerate);
  static const vinylOut = Interval(0.58, 0.76, curve: Curves.easeInOut);
  static const vinylGrow = Interval(0.80, 0.98, curve: Curves.easeInOutCubic);
  static const armIn = Interval(0.82, 1, curve: Motion.decelerate);

  /// Copy swaps between steps.
  static const copySwap = Duration(milliseconds: 380);
  static const wordStagger = Duration(milliseconds: 35);

  /// Crate settles on a card after a drag or fling.
  static final crateSpring = SpringDescription.withDampingRatio(
    mass: 1,
    stiffness: 140,
    ratio: 0.9,
  );

  /// Tonearm snapping onto the record or back to its rest.
  static final armSpring = SpringDescription.withDampingRatio(
    mass: 1,
    stiffness: 260,
    ratio: 0.55,
  );

  /// Record spin-up once the needle is down. The design turns at about
  /// 3 s a revolution, slower than a true 33⅓, so the label art stays readable.
  static const spinUp = Duration(milliseconds: 1100);
  static const rpm = 21.0;

  static const drop = Duration(milliseconds: 800);
  static const hintDelay = Duration(milliseconds: 1500);
  static const hintLoop = Duration(milliseconds: 2400);
  static const glowBreath = Duration(seconds: 4);
}
