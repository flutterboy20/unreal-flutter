import 'package:flutter/widgets.dart';
import 'package:google_fonts/google_fonts.dart';

/// The colors of one letter of the alphabet. The reference is grey and black;
/// here every letter has its own hue.
class SectionColors {
  const SectionColors({
    required this.folders,
    required this.tab,
    required this.ink,
    required this.tint,
    required this.flood,
    required this.papers,
    this.onFlood = const Color(0xFFFFFFFF),
    this.action = const Color(0xFFFFD84D),
  });

  /// Folder shades, from the first contact of the letter to the last.
  final List<Color> folders;

  /// The index card with the letter on it.
  final Color tab;

  /// Text on the folders.
  final Color ink;

  /// The room while a folder is held up, and while its letters are out.
  final Color tint;
  final Color flood;

  /// Text and actions on [flood].
  final Color onFlood;
  final Color action;

  /// Envelopes, front to back.
  final List<Color> papers;

  Color folder(int i) => folders[i % folders.length];
}

abstract final class ContactFilesColors {
  static const home = Color(0xFFEBDDFF);
  static const homeInk = Color(0xFF3B1A4A);

  static const paper = Color(0xFFFFFFFF);
  static const polaroid = Color(0xFFFFFEFB);
  static const shadow = Color(0xFF0B0530);

  static const _butter = Color(0xFFFFE58F);
  static const _pink = Color(0xFFFFB7D3);
  static const _sky = Color(0xFFA6E3FA);
  static const _mint = Color(0xFFA9F0CF);
  static const _peach = Color(0xFFFFC9A8);
  static const _lilac = Color(0xFFD9C8FF);

  static const sections = <String, SectionColors>{
    'A': SectionColors(
      folders: [Color(0xFFFF6A4D), Color(0xFFFF7E5F), Color(0xFFFF9274), Color(0xFFFFA68B)],
      tab: Color(0xFFC21F0E),
      ink: Color(0xFF4A0A02),
      tint: Color(0xFFFFE0D8),
      flood: Color(0xFFE23A1C),
      papers: [paper, _butter, _sky, _pink],
    ),
    'B': SectionColors(
      folders: [Color(0xFF6C8BFF), Color(0xFF86A0FF)],
      tab: Color(0xFF1F2FD0),
      ink: Color(0xFF0A1160),
      tint: Color(0xFFDDE5FF),
      flood: Color(0xFF3046F0),
      papers: [paper, _butter, _pink, _mint],
    ),
    'C': SectionColors(
      folders: [Color(0xFFFFC02E), Color(0xFFFFCB52), Color(0xFFFFD672), Color(0xFFFFE092)],
      tab: Color(0xFFE07A00),
      ink: Color(0xFF4F2800),
      tint: Color(0xFFFFF0C2),
      flood: Color(0xFFFFA90A),
      onFlood: Color(0xFF4F2800),
      action: Color(0xFFB3200A),
      papers: [paper, _pink, _lilac, _sky],
    ),
    'D': SectionColors(
      folders: [Color(0xFF35C47C), Color(0xFF55D092), Color(0xFF76DBA8), Color(0xFF97E5BE)],
      tab: Color(0xFF00794A),
      ink: Color(0xFF003420),
      tint: Color(0xFFD3F5E3),
      flood: Color(0xFF00834F),
      papers: [paper, _butter, _peach, _lilac],
    ),
    'E': SectionColors(
      folders: [Color(0xFFFF7DB4), Color(0xFFFF93C1), Color(0xFFFFA9CE), Color(0xFFFFBFDB)],
      tab: Color(0xFFD4146F),
      ink: Color(0xFF55002A),
      tint: Color(0xFFFFDDEB),
      flood: Color(0xFFDD1E78),
      papers: [paper, _butter, _mint, _sky],
    ),
    'F': SectionColors(
      folders: [Color(0xFF3FBFF0), Color(0xFF62CCF4)],
      tab: Color(0xFF0077B8),
      ink: Color(0xFF00304D),
      tint: Color(0xFFD6F1FD),
      flood: Color(0xFF0079C4),
      papers: [paper, _butter, _pink, _peach],
    ),
    'G': SectionColors(
      folders: [Color(0xFFA98BFF), Color(0xFFB9A0FF)],
      tab: Color(0xFF5A27D6),
      ink: Color(0xFF23006B),
      tint: Color(0xFFD9C9FF),
      flood: Color(0xFF6A3DE8),
      papers: [paper, _mint, _peach, _butter],
    ),
  };
}

/// Closest Google Fonts to the ones in the reference. Sizes are for a screen
/// 393 wide; everything on the stage is scaled together.
abstract final class ContactFilesText {
  static final header = GoogleFonts.interTight(fontSize: 17, height: 1.2, fontWeight: FontWeight.w600, letterSpacing: -0.2);

  static final name = GoogleFonts.interTight(fontSize: 15, height: 1.2, fontWeight: FontWeight.w600, letterSpacing: -0.15);

  static final letter = GoogleFonts.interTight(fontSize: 14, height: 1.2, fontWeight: FontWeight.w500);

  static final subject = GoogleFonts.interTight(fontSize: 13.5, height: 1.2, fontWeight: FontWeight.w600, letterSpacing: -0.1);

  static final postage = GoogleFonts.interTight(
    fontSize: 6.5,
    height: 1.1,
    fontWeight: FontWeight.w700,
    color: const Color(0xFFFFFFFF),
    shadows: const [Shadow(color: Color(0x99000000), blurRadius: 1.5)],
  );

  static final credit = GoogleFonts.interTight(fontSize: 3.9, height: 1.1, fontWeight: FontWeight.w500);

  static final caption = GoogleFonts.reenieBeanie(fontSize: 21, height: 1);

  static final note = GoogleFonts.reenieBeanie(fontSize: 28, height: 31 / 28, letterSpacing: 0.1);

  /// Every font on the stage, so they are in before anything is shown.
  static final all = [header, name, letter, subject, postage, credit, caption, note];
}
