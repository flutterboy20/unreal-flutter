import 'package:flutter/animation.dart';

/// Animation timings.
abstract final class CrowdConnectMotion {
  /// Crowd → QR: squeeze into a cylinder, spiral into the wrapped code,
  /// spin it to the front, unroll flat.
  static const morph = Duration(milliseconds: 2600);

  /// QR → crowd is quicker.
  static const unmorph = Duration(milliseconds: 1500);

  /// Finder squares pulse once the code is complete.
  static const pulse = Duration(milliseconds: 560);

  static const ripple = Duration(milliseconds: 620);
  static const swap = Duration(milliseconds: 280);

  /// Idle rotation of the crowd cylinder, rad/s.
  static const spin = 0.32;

  /// Extra spin while the crowd squeezes, as a multiple of [spin].
  static const spinBoost = 5.0;

  /// Horizontal drag px per radian of rotation.
  static const dragPerRadian = 160.0;

  /// One avatar pops forward this often while idle.
  static const popEvery = 3.4;
  static const popLength = 2.4;
  static const popScale = 2.5;

  /// Brightness wave across the finished code.
  static const shimmerEvery = 3.0;

  static const Curve squeeze = Curves.easeInOutCubic;
  static const Curve land = Curves.easeOutBack;
  static const Curve swapCurve = Curves.easeOutCubic;
}
