import 'package:flutter/widgets.dart';
import 'package:google_fonts/google_fonts.dart';

/// Colors sampled from the reference (see spec.md).
abstract final class DigitOrbColors {
  static const background = Color(0xFF000000);
  static const ink = Color(0xFFFFFFFF);
  static const muted = Color(0xFF7D7D7D);
  static const boxBorder = Color(0xFF2C2C2C);
  static const boxBorderActive = Color(0xFFF2F2F2);
  static const boxDigit = Color(0xFF6E6E6E);
  static const keyFill = Color(0xFF0D0D0D);
  static const keyBorder = Color(0xFF1C1C1C);
}

/// Type scale from the reference. Sora is the closest Google match for the
/// wide grotesk title; body and digits are Inter.
abstract final class DigitOrbText {
  static TextStyle get title => GoogleFonts.sora(
    fontSize: 39.5,
    fontWeight: FontWeight.w400,
    height: 1.1,
    letterSpacing: -0.6,
    color: DigitOrbColors.ink,
  );

  static TextStyle get body => GoogleFonts.inter(
    fontSize: 13.4,
    fontWeight: FontWeight.w400,
    height: 1.55,
    color: DigitOrbColors.muted,
  );

  /// No color: CodeBox supplies it through DefaultTextStyle so it can animate.
  static TextStyle get boxDigit => GoogleFonts.inter(
    fontSize: 23,
    fontWeight: FontWeight.w300,
  );

  static TextStyle get footer => GoogleFonts.inter(
    fontSize: 11.6,
    fontWeight: FontWeight.w400,
    color: DigitOrbColors.muted,
  );

  static TextStyle get key => GoogleFonts.inter(
    fontSize: 24,
    fontWeight: FontWeight.w300,
    color: DigitOrbColors.ink,
  );

  /// Glyphs baked into the sphere's digit atlas.
  static TextStyle get sphereDigit => GoogleFonts.inter(
    fontSize: 56,
    fontWeight: FontWeight.w500,
    color: DigitOrbColors.ink,
  );
}

/// Spacing and geometry in logical px, measured at 393 wide.
abstract final class DigitOrbSpace {
  static const top = 47.0;
  static const orb = 252.0;
  static const orbToTitle = 43.0;
  static const titleToBody = 7.0;
  static const bodyToBoxes = 22.0;
  static const boxW = 48.6;
  static const boxH = 71.0;
  static const boxGap = 12.4;
  static const boxRadius = 7.0;
  static const boxesToFooter = 37.0;
  static const keyH = 48.0;
  static const keyGap = 8.0;
  static const keyRadius = 14.0;
}
