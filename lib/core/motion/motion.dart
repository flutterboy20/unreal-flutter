import 'package:flutter/widgets.dart';

/// Shared motion tokens. Designs keep their own timings in `motion.dart`
/// and fall back to these when a design doesn't say otherwise.
abstract final class Motion {
  static const fast = Duration(milliseconds: 150);
  static const base = Duration(milliseconds: 250);
  static const slow = Duration(milliseconds: 400);
  static const page = Duration(milliseconds: 550);

  /// Delay between items in a staggered entrance.
  static const stagger = Duration(milliseconds: 60);

  /// Material 3 standard: most on-screen movement.
  static const standard = Cubic(0.2, 0.0, 0.0, 1.0);

  /// Elements entering the screen.
  static const decelerate = Cubic(0.05, 0.7, 0.1, 1.0);

  /// Elements leaving the screen.
  static const accelerate = Cubic(0.3, 0.0, 0.8, 0.15);

  /// Small overshoot for pops, badges and toggles.
  static const overshoot = Curves.easeOutBack;

  /// Snappy iOS-like spring for drags that settle.
  static final spring = SpringDescription.withDampingRatio(
    mass: 1,
    stiffness: 380,
    ratio: 0.82,
  );
}
