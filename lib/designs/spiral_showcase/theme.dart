import 'package:flutter/widgets.dart';
import 'package:google_fonts/google_fonts.dart';

/// Colors.
abstract final class SpiralShowcaseColors {
  static const background = Color(0xFF000000);
  static const text = Color(0xFFFFFFFF);
  static const label = Color(0xE6FFFFFF);

  // Flat card faces built in code.
  static const paper = Color(0xFFF7F7F5);
  static const ink = Color(0xFF111111);
  static const signalRed = Color(0xFFF2140C);
  static const globeBlue = Color(0xFF0B2FB4);
}

/// Type scale, in the closest Google Font.
abstract final class SpiralShowcaseText {
  static TextStyle get title => GoogleFonts.interTight(
    fontSize: 29,
    fontWeight: FontWeight.w500,
    height: 1,
    letterSpacing: -0.6,
    color: SpiralShowcaseColors.text,
  );

  static TextStyle get logo => GoogleFonts.interTight(
    fontSize: 12,
    fontWeight: FontWeight.w500,
    height: 1,
    letterSpacing: 0.6,
    color: SpiralShowcaseColors.text,
  );

  static TextStyle get label => GoogleFonts.interTight(
    fontSize: 6.5,
    fontWeight: FontWeight.w500,
    height: 1,
    letterSpacing: 0.4,
    color: SpiralShowcaseColors.label,
  );

  static TextStyle get cardCopy => GoogleFonts.interTight(
    fontSize: 8.6,
    fontWeight: FontWeight.w500,
    height: 1.08,
    letterSpacing: -0.15,
    color: SpiralShowcaseColors.ink,
  );

  static TextStyle get cardDisplay => GoogleFonts.anton(
    fontSize: 64,
    height: 1,
    letterSpacing: -1,
    color: SpiralShowcaseColors.signalRed,
  );
}

/// Spacing, sizes and radii (logical px at 393 wide).
abstract final class SpiralShowcaseSpace {
  static const edge = 9.0;
  static const cardWidth = 122.0;
  static const cardHeight = 164.0;
  static const cardRadius = 22.0;

  /// Width the spiral radii were measured at.
  static const referenceWidth = 393.0;
}
