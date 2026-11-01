import 'package:flutter/widgets.dart';
import 'package:google_fonts/google_fonts.dart';

/// Colors (lifted slightly
/// on-screen look). The box interior colors live in the shader.
abstract final class GyroPortalColors {
  static const background = Color(0xFF000000);
  static const rimLight = Color(0xFFFFF3C4);
  static const rim = Color(0xFFE9C96B);
  static const rimDeep = Color(0xFF9C7A3A);
  static const rimGlow = Color(0xFFF2D27A);
  static const rimShadow = Color(0xB31E1406);
  static const rimBands = [
    Color(0xFFFFF4D6),
    Color(0xFFE4BF66),
    Color(0xFF7E5A24),
    Color(0xFFF2D58A),
    Color(0xFF6A4A1C),
    Color(0xFFD9B25C),
    Color(0xFF8C6A2E),
    Color(0xFFFFF4D6),
  ];
  static const titleTop = Color(0xFFF6E2A8);
  static const titleMid = Color(0xFFC9A04E);
  static const titleBottom = Color(0xFF7A5A28);
  static const caption = Color(0xD9F3EFFB);
  static const haze = Color(0xFF120D22);
}

/// Type from the design: SF Pro Display Bold, matched with Inter.
abstract final class GyroPortalText {
  static TextStyle get title => GoogleFonts.inter(
    fontSize: 34,
    fontWeight: FontWeight.w500,
    height: 1,
    letterSpacing: 3.2,
    color: GyroPortalColors.titleTop,
  );

  static TextStyle get caption => GoogleFonts.inter(
    fontSize: 15,
    fontWeight: FontWeight.w600,
    height: 1.3,
    letterSpacing: 0.4,
    color: GyroPortalColors.caption,
    shadows: const [Shadow(color: Color(0x66000000), blurRadius: 10)],
  );
}

/// Card geometry, in logical px unless noted. Box units: the window is 2 tall.
abstract final class GyroPortalSpace {
  static const cardWidthFactor = 0.78;
  static const cardMaxWidth = 330.0;
  static const cardAspect = 1.8;
  static const cardMaxHeightFactor = 0.74;
  static const cardCentreY = 0.47;
  static const radius = 20.0;
  static const rimWidth = 1.6;

  static const titleTop = 0.045;
  static const captionBottom = 0.07;

  /// Box depth and the eye's distance from the window, in box units.
  static const depth = 1.65;
  static const eyeDistance = 2.4;

  /// Depth of the labels behind the window, in box units (for parallax).
  static const titleDepth = 0.28;
  static const captionDepth = 0.2;

  /// Device px per logical px the 3D view renders at; upscaled beyond this.
  static const maxRenderScale = 2.0;
}
