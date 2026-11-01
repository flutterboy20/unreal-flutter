import 'package:flutter/widgets.dart';
import 'package:google_fonts/google_fonts.dart';

/// Colors.
abstract final class DreamJournalColors {
  static const background = Color(0xFF232125);
  static const backgroundDeep = Color(0xFF171418);
  static const cover = Color(0xFF3C3A3D);
  static const coverEdge = Color(0xFF302E31);
  static const coverInk = Color(0xFFA8A5AA);
  static const coverInkMuted = Color(0xFF77747A);
  static const pillTop = Color(0xFF5B595D);
  static const pillBottom = Color(0xFF434144);
  static const page = Color(0xFFB7B5B9);
  static const pageWarm = Color(0xFFB4AFB0);
  static const crease = Color(0xFF908D91);
  static const ink = Color(0xFF4A474B);
  static const inkStrong = Color(0xFF2E2C30);
  static const inkFaint = Color(0xFF8A878B);
  static const textHi = Color(0xFFEDEBEE);
  static const textMid = Color(0xFF9E9BA0);
  static const textLo = Color(0xFF6D6A6F);
}

/// Type scale: Playfair Display for the title,
/// Noto Serif for interface labels and Lora for what's written on the pages.
abstract final class DreamJournalText {
  static TextStyle get title => GoogleFonts.playfairDisplay(
    fontSize: 31,
    fontWeight: FontWeight.w500,
    height: 1.12,
    letterSpacing: 0.2,
    color: DreamJournalColors.textHi,
  );

  static TextStyle get date => GoogleFonts.notoSerif(
    fontSize: 15,
    color: DreamJournalColors.textMid,
  );

  static TextStyle get caption => GoogleFonts.notoSerif(
    fontSize: 14,
    height: 1.35,
    color: DreamJournalColors.textMid,
  );

  static TextStyle get button => GoogleFonts.notoSerif(
    fontSize: 16,
    color: DreamJournalColors.textHi,
  );

  static TextStyle get coverTitle => GoogleFonts.notoSerif(
    fontSize: 29,
    color: DreamJournalColors.coverInk,
  );

  static TextStyle get coverByline => GoogleFonts.notoSerif(
    fontSize: 11,
    color: DreamJournalColors.coverInkMuted,
  );

  static TextStyle get pageDate => GoogleFonts.lora(
    fontSize: 13,
    fontWeight: FontWeight.w600,
    color: DreamJournalColors.ink,
  );

  static TextStyle get pageBody => GoogleFonts.lora(
    fontSize: 13.5,
    height: 1.6,
    color: DreamJournalColors.ink,
  );

  static TextStyle get pageFoot => GoogleFonts.lora(
    fontSize: 11,
    color: DreamJournalColors.inkFaint,
  );

  static TextStyle get sheetMonth => GoogleFonts.notoSerif(
    fontSize: 18,
    color: DreamJournalColors.textHi,
  );

  static TextStyle get weekday => GoogleFonts.notoSerif(
    fontSize: 12,
    color: DreamJournalColors.textMid,
  );

  static TextStyle get day => GoogleFonts.notoSerif(
    fontSize: 16,
    color: DreamJournalColors.textLo,
  );

  static TextStyle get expandedDate => GoogleFonts.lora(
    fontSize: 14,
    color: DreamJournalColors.ink,
  );

  static TextStyle get expandedBody => GoogleFonts.lora(
    fontSize: 18,
    height: 1.6,
    color: DreamJournalColors.inkStrong,
  );
}

/// Spacing, radii and the book's measured geometry, in logical pixels.
abstract final class DreamJournalSpace {
  static const xs = 4.0;
  static const s = 8.0;
  static const m = 16.0;
  static const l = 24.0;
  static const xl = 32.0;

  static const radius = 22.0;
  static const spineRadius = 6.0;

  /// Closed book, portrait, spine on the left.
  static const closedSize = Size(252, 354);

  /// One page of the open book in book space. The spread is turned a quarter
  /// so it shows as [openPage.height] wide and twice [openPage.width] tall.
  static const openPage = Size(237, 368);

  static const pillSize = Size(326, 86);
  static const sheetHeight = 168.0;
}
