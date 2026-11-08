import 'package:flutter/widgets.dart';
import 'package:google_fonts/google_fonts.dart';

/// Colors sampled from the reference video (lifted ~30%, the room was dim).
abstract final class PinchPagesColors {
  static const backdrop = Color(0xFF0B0909);

  // Card stack.
  static const deckCard = Color(0xFF3A3338);
  static const deckPill = Color(0xFF4E474C);
  static const deckEdge = Color(0x14FFFFFF);
  static const deckTitle = Color(0xFFEDE5EA);

  // Light pages.
  static const paper = Color(0xFFFFFBF8);
  static const ink = Color(0xFF1B1716);
  static const inkMuted = Color(0xFF948B88);
  static const inkFaint = Color(0xFFB4ABA8);
  static const composer = Color(0x8CFFFFFF);
  static const wash = Color(0xFFEDE8E8);
}

/// Type scale from the reference, in the closest Google Fonts.
abstract final class PinchPagesText {
  static TextStyle hero(double size) => GoogleFonts.interTight(
    fontSize: size,
    fontWeight: FontWeight.w700,
    height: 0.94,
    letterSpacing: -size * 0.022,
    color: const Color(0xFFFFFFFF),
  );

  static TextStyle deckTitle(
    Color color, {
    FontWeight weight = FontWeight.w700,
    double size = 23,
  }) => GoogleFonts.inter(
    fontSize: size,
    fontWeight: weight,
    height: 1.05,
    letterSpacing: -0.4,
    color: color,
  );

  static TextStyle get serif => GoogleFonts.libreCaslonText(
    fontSize: 17,
    height: 1.2,
    letterSpacing: -0.2,
    color: PinchPagesColors.ink,
  );

  static TextStyle get dateBold => GoogleFonts.inter(
    fontSize: 34,
    fontWeight: FontWeight.w700,
    height: 1.05,
    letterSpacing: -0.9,
    color: PinchPagesColors.ink,
  );

  static TextStyle get dateLight => GoogleFonts.inter(
    fontSize: 34,
    fontWeight: FontWeight.w400,
    height: 1.05,
    letterSpacing: -0.9,
    color: PinchPagesColors.inkMuted,
  );

  static TextStyle get tag => GoogleFonts.inter(
    fontSize: 11,
    fontWeight: FontWeight.w500,
    color: PinchPagesColors.inkFaint,
  );

  static TextStyle get body => GoogleFonts.inter(
    fontSize: 14,
    fontWeight: FontWeight.w500,
    height: 1.3,
    letterSpacing: -0.2,
    color: PinchPagesColors.ink,
  );

  static TextStyle get caption => GoogleFonts.inter(
    fontSize: 11,
    fontWeight: FontWeight.w600,
    letterSpacing: 1.4,
    color: const Color(0xB3FFFFFF),
  );

  static TextStyle get composer => GoogleFonts.inter(
    fontSize: 15,
    fontWeight: FontWeight.w400,
    color: PinchPagesColors.inkFaint,
  );
}

/// Geometry of the 393×852 reference frame.
abstract final class PinchPagesSpace {
  static const frame = Size(393, 852);
  static const deckInset = 10.0;
  static const deckRadius = 32.0;
  static const miniRadius = 14.0;
}
