import 'package:flutter/widgets.dart';
import 'package:google_fonts/google_fonts.dart';

/// Colors.
abstract final class LookAtMeColors {
  static const background = Color(0xFFFFFEFF);
  static const ink = Color(0xFF050506);
  static const muted = Color(0xFFC2BFC3);
}

/// Heavy condensed caps headline; Inter Tight is the closest Google Font.
abstract final class LookAtMeText {
  static TextStyle get headline => GoogleFonts.interTight(
    fontSize: 44,
    fontWeight: FontWeight.w800,
    height: 0.9,
    letterSpacing: -0.8,
    color: LookAtMeColors.ink,
  );
}

/// Spacing and the character's design frame, in points (402 wide).
abstract final class LookAtMeSpace {
  static const gutter = 34.0;
  static const top = 34.0;
  static const frameWidth = 402.0;
  static const characterHeight = 566.0;
  static const characterBottom = 64.0;
  static const stroke = 10.0;
}
