import 'package:flutter/animation.dart';

/// The design only moves with the gyro; everything timed here is the
/// polish layer.
abstract final class GyroPortalMotion {
  // Entrance, in seconds from load.
  static const rimTraceEnd = 0.9;
  static const Curve rimTraceCurve = Curves.easeInOutCubic;
  static const depthOpen = 0.35;
  static const ballsIn = 0.55;
  static const labelsIn = Duration(milliseconds: 1000);
  static const captionIn = Duration(milliseconds: 1150);
  static const labelFade = Duration(milliseconds: 600);
  static const Curve labelCurve = Curves.easeOutCubic;

  // Eye follow: (stiffness, damping ratio).
  static const eyeStiffness = 90.0;
  static const eyeDamping = 0.9;
  static const depthStiffness = 55.0;
  static const depthDamping = 0.5;
  // Balls: seconds per bounce, squash on landing, stretch in flight.
  static const bouncePeriod = 2.6;
  static const squash = 0.26;
  static const stretch = 0.07;
  static const contactWidth = 0.03;
  static const ballGrowStiffness = 120.0;
  static const ballGrowDamping = 0.45;
  static const kickStiffness = 6.0;
  static const kickDamping = 0.9;

  // Tilt: degrees of phone tilt for full eye travel, and the travel itself.
  static const tiltRange = 24.0;
  static const leanRange = 20.0;
  static const tiltSign = 1.0;
  static const eyeTravelX = 1.3;
  static const eyeTravelY = 1.0;

  /// Finger drag across half the card moves the eye this far.
  static const dragTravel = 1.25;

  // Idle wobble when nothing else drives the eye (no gyro, no finger).
  static const wobbleX = 0.38;
  static const wobbleY = 0.24;
  static const wobbleWithGyro = 0.08;

  // Tap: kick the balls higher, flash.
  static const kickVelocity = 1.2;
  static const glowDecay = 3.5;
}
