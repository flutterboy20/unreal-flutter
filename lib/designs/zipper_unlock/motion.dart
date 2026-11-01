import 'package:flutter/animation.dart';

/// Animation timings.
abstract final class ZipperUnlockMotion {
  /// Past this much of the track a release finishes the unzip.
  static const commit = 0.62;

  /// Track fractions per second that count as a downward fling.
  static const flingVelocity = 2.2;

  /// Rest of the way to the bottom after a committed release.
  static const finish = Duration(milliseconds: 260);
  static const Curve finishCurve = Curves.easeOutCubic;

  /// Early release: zips back with a small overshoot past the top.
  static final snapBack = SpringDescription.withDampingRatio(mass: 1, stiffness: 420, ratio: 0.65);

  /// Halves drop away to the bottom corners.
  static const fall = Duration(milliseconds: 520);
  static const Curve fallCurve = Curves.easeInCubic;

  /// A new fabric slides back in from the corners, then zips up.
  static const arrive = Duration(milliseconds: 460);
  static const Curve arriveCurve = Curves.easeOutCubic;
  static const zipUp = Duration(milliseconds: 620);
  static const Curve zipUpCurve = Curves.easeInOutCubic;

  /// "Hello!" letters: each fades in over a window of this timeline.
  static const hello = Duration(milliseconds: 1500);
  static const letterStagger = 0.085;
  static const letterSpan = 0.42;

  /// Swatch cards rise and fan out.
  static const fan = Duration(milliseconds: 900);
  static const fanDelay = Duration(milliseconds: 120);
  static const cardStagger = 0.07;
  static const cardSpan = 0.68;
  static const spread = Duration(milliseconds: 220);

  /// Idle hint: the slider nudges down once per period until touched.
  static const hint = Duration(milliseconds: 2600);
  static const hintNudge = 12.0;

  /// The pull tab springs back to hanging straight with a wobble.
  static final swing = SpringDescription.withDampingRatio(mass: 1, stiffness: 260, ratio: 0.3);
}
