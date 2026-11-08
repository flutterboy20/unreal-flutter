import 'package:flutter/animation.dart';

/// Timings measured from the reference. See designs/habit-fan/reference/spec.md.
abstract final class HabitFanMotion {
  /// Fan deal-in on load (polish).
  static const enter = Duration(milliseconds: 1700);

  /// Camera zoom into a day: ~3 frames at 15 fps in the reference.
  static const zoomIn = Duration(milliseconds: 260);
  static const zoomOut = Duration(milliseconds: 220);
  static const Curve zoomCurve = Cubic(0.2, 0.0, 0.0, 1.0);

  /// Ring segments draw on after the zoom lands (polish).
  static const ringDraw = Duration(milliseconds: 650);

  /// Month fill fades in.
  static const highlight = Duration(milliseconds: 320);

  /// Habit toggle: segment weight + icon bounce.
  static const toggle = Duration(milliseconds: 520);

  /// Particle burst.
  static const burst = Duration(milliseconds: 900);

  /// Today halo breath and chip drift period.
  static const ambient = Duration(milliseconds: 2600);

  /// Chip orbit speed while focused, degrees per second (polish).
  static const chipDriftDegPerSec = 5.0;

  /// Dial settle spring.
  static final spring = SpringDescription.withDampingRatio(
    mass: 1,
    stiffness: 140,
    ratio: 0.9,
  );
}
