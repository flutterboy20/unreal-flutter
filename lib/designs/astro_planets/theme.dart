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

  /// Detail screens: deep warm space, lit by a sun off the top-right edge.
  static const space = Color(0xFF120B07);
  static const spaceTop = Color(0xFF1A110A);
  static const flare = Color(0xFFFFB45A);
  static const onSpace = Color(0xFFF2F2F2);
  static const onSpaceMuted = Color(0xFF8C8C8C);

  /// Article sheet.
  static const sheet = Color(0xFFFFFFFF);
  static const body = Color(0xFF6E6E6E);
  static const tabMuted = Color(0xFFBDBDBD);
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

  /// "EARTH" / "MOON" on the detail screens.
  static TextStyle get sceneLabel => GoogleFonts.montserrat(
    fontSize: 13,
    fontWeight: FontWeight.w600,
    letterSpacing: 6.5,
    height: 1,
    color: AstroPlanetsColors.onSpace,
  );

  /// The small "MOON" target above the satellite.
  static TextStyle get satelliteLabel => GoogleFonts.montserrat(
    fontSize: 10.5,
    fontWeight: FontWeight.w500,
    letterSpacing: 5,
    height: 1,
    color: AstroPlanetsColors.onSpaceMuted,
  );

  static TextStyle get sceneBody => GoogleFonts.montserrat(
    fontSize: 9.5,
    fontWeight: FontWeight.w400,
    height: 2.1,
    color: AstroPlanetsColors.onSpaceMuted,
  );

  static TextStyle get readMore =>
      GoogleFonts.montserrat(fontSize: 11, fontWeight: FontWeight.w500, height: 1, color: AstroPlanetsColors.onSpace);

  static TextStyle get back => GoogleFonts.montserrat(
    fontSize: 9,
    fontWeight: FontWeight.w700,
    letterSpacing: 1.2,
    height: 1,
    color: AstroPlanetsColors.onSpace,
  );

  static TextStyle get tab => GoogleFonts.montserrat(
    fontSize: 9.5,
    fontWeight: FontWeight.w600,
    letterSpacing: 2.6,
    height: 1,
    color: AstroPlanetsColors.ink,
  );

  static TextStyle get articleTitle =>
      GoogleFonts.montserrat(fontSize: 23, fontWeight: FontWeight.w600, height: 1, color: AstroPlanetsColors.ink);

  static TextStyle get articleHeading =>
      GoogleFonts.montserrat(fontSize: 14.5, fontWeight: FontWeight.w600, height: 1, color: AstroPlanetsColors.ink);

  static TextStyle get articleBody =>
      GoogleFonts.montserrat(fontSize: 9.5, fontWeight: FontWeight.w400, height: 2.2, color: AstroPlanetsColors.body);
}

/// Geometry measured from the reference, in a 393 × 852 frame.
/// Vertical positions are scaled by screen height / 852.
abstract final class AstroPlanetsSpace {
  static const designHeight = 852.0;

  static const topBarY = 64.0;
  static const sideInset = 24.0;

  static const titleTop = 134.0;
  static const titleGap = 21.0;

  /// Astronaut photo and its visor, as fractions of the photo.
  static const astronautWidth = 347.0;
  static const astronautAspect = 1402 / 1122;
  static const astronautTop = 274.0;
  static const visorCx = 0.4978, visorCy = 0.3998, visorRx = 0.2678, visorRy = 0.2051;

  /// Orbit arc: circle through the current planet (top) and its neighbours.
  static const arcRadius = 148.0;
  static const arcCenterFromBottom = 21.0;
  static const slotAngle = 0.976; // 56°
  static const currentDot = 27.0;
  static const sideDot = 15.0;
  static const arrowInset = 74.0;
  static const labelBelowTop = 63.0;

  /// Detail screen.
  static const flareY = 127.0;
  static const satelliteLabelY = 349.0;
  static const satelliteTop = 387.0;
  static const satelliteSize = 180.0;
  static const connectorY = 497.0;
  static const horizonTop = 562.0;
  static const horizonSize = 590.0;
  static const sceneLabelY = 646.0;
  static const sceneBodyY = 672.0;
  static const readMoreY = 725.0;

  /// Article sheet.
  static const headerHeight = 127.0;
  static const headerMoonTop = 74.0;
  static const headerMoonSize = 840.0;
  static const articleInset = 42.0;
}
