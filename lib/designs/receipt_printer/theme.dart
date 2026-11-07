import 'package:flutter/widgets.dart';
import 'package:google_fonts/google_fonts.dart';

/// Colors sampled from the reference (pick_colors.mjs). See spec.md.
abstract final class ReceiptPrinterColors {
  static const bgTop = Color(0xFFF7F5F1);
  static const bgMid = Color(0xFFEBE4DD);
  static const bgBottom = Color(0xFFE9E2DD);
  static const glow = Color(0xFFF6C77A);

  static const capEdge = Color(0xFFEEDDB5);
  static const capFace = Color(0xFFFBF6EF);
  static const capHighlight = Color(0xFFFFFDF8);
  static const capShade = Color(0xFFEAC98C);
  static const rim = Color(0xFFE39A3C);
  static const throat = Color(0xFFD58228);
  static const throatDeep = Color(0xFFB8641A);

  static const paper = Color(0xFFFCFCFC);
  static const paperWarm = Color(0xFFFCF5D5);
  static const paperShadow = Color(0x55B07A3A);

  static const title = Color(0xFF533722);
  static const subtitle = Color(0xFF908A83);
  static const button = Color(0xFFFFFFFF);
  static const buttonInk = Color(0xFF050505);

  static const rcHead = Color(0xFF5C461D);
  static const rcAmount = Color(0xFF45381F);
  static const rcMeta = Color(0xFF9F907A);
  static const rcItem = Color(0xFF3F3B34);
  static const rcTotal = Color(0xFFA57E4E);
  static const rcDivider = Color(0xFFEDEBE5);
  static const rcFooter = Color(0xFF646364);

  static const stamp = Color(0xFF006E28);
  static const stampInk = Color(0xFFFFFFFF);
}

/// Manrope for the success copy, Fira Mono for the thermal receipt.
abstract final class ReceiptPrinterText {
  static TextStyle get title => GoogleFonts.manrope(
    fontSize: 26,
    fontWeight: FontWeight.w600,
    height: 1.15,
    letterSpacing: -0.6,
    color: ReceiptPrinterColors.title,
  );

  static TextStyle get subtitle => GoogleFonts.manrope(
    fontSize: 13.5,
    fontWeight: FontWeight.w400,
    height: 1.3,
    letterSpacing: -0.35,
    color: ReceiptPrinterColors.subtitle,
  );

  static TextStyle get button => GoogleFonts.manrope(
    fontSize: 15,
    fontWeight: FontWeight.w600,
    letterSpacing: -0.3,
    color: ReceiptPrinterColors.buttonInk,
  );

  static TextStyle _mono(double size, Color color, {double spacing = 0, FontWeight weight = FontWeight.w400}) =>
      GoogleFonts.firaMono(
        fontSize: size,
        fontWeight: weight,
        letterSpacing: spacing,
        height: 1.2,
        color: color,
        fontFeatures: const [FontFeature.tabularFigures()],
      );

  static TextStyle get rcHead => _mono(12.5, ReceiptPrinterColors.rcHead, spacing: 0.4);
  static TextStyle get rcAmount => _mono(19, ReceiptPrinterColors.rcAmount, weight: FontWeight.w500);
  static TextStyle get rcMeta => _mono(8.2, ReceiptPrinterColors.rcMeta, spacing: 0.5);
  static TextStyle get rcItem => _mono(11.8, ReceiptPrinterColors.rcItem);
  static TextStyle get rcTotal => _mono(11.8, ReceiptPrinterColors.rcTotal);
  static TextStyle get rcFooter => _mono(8.6, ReceiptPrinterColors.rcFooter, spacing: 0.8);

  static TextStyle get stamp => GoogleFonts.pacifico(
    fontSize: 10.5,
    height: 1,
    color: ReceiptPrinterColors.stampInk,
  );
}

/// Geometry in logical px (reference px × 0.868).
abstract final class ReceiptPrinterSpace {
  static const xs = 4.0;
  static const s = 8.0;
  static const m = 16.0;
  static const l = 24.0;

  // Printer
  static const printerWidth = 326.0;
  static const capHeight = 44.0;
  static const legWidth = 16.0;
  static const legHeight = 94.0;
  static const mouthY = 43.0;

  // Paper
  static const paperWidth = 296.0;
  static const paperHeight = 394.0;
  static const paperPadX = 18.0;
  static const stubFed = 56.0;
  static const toothPitch = 11.0;
  static const toothDepth = 5.0;

  // Copy
  static const buttonWidth = 188.0;
  static const buttonHeight = 48.0;
  static const buttonRadius = 8.0;
  static const copyGap = 190.0;
}
