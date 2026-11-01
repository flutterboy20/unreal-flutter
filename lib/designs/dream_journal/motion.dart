import 'package:flutter/animation.dart';

import '../../core/motion/motion.dart';

/// Animation timings.
abstract final class DreamJournalMotion {
  static const enter = Duration(milliseconds: 600);
  static const stagger = Motion.stagger;
  static const Curve enterCurve = Motion.decelerate;

  /// Closed book to open spread (~550 ms, plus lift).
  static const open = Duration(milliseconds: 1050);

  /// Phases of [open], as fractions of its timeline.
  static const Curve lift = Interval(0, 0.35, curve: Curves.easeOutCubic);
  static const Curve hinge = Interval(0.12, 0.82, curve: Curves.easeInOutCubic);
  static const Curve turn = Interval(0.28, 1, curve: Curves.easeInOutCubic);
  static const Curve titleOut = Interval(0.15, 0.45, curve: Curves.easeIn);
  static const Curve titleIn = Interval(0.4, 0.8, curve: Curves.easeOut);
  static const Curve footerOut = Interval(0, 0.4, curve: Motion.accelerate);
  static const Curve footerIn = Interval(0.45, 1, curve: Motion.decelerate);

  /// Page turn (~500 ms).
  static const flip = Duration(milliseconds: 620);
  static const Curve flipCurve = Curves.easeInOutCubic;

  /// Page grows into a full-screen card (~400 ms).
  static const expand = Duration(milliseconds: 520);
  static const Curve expandCurve = Curves.easeOutCubic;

  /// Dream text writing itself onto the page.
  static const typewriter = Duration(milliseconds: 900);

  /// One ambient clock; the loops below repeat a whole number of times in it
  /// so nothing jumps when it wraps.
  static const ambient = Duration(seconds: 24);
  static const floatCycles = 4;
  static const sheenCycles = 3;
  static const twinkleCycles = 10;

  static final SpringDescription spring = Motion.spring;
  static final SpringDescription softSpring =
      SpringDescription.withDampingRatio(mass: 1, stiffness: 220, ratio: 0.86);
}
