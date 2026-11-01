import 'package:flutter/animation.dart';

/// Animation timings.
abstract final class VinylConstellationMotion {
  /// Coins unfurl out of the focused one on load.
  static const enter = Duration(milliseconds: 1500);

  /// Stack ↔ constellation morph.
  static const morph = Duration(milliseconds: 1000);
  static const Curve morphCurve = Curves.easeInOutCubic;

  /// Tapped satellite travels to the centre, graph re-forms around it.
  static const refocus = Duration(milliseconds: 1000);
  static const Curve travelCurve = Curves.easeInOutCubic;
  static const Curve popCurve = Curves.easeOutBack;

  static const glow = Duration(milliseconds: 900);
  static const label = Duration(milliseconds: 320);

  /// Satellites drift on slow orbits.
  static const drift = Duration(seconds: 14);

  /// Fake beat that makes the waveform bars breathe.
  static const beat = Duration(milliseconds: 1800);

  /// Snap after a drag or fling in the stack.
  static final snap = SpringDescription.withDampingRatio(
    mass: 1,
    stiffness: 150,
    ratio: 0.92,
  );
}
