import 'package:flutter/animation.dart';

import '../../core/motion/motion.dart';

/// Timings measured from the reference. See designs/world-dial/reference/spec.md.
abstract final class WorldDialMotion {
  /// Hands sweep from midnight to their times on load.
  static const intro = Duration(milliseconds: 1500);
  static const introStagger = 0.06;
  static const Curve introCurve = Cubic(0.2, 0.9, 0.25, 1.0);

  /// Reset springs the offset back to now, with a tiny overshoot.
  static const reset = Duration(milliseconds: 850);
  static const Curve resetCurve = Cubic(0.32, 0.0, 0.12, 1.035);

  /// Switching the focused city rolls the time to that city.
  static const focus = Duration(milliseconds: 750);
  static const Curve focusCurve = Curves.easeInOutCubic;

  /// Ruler: minutes per logical pixel dragged, fling friction, snap step.
  static const minutesPerPixel = 2.4;
  static const flingDrag = 0.08;
  static const snapMinutes = 5;
  static const snap = Duration(milliseconds: 260);

  static const digit = Duration(milliseconds: 220);
  static const flip = Duration(milliseconds: 320);
  static const chip = Duration(milliseconds: 420);
  static const fade = Motion.base;
  static const stagger = Motion.stagger;
  static const Curve enterCurve = Motion.decelerate;
  static const Curve overshoot = Motion.overshoot;
}
