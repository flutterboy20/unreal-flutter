import 'package:flutter/widgets.dart';
import 'package:google_fonts/google_fonts.dart';

/// The paint on screen while a card is in front.
class SilkColors {
  const SilkColors(this.base, this.fold, this.glint);

  final Color base;
  final Color fold;
  final Color glint;
}

abstract final class CardTossColors {
  static const chip = Color(0xFFF3D48A);
  static const chipLine = Color(0xFF9A7226);
  static const stripe = Color(0xFF1B1420);
  static const signature = Color(0xFFFFF6E0);
  static const shadow = Color(0xFF12061F);
}

abstract final class CardTossText {
  static final name = GoogleFonts.bricolageGrotesque(fontSize: 17, height: 1.25, fontWeight: FontWeight.w600);

  static final balance = GoogleFonts.bricolageGrotesque(
    fontSize: 64,
    height: 1.05,
    fontWeight: FontWeight.w700,
    letterSpacing: -2.2,
  );

  static final bank = GoogleFonts.bricolageGrotesque(
    fontSize: 25,
    height: 1.1,
    fontWeight: FontWeight.w700,
    letterSpacing: -0.6,
  );

  static final holder = GoogleFonts.bricolageGrotesque(fontSize: 15, height: 1.2, fontWeight: FontWeight.w600);

  static final number = GoogleFonts.splineSansMono(fontSize: 16.5, height: 1.2, fontWeight: FontWeight.w500);

  static final small = GoogleFonts.bricolageGrotesque(fontSize: 11.5, height: 1.2, fontWeight: FontWeight.w600);

  /// Every font on screen, so they are in before the cards are printed.
  static final all = [name, balance, bank, holder, number, small];
}

/// Sizes for a screen 393 wide. The cards are scaled to the screen's width.
abstract final class CardTossSpace {
  static const margin = 20.0;
  static const card = Size(353, 222);
  static const radius = 18.0;
  static const bottom = 48.0;
  static const headerLeft = 28.0;
  static const headerTop = 84.0;
}
