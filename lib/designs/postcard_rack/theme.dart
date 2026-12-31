import 'package:flutter/widgets.dart';
import 'package:google_fonts/google_fonts.dart';

/// Colors sampled from the reference.
abstract final class PostcardRackColors {
  // Sunlit plaster.
  static const wall = Color(0xFFE9AF71);
  static const wallDeep = Color(0xFFE2A562);
  static const wallShade = Color(0xFFB18958);
  static const wallLight = Color(0xFFF2CB98);

  // Haze behind the header.
  static const haze = Color(0xFFF2D5B0);
  static const hazePink = Color(0xFFD9A48C);
  static const hazeMauve = Color(0xFFC99E89);

  // Metal.
  static const pole = Color(0xFF6D5D55);
  static const poleLight = Color(0xFF9C8D7F);
  static const wire = Color(0xFF85786A);
  static const wireLight = Color(0xFFF1E0C4);

  // Paper and ink.
  static const paper = Color(0xFFE6CFB2);
  static const paperEdge = Color(0xFFEDDCC2);
  static const print = Color(0xFFF7E9D2);
  static const ink = Color(0xFF1E1C1A);
  static const inkSoft = Color(0xFF6B5445);
  static const pen = Color(0xFF231F4A);
  static const postmark = Color(0xFF3A332E);
}

/// Closest Google Fonts to the ones in the reference.
abstract final class PostcardRackText {
  static TextStyle get eyebrow => GoogleFonts.dmMono(
    fontSize: 9.3,
    fontWeight: FontWeight.w500,
    letterSpacing: 0.55,
    height: 1.2,
    color: PostcardRackColors.inkSoft,
  );

  static TextStyle get title => GoogleFonts.instrumentSerif(
    fontSize: 28.5,
    height: 1.05,
    letterSpacing: -0.5,
    color: PostcardRackColors.ink,
  );

  static TextStyle get status => GoogleFonts.dmMono(
    fontSize: 10.4,
    fontWeight: FontWeight.w500,
    height: 1.2,
    color: const Color(0xFF3B2C22),
  );

  static TextStyle get button => GoogleFonts.instrumentSans(
    fontSize: 11.4,
    fontWeight: FontWeight.w600,
    height: 1.2,
    color: const Color(0xFFF8F1E6),
  );

  // On the cards, sized for a card 250 wide.
  static TextStyle get greetings => GoogleFonts.instrumentSans(
    fontSize: 12.6,
    fontWeight: FontWeight.w500,
    height: 1,
    color: PostcardRackColors.print,
    shadows: const [Shadow(color: Color(0x66000000), blurRadius: 5)],
  );

  static TextStyle get place => GoogleFonts.instrumentSerif(
    fontSize: 41,
    fontStyle: FontStyle.italic,
    height: 1,
    letterSpacing: -0.6,
    color: PostcardRackColors.print,
    shadows: const [
      Shadow(color: Color(0x73000000), blurRadius: 7, offset: Offset(0, 1.5)),
    ],
  );

  static TextStyle get postCard => GoogleFonts.dmMono(
    fontSize: 8.4,
    fontWeight: FontWeight.w500,
    letterSpacing: 0.2,
    color: const Color(0xFF4B3D31),
  );

  static TextStyle get address => GoogleFonts.caveat(
    fontSize: 16.5,
    fontWeight: FontWeight.w600,
    height: 1,
    color: PostcardRackColors.pen,
  );

  static TextStyle get note => GoogleFonts.caveat(
    fontSize: 20,
    fontWeight: FontWeight.w600,
    height: 1.06,
    color: PostcardRackColors.pen,
  );

  static TextStyle get postmark => GoogleFonts.dmMono(
    fontSize: 6.6,
    fontWeight: FontWeight.w500,
    letterSpacing: 0.3,
    height: 1.25,
    color: PostcardRackColors.postmark,
  );

  static TextStyle get postage => GoogleFonts.instrumentSans(
    fontSize: 8.6,
    fontWeight: FontWeight.w700,
    height: 1,
    color: const Color(0xFFFFFFFF),
    shadows: const [Shadow(color: Color(0x80000000), blurRadius: 2)],
  );

  static TextStyle get credit => GoogleFonts.dmMono(
    fontSize: 6,
    letterSpacing: 0.1,
    color: PostcardRackColors.inkSoft,
  );

  /// Every style on the screen and printed on the cards, so that all fonts can
  /// be in before anything is shown or printed.
  static List<TextStyle> get all => [
    eyebrow, title, status, button, //
    greetings, place, postCard, address, note, postmark, postage, credit,
  ];
}

abstract final class PostcardRackSpace {
  static const side = 20.0;
  static const pillRadius = 9.0;
}
