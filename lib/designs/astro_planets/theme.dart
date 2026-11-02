import 'package:flutter/widgets.dart';
import 'package:google_fonts/google_fonts.dart';

/// Colors measured from the reference.
abstract final class AstroPlanetsColors {
  static const background = Color(0xFFFDFDFD);
  static const ink = Color(0xFF1E1E1E);
  static const icon = Color(0xFF3A3A3A);
  static const title = Color(0xFFA8A8A8);
  static const arc = Color(0xFFE2E2E2);
  static const underline = Color(0xFFA6A6A6);
  static const moon = Color(0xFF1E1E1E);
  static const visor = Color(0xFF050000);
}

/// Type scale from the reference, in the closest Google Font.
abstract final class AstroPlanetsText {
  /// The huge vertical planet name: ultra-thin geometric caps.
  static TextStyle get title =>
      GoogleFonts.raleway(fontSize: 80, fontWeight: FontWeight.w100, height: 1, color: AstroPlanetsColors.title);

  static TextStyle get logo => GoogleFonts.montserrat(
    fontSize: 17,
    fontWeight: FontWeight.w500,
    letterSpacing: 2.6,
    height: 1,
    color: AstroPlanetsColors.ink,
  );

  static TextStyle get label => GoogleFonts.montserrat(
    fontSize: 12.5,
    fontWeight: FontWeight.w600,
    letterSpacing: 7,
    height: 1,
    color: AstroPlanetsColors.ink,
  );
}

/// Geometry measured from the reference (393 logical wide).
abstract final class AstroPlanetsSpace {
  static const topBarY = 64.0;
  static const sideInset = 24.0;

  static const titleTop = 134.0;
  static const titleGap = 21.0;

  static const helmetWidth = 262.0;
  static const helmetTop = 288.0;

  /// Orbit arc: circle through the current planet (top) and its neighbours.
  static const arcRadius = 148.0;
  static const arcCenterFromBottom = 21.0;
  static const slotAngle = 0.976; // 56°
  static const currentDot = 27.0;
  static const sideDot = 15.0;
  static const arrowInset = 74.0;
  static const labelBelowTop = 63.0;
}
