import 'dart:math' as math;

import 'package:flutter/animation.dart';

import '../../core/motion/motion.dart';

/// Timings and rig limits.
abstract final class LookAtMeMotion {
  static const enter = Duration(milliseconds: 600);
  static const stagger = Motion.stagger;
  static const Curve enterCurve = Motion.decelerate;

  /// Face yaw at full turn; a touch past the side poses' 28.6° for depth.
  static const maxYaw = 32 * math.pi / 180;

  /// The cap swings further than the face, which sells the 3D: visor yaw at
  /// full turn, and the camera height it is seen from (positive is above).
  static const capYaw = 55 * math.pi / 180;
  static const capElevation = 12 * math.pi / 180;
  static const nodElevation = 10 * math.pi / 180;

  /// Device roll (degrees) that maps to a full turn, and its direction.
  static const tiltRange = 22.0;
  static const tiltSign = 1.0;

  /// Extra forward/back tilt (degrees) from the resting angle for a full nod.
  static const nodRange = 16.0;

  /// Head follow: soft lag with a whisper of overshoot.
  static const followStiffness = 150.0;
  static const followDamping = 0.8;

  /// Cap drop on entrance and hop on wake.
  static const capStiffness = 320.0;
  static const capDamping = 0.38;

  static const traceStart = 0.15;
  static const traceEnd = 1.05;
  static const fillStart = 0.65;
  static const fillEnd = 1.0;
  static const capDrop = 0.7;

  static const blink = 0.16;
  static const idleBeforeSleep = 4.0;
}
