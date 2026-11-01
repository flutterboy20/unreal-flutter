import 'package:flutter/animation.dart';

/// Animation timings.
abstract final class SpiralShowcaseMotion {
  /// Hero card alone over the title before the deck unfurls.
  static const hold = Duration(milliseconds: 1100);

  /// Deck → tower → whip → coiled spiral.
  static const unfurl = Duration(milliseconds: 2400);

  /// Spiral winding back into the deck.
  static const collapse = Duration(milliseconds: 1500);

  static const dive = Duration(milliseconds: 1000);
  static const diveBack = Duration(milliseconds: 1200);

  static const focus = Duration(milliseconds: 700);

  /// One sheen pass across the cards once the spiral settles.
  static const sheen = Duration(milliseconds: 1500);

  static const titleLetter = Duration(milliseconds: 520);
  static const titleStagger = Duration(milliseconds: 26);

  static const Curve diveCurve = Cubic(0.65, 0, 0.35, 1);
  static const Curve focusCurve = Cubic(0.2, 0.9, 0.2, 1);

  /// Radians per second the open spiral drifts on its own.
  static const drift = 0.05;

  /// How fast a flicked spin bleeds off, per second.
  static const spinFriction = 1.8;

  /// Period of the hero card's breathing while it waits in the deck.
  static const breathe = 1.8;
}
