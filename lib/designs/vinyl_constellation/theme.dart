import 'package:flutter/widgets.dart';
import 'package:google_fonts/google_fonts.dart';

/// Colors (lifted slightly
/// toward the clean values a screen would show).
abstract final class VinylConstellationColors {
  static const background = Color(0xFF07070F);
  static const vignette = Color(0xFF020104);
  static const pill = Color(0xC22A242D);
  static const pillPlayed = Color(0x1FFFFFFF);
  static const bar = Color(0xFFE8D6E0);
  static const barIdle = Color(0x59E8D6E0);
  static const text = Color(0xFFFFFFFF);
  static const icon = Color(0xE6FFFFFF);
  static const spoke = Color(0x24FFFFFF);
  static const farSpoke = Color(0x12FFFFFF);
  static const rim = Color(0x4DFFFFFF);
  static const ring = Color(0x52FFFFFF);
  static const goo = Color(0xFF2B2730);
  static const heart = Color(0xFFFF4D6D);
}

/// Type scale. The design uses a heavy geometric
/// grotesk; Sora 700 is the closest free match.
abstract final class VinylConstellationText {
  static TextStyle get title => GoogleFonts.sora(
    fontSize: 15,
    fontWeight: FontWeight.w700,
    letterSpacing: -0.2,
    color: VinylConstellationColors.text,
  );

  static TextStyle get artist => GoogleFonts.sora(
    fontSize: 14,
    fontWeight: FontWeight.w600,
    letterSpacing: -0.1,
    color: VinylConstellationColors.text,
  );
}

/// Spacing, radii and disc sizes (393 pt wide screen).
abstract final class VinylConstellationSpace {
  static const s = 8.0;
  static const m = 12.0;
  static const l = 16.0;
  static const xl = 24.0;
  static const pillRadius = 16.0;
  static const pillHeight = 58.0;

  /// Focused coin in the stack.
  static const coin = 150.0;

  /// Pixels of drag that move the stack by one coin.
  static const dragPerItem = 58.0;

  static const center = 108.0;
  static const satellite = 58.0;
  static const far = 40.0;
  static const trail = 54.0;
}
