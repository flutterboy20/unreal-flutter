import 'package:flutter/widgets.dart';
import 'package:google_fonts/google_fonts.dart';

/// Colors.
abstract final class NeedleDropColors {
  static const background = Color(0xFF0A0A0C);
  static const backgroundDeep = Color(0xFF050505);
  static const text = Color(0xFFFFFFFF);
  static const skip = Color(0xFF6A6A6E);
  static const button = Color(0xFFFEFBFF);
  static const buttonText = Color(0xFF050505);

  // Vinyl
  static const vinyl = Color(0xFF0C0C0D);
  static const groove = Color(0xFF242125);
  static const grooveHi = Color(0xFF444346);
  static const deadWax = Color(0xFF070707);

  // Tonearm
  static const armBase = Color(0xFF111113);
  static const armBlock = Color(0xFF2A2A2D);
  static const armJoint = Color(0xFF1C1C1E);
}

/// Type scale (SF Pro), in the closest Google Font.
abstract final class NeedleDropText {
  static TextStyle get copy => GoogleFonts.inter(
    fontSize: 26,
    fontWeight: FontWeight.w700,
    height: 1.24,
    letterSpacing: -0.5,
    color: NeedleDropColors.text,
  );

  static TextStyle get skip => GoogleFonts.inter(
    fontSize: 14,
    fontWeight: FontWeight.w400,
    color: NeedleDropColors.skip,
  );

  static TextStyle get button => GoogleFonts.inter(
    fontSize: 17,
    fontWeight: FontWeight.w700,
    letterSpacing: -0.3,
    color: NeedleDropColors.buttonText,
  );

  static TextStyle get spineTitle => GoogleFonts.inter(
    fontSize: 8.5,
    fontWeight: FontWeight.w700,
    height: 1,
    color: NeedleDropColors.text,
  );

  static TextStyle get spineArtist => GoogleFonts.inter(
    fontSize: 8.5,
    fontWeight: FontWeight.w400,
    height: 1,
    color: const Color(0xCCFFFFFF),
  );
}

/// Spacing and radii.
abstract final class NeedleDropSpace {
  static const gutter = 32.0;
  static const cardInset = 36.0;
  static const spine = 12.0;
  static const buttonHeight = 56.0;
}
