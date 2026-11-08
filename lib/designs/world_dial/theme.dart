import 'package:flutter/widgets.dart';
import 'package:google_fonts/google_fonts.dart';

/// Colors measured from the reference.
abstract final class WorldDialColors {
  static const text = Color(0xFFFFFFFF);
  static const textMuted = Color(0xB3FFFFFF);
  static const textFaint = Color(0x73FFFFFF);

  /// Dark glass used by every pill, bar and circle button.
  static const glass = Color(0x47000000);
  static const glassStrong = Color(0x66000000);
  static const glassHighlight = Color(0x24FFFFFF);
  static const hairline = Color(0x14FFFFFF);

  /// The "Local" pill and any focused city.
  static const pillLight = Color(0xEBFFFFFF);
  static const pillLightText = Color(0xE6141418);

  static const accent = Color(0xFF2E9BF5);
  static const ring = Color(0x40FFFFFF);
  static const arc = Color(0xE6FFFFFF);
  static const handLine = Color(0x59FFFFFF);
  static const dialFill = Color(0x08FFFFFF);
  static const star = Color(0xFFFFFFFF);
  static const scrim = Color(0x33000000);
  static const sheetTint = Color(0x8C0B0B12);
}

/// One sky: three gradient stops, top to bottom.
@immutable
class Sky {
  const Sky(this.top, this.mid, this.bottom);
  final Color top;
  final Color mid;
  final Color bottom;

  static Sky lerp(Sky a, Sky b, double t) => Sky(
    Color.lerp(a.top, b.top, t)!,
    Color.lerp(a.mid, b.mid, t)!,
    Color.lerp(a.bottom, b.bottom, t)!,
  );
}

/// Sky keyframes by hour of day, sampled from the reference frames.
abstract final class WorldDialSkies {
  static const night = Sky(
    Color(0xFF121219),
    Color(0xFF191921),
    Color(0xFF2A2A36),
  );
  static const preDawn = Sky(
    Color(0xFF15182E),
    Color(0xFF2A2F55),
    Color(0xFF3B3550),
  );
  static const dawn = Sky(
    Color(0xFF1A2D4E),
    Color(0xFF7D788A),
    Color(0xFF64554A),
  );
  static const morning = Sky(
    Color(0xFF2B5286),
    Color(0xFF6A7F9F),
    Color(0xFF9C9AA4),
  );
  static const day = Sky(
    Color(0xFF2F5B8F),
    Color(0xFF4F75A2),
    Color(0xFF909EA7),
  );
  static const golden = Sky(
    Color(0xFF3F4A72),
    Color(0xFF8A6A72),
    Color(0xFFB0705A),
  );
  static const sunset = Sky(
    Color(0xFF332A44),
    Color(0xFF6E484D),
    Color(0xFF864240),
  );
  static const dusk = Sky(
    Color(0xFF1E1A2A),
    Color(0xFF3A2C3C),
    Color(0xFF4E2E34),
  );

  /// (hour, sky) pairs; the first is repeated at 24 so the cycle wraps.
  static const stops = <(double, Sky)>[
    (0, night),
    (4.2, night),
    (5.2, preDawn),
    (6.3, dawn),
    (8.0, morning),
    (10.0, day),
    (16.0, day),
    (18.2, golden),
    (20.4, sunset),
    (21.8, dusk),
    (22.8, night),
    (24, night),
  ];

  static Sky at(double hour) {
    final h = hour % 24;
    for (var i = 0; i < stops.length - 1; i++) {
      final (h0, s0) = stops[i];
      final (h1, s1) = stops[i + 1];
      if (h >= h0 && h <= h1) {
        final t = (h - h0) / (h1 - h0);
        return Sky.lerp(s0, s1, Curves.easeInOut.transform(t));
      }
    }
    return night;
  }

  /// 1 deep at night, 0 in daylight. Drives the stars.
  static double nightness(double hour) {
    final h = hour % 24;
    if (h >= 22.5 || h <= 4.3) return 1;
    if (h > 4.3 && h < 6.5) return 1 - (h - 4.3) / 2.2;
    if (h > 20.6 && h < 22.5) return (h - 20.6) / 1.9;
    return 0;
  }
}

/// Type scale from the reference, in the closest Google Font (SF → Inter).
abstract final class WorldDialText {
  static TextStyle get bigTime => GoogleFonts.inter(
    fontSize: 52,
    fontWeight: FontWeight.w300,
    height: 1.1,
    letterSpacing: -1.2,
    color: WorldDialColors.text,
    fontFeatures: const [FontFeature.tabularFigures()],
  );

  static TextStyle get day => GoogleFonts.inter(
    fontSize: 15,
    fontWeight: FontWeight.w500,
    color: WorldDialColors.textMuted,
  );

  static TextStyle get numeral => GoogleFonts.inter(
    fontSize: 18.5,
    fontWeight: FontWeight.w500,
    color: WorldDialColors.text,
  );

  static TextStyle get pill => GoogleFonts.inter(
    fontSize: 13.5,
    fontWeight: FontWeight.w600,
    letterSpacing: -0.1,
    color: WorldDialColors.text,
  );

  static TextStyle get segment => GoogleFonts.inter(
    fontSize: 15,
    fontWeight: FontWeight.w500,
    color: WorldDialColors.text,
  );

  static TextStyle get chip => GoogleFonts.inter(
    fontSize: 14,
    fontWeight: FontWeight.w600,
    color: WorldDialColors.text,
    fontFeatures: const [FontFeature.tabularFigures()],
  );

  static TextStyle get tab => GoogleFonts.inter(
    fontSize: 11,
    fontWeight: FontWeight.w600,
    color: WorldDialColors.text,
  );

  static TextStyle get sheetTitle => GoogleFonts.inter(
    fontSize: 22,
    fontWeight: FontWeight.w700,
    letterSpacing: -0.4,
    color: WorldDialColors.text,
  );

  static TextStyle get rowTitle => GoogleFonts.inter(
    fontSize: 17,
    fontWeight: FontWeight.w600,
    letterSpacing: -0.2,
    color: WorldDialColors.text,
  );

  static TextStyle get rowSub => GoogleFonts.inter(
    fontSize: 13,
    fontWeight: FontWeight.w500,
    color: WorldDialColors.textFaint,
  );

  static TextStyle get rowTime => GoogleFonts.inter(
    fontSize: 30,
    fontWeight: FontWeight.w300,
    letterSpacing: -0.6,
    color: WorldDialColors.text,
    fontFeatures: const [FontFeature.tabularFigures()],
  );
}

/// Spacing and radii from the reference (393 × 852 logical).
abstract final class WorldDialSpace {
  static const gutter = 22.0;
  static const topBar = 40.0;
  static const pillHeight = 29.0;
  static const ruler = 48.0;
  static const tabBar = 56.0;
  static const chip = 36.0;
  static const maxDial = 368.0;
}
