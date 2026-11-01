import 'package:flutter/widgets.dart';

/// Colors.
abstract final class BookmarkWarpColors {
  static const background = Color(0xFF000000);
  static const paper = Color(0xFFFFFFFF);

  /// Saved state of the hero card's badge (design #9279A5, brightened for video).
  static const saved = Color(0xFFA57CFF);

  /// Light streaks in the warp tunnel.
  static const streaks = [
    Color(0xFFFF6A2B),
    Color(0xFFFF2D55),
    Color(0xFFFFC24B),
    Color(0xFF4B7BFF),
    Color(0xFFB84BFF),
  ];
}

/// Geometry, as fractions of the screen.
abstract final class BookmarkWarpSpace {
  static const cardRadius = 10.0;

  /// Big logo on the intro page: width as a fraction of screen width, center.
  static const logoWidth = 0.61;
  static const logoCenter = Offset(0.5, 0.51);

  /// Height / width of the bookmark shape.
  static const bookmarkAspect = 1.215;

  /// Small bookmark icon: width as a fraction of screen width.
  static const iconWidth = 0.16;
  static const iconStartY = 0.885;
  static const iconEndY = 0.455;

  /// The collage pulls back toward this point (fractions of width, height).
  static const cameraAnchor = Offset(0.29, 0.04);
  static const cameraStartScale = 2.0;
}
