import 'package:flutter/widgets.dart';
import 'package:google_fonts/google_fonts.dart';

/// Colors sampled from the reference recording.
abstract final class HabitFanColors {
  static const background = Color(0xFF0A0A0A);
  static const day = Color(0xFF212121);
  static const outline = Color(0xFF5A5A5A);
  static const spine = Color(0xFF3A3A3A);
  static const arc = Color(0xFF1C1C1C);
  static const weekPink = Color(0xFF8A4656);

  static const lime = Color(0xFFAEF248);
  static const limeInk = Color(0xFF1A2400);
  static const pink = Color(0xFFFA4578);
  static const ringPink = Color(0xFFFB89AF);
  static const ringPeach = Color(0xFFD8998C);
  static const olive = Color(0xFF394527);
  static const pillIdle = Color(0xFF1F1F1F);
  static const pillIdleText = Color(0xFF5A5A5A);

  static const chip = Color(0xFF1B1B1B);
  static const chipDim = Color(0xFF7A7A7A);
  static const text = Color(0xFFFFFFFF);
  static const textSoft = Color(0xFFEEEEEE);

  /// Days after today, and their lines.
  static const futureAlpha = 0.28;

  /// Everything except the focused day while zoomed in.
  static const dimAlpha = 0.32;
}

/// Type scale from the reference, in the closest Google Font (Poppins).
abstract final class HabitFanText {
  static TextStyle get day => GoogleFonts.poppins(
    fontSize: 13,
    fontWeight: FontWeight.w600,
    height: 1,
    color: HabitFanColors.text,
  );

  static TextStyle get year => GoogleFonts.poppins(
    fontSize: 22,
    fontWeight: FontWeight.w700,
    height: 1,
    letterSpacing: -0.2,
    color: HabitFanColors.text,
  );

  static TextStyle get pill => GoogleFonts.poppins(
    fontSize: 10,
    fontWeight: FontWeight.w700,
    height: 1,
    letterSpacing: 1.2,
    color: HabitFanColors.limeInk,
  );

  static TextStyle get chip => GoogleFonts.poppins(
    fontSize: 12.5,
    fontWeight: FontWeight.w600,
    height: 1.1,
    color: HabitFanColors.text,
  );
}

/// Fan geometry in logical pixels at 393 wide (reference px × 0.565).
abstract final class HabitFanSpace {
  /// Radius of the Monday row from the pivot.
  static const r0 = 281.0;

  /// Distance between weekday rows.
  static const dr = 36.4;

  /// Angle between week columns, in degrees.
  static const stepDeg = 6.5;

  static const dayRadius = 14.0;
  static const columnWidth = 32.0;
  static const columnRadius = 7.0;
  static const pillRadius = 238.0;
  static const pillSize = Size(43, 21);
  static const yearRadius = 174.0;

  /// Camera zoom when a day is focused.
  static const zoom = 6.4;
}
