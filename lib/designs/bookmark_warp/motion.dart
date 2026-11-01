import 'package:flutter/animation.dart';

/// Animation timings.
/// Everything runs on one timeline; values are milliseconds from the start.
abstract final class BookmarkWarpMotion {
  /// The logo holds this long before zooming, so recordings catch it.
  /// Every other value below is measured from the end of this hold.
  static const lead = 450.0;
  static const total = Duration(milliseconds: 7950);
  static const sceneEnd = 7500.0;

  // Intro: the logo zooms past the camera.
  static const logoZoom = (0.0, 300.0);
  static const Curve logoCurve = Curves.easeInCubic;

  // First saved card.
  static const heroPop = (330.0, 620.0);

  /// The timeline waits here for a tap on the hero card's badge.
  static const savePause = 1250.0;
  static const autoSave = Duration(milliseconds: 1400);
  static const save = Duration(milliseconds: 650);

  // Collage: drop start per card (after the hero), each drop lasts [drop].
  static const drops = [1400.0, 1470.0, 1570.0, 1730.0, 1870.0, 1930.0, 2050.0, 2120.0, 2200.0, 2420.0];
  static const drop = 320.0;
  static const camera = (1550.0, 2400.0);

  // Bookmark icon at the bottom.
  static const iconPop = (3030.0, 3300.0);

  // Warp: collage cards get sucked in, then the stream of images.
  static const suckStart = 4100.0;
  static const suckStagger = 45.0;
  static const suck = 430.0;
  static const stream = (4200.0, 5900.0);
  static const streamLife = (560.0, 760.0);
  static const streaks = (4050.0, 6000.0);

  // Bookmark rises to the center.
  static const rise = (5450.0, 6900.0);
  static const Curve riseCurve = Cubic(0.45, 0, 0.15, 1);

  /// Idle breathing glow on the final bookmark.
  static const breathe = Duration(milliseconds: 2400);
}
