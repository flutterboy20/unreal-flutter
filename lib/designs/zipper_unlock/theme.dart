import 'package:flutter/widgets.dart';
import 'package:google_fonts/google_fonts.dart';

/// Colors.
abstract final class ZipperUnlockColors {
  static const background = Color(0xFF000000);

  /// Revealed screen, top to bottom.
  static const reveal = [Color(0xFF0049E1), Color(0xFF0156EA), Color(0xFF1770F7), Color(0xFF3A88FA)];
  static const revealStops = [0.0, 0.3, 0.6, 1.0];

  static const hello = Color(0xDEFFFFFF);

  // Zipper.
  static const tape = Color(0xFF0B0E22);
  static const stitch = Color(0xCCE6E9F5);
  static const tooth = Color(0xFFB8C3EE);
  static const toothLight = Color(0xFFE4E9FB);
  static const toothShade = Color(0xFF7480B0);
  static const toothHot = Color(0xFFFFFFFF);
  static const metal = Color(0xFFC4C9D6);
  static const metalLight = Color(0xFFEDEFF5);
  static const metalDark = Color(0xFF878EA3);

  static const fabricShadow = Color(0xFF000000);
  static const cardShadow = Color(0x55000822);
}

/// Type scale, in the closest Google Font.
abstract final class ZipperUnlockText {
  static TextStyle get hello => GoogleFonts.inter(
    fontSize: 74,
    fontWeight: FontWeight.w600,
    height: 1,
    letterSpacing: -1.2,
    color: ZipperUnlockColors.hello,
  );
}

/// Geometry, in logical pixels.
abstract final class ZipperUnlockSpace {
  /// Top of the slider when the zipper is closed, just under the island.
  static const pullTop = 98.0;

  /// How far above the bottom edge the slider stops when fully open.
  static const pullBottom = 70.0;

  /// Half the gap between the two tapes, filled by interlocked teeth.
  static const gap = 8.0;
  static const tapeWidth = 24.0;
  static const stitchInset = 19.0;
  static const toothIn = 9.0;
  static const toothOut = 11.0;
  static const toothThickness = 5.0;
  static const toothPitch = 9.5;

  static const sliderWidth = 34.0;
  static const sliderHeight = 38.0;
  static const tabWidth = 24.0;
  static const tabLength = 74.0;

  static const cardWidth = 126.0;
  static const cardHeight = 186.0;
  static const cardRadius = 10.0;

  /// The swatch cards sink this far below the bottom edge.
  static const cardSink = 18.0;
}
