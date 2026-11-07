import 'package:flutter/animation.dart';

import '../../core/motion/motion.dart';

/// Timings measured from the reference. See designs/digit-orb/reference/spec.md.
/// Engine timings are in seconds because the sphere runs on a raw ticker.
abstract final class DigitOrbMotion {
  // Entrance (polish).
  static const entrance = 1.8;
  static const textDelay = Duration(milliseconds: 700);
  static const enter = Duration(milliseconds: 650);
  static const stagger = Motion.stagger;
  static const Curve enterCurve = Motion.decelerate;

  // Reference cycle: 1.1 s rest, then a 2.5 s burst → sweep → converge.
  static const rest = 1.1;
  static const burst = 2.5;
  static const orbToRim = 0.35;
  static const sweepStart = 0.2;
  static const sweep = 1.1;
  static const convergeStart = 1.3;
  static const converge = 0.9;
  static const reform = 1.9;
  static const reformLength = 0.45;

  /// Idle spin of the sphere, radians per second (~30°/s, as in the reference).
  static const idleSpin = 0.52;

  /// Extra spin during the burst.
  static const burstSpin = 2.1;

  // Success (polish).
  static const successSweep = 0.9;
  static const boxLight = Duration(milliseconds: 260);
  static const boxLightStagger = Duration(milliseconds: 70);

  // Code boxes and keypad.
  static const caretBlink = Duration(milliseconds: 1050);
  static const digitPop = Duration(milliseconds: 320);
  static const keypad = Duration(milliseconds: 520);
  static const Curve keypadCurve = Cubic(0.16, 1, 0.3, 1);
}
