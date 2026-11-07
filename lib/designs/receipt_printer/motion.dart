import 'dart:math' as math;

import 'package:flutter/animation.dart';

import '../../core/motion/motion.dart';

/// Timings measured from the reference. See designs/receipt-printer/reference/spec.md.
abstract final class ReceiptPrinterMotion {
  // Reference
  static const copyOut = Duration(milliseconds: 250);
  static const retract = Duration(milliseconds: 110);
  static const retractDelay = Duration(milliseconds: 170);
  static const print = Duration(milliseconds: 2500);
  static const Curve printCurve = Curves.easeOutCubic;

  // Polish
  static const stubFeed = Duration(milliseconds: 650);
  static const copyIn = Duration(milliseconds: 550);
  static const count = Duration(milliseconds: 900);
  static const stamp = Duration(milliseconds: 420);
  static const tearFall = Duration(milliseconds: 820);
  static const glow = Duration(milliseconds: 4200);
  static const Curve enter = Motion.decelerate;
  static const Curve exit = Motion.accelerate;

  /// Thermal printers feed in stop-go line steps.
  static const stepPx = 9.85;

  /// Hanging receipt: soft, under-damped.
  static final swing = SpringDescription.withDampingRatio(mass: 1, stiffness: 60, ratio: 0.16);

  /// Drag that doesn't tear springs back fast.
  static final pullBack = SpringDescription.withDampingRatio(mass: 1, stiffness: 520, ratio: 0.7);

  /// Monotonic stop-go staircase over a smooth feed distance.
  static double stepped(double d) => d - (stepPx / (2 * math.pi)) * math.sin(2 * math.pi * d / stepPx);
}
