import 'dart:math' as math;

import 'package:flutter/widgets.dart';
import 'package:google_fonts/google_fonts.dart';

/// Colors sampled from the reference (pick_colors.mjs). See spec.md.
abstract final class LamplightColors {
  static const paper = Color(0xFFEDE3D1);
  static const night = Color(0xFF3D3837);
  static const core = Color(0xFFEEDAB9);

  /// Filed pages sit one step lighter than the desk, so they read as sheets.
  static const card = Color(0xFFF5EDDE);
  static const cardNight = Color(0xFF4B4543);

  static const ink = Color(0xFF29231D);
  /// By night: pale where it is dark, near-black where the lamp shines.
  static const inkPale = Color(0xFFE6DCCD);
  static const inkLit = Color(0xFF15100C);

  static const capsule = Color(0xFFEAE3DC);
  static const capsuleTop = Color(0xFFF7F2EB);
  static const capsuleFoot = Color(0xFFBFB3A6);
  static const capsuleNight = Color(0xFF433E3D);
  static const capsuleNightTop = Color(0xFF4A4543);
  static const capsuleNightFoot = Color(0xFF302B2A);

  static const ledReady = Color(0xFF6CC05F);
  static const ledBusy = Color(0xFFE08A34);
  static const ledLamp = Color(0xFFF28A2E);
  static const ledBell = Color(0xFFE8503A);
  static const ledOff = Color(0xFF1C1411);
  static const ledBellOff = Color(0xFFA57875);
  static const ledBellOffNight = Color(0xFF292322);

  static const embossLight = Color(0xFFFBF4E6);
  static const embossShade = Color(0xFFB7AD9B);
  static const buttonNight = Color(0xFF554E49);
  static const buttonNightTop = Color(0xFF726A63);

  static const keyboard = Color(0xFFE2E2E3);
  static const keyboardNight = Color(0xFF2A2625);
  static const key = Color(0xFFFFFFFF);
  static const keyNight = Color(0xFF4D4745);
  static const keyDown = Color(0xFFD2D2D4);
  static const keyDownNight = Color(0xFF6A625E);
  static const keyInk = Color(0xFF161616);
  static const keyInkNight = Color(0xFFF2EBE1);
}

abstract final class LamplightText {
  /// Bundled Special Elite, declared in pubspec.yaml.
  static const typeFamily = 'LamplightType';

  static final label = GoogleFonts.inter(
    fontSize: 14.5,
    fontWeight: FontWeight.w400,
    letterSpacing: -0.1,
    height: 1.2,
  );

  static final key = GoogleFonts.inter(
    fontSize: 21,
    fontWeight: FontWeight.w400,
    height: 1.1,
  );

  static final keySmall = GoogleFonts.inter(
    fontSize: 15.5,
    fontWeight: FontWeight.w400,
    height: 1.1,
  );
}

/// Geometry in logical px, measured at 393x852 and anchored to the rail, so
/// taller and wider phones keep the same relations.
@immutable
class LamplightGeo {
  LamplightGeo(this.size, EdgeInsets padding)
    : top = math.max(86, padding.top + 27),
      roomy = ((size.height - 640) / 140).clamp(0.0, 1.0),
      _inset = math.max(0, padding.bottom - 34);

  final Size size;

  /// Center line of the header row.
  final double top;

  /// 1 on a tall phone, 0 on a short one, where the keyboard gets denser.
  final double roomy;
  final double _inset;

  late final double keyHeight = 37 + 5 * roomy;
  late final double keyPitch = 44.6 + 8 * roomy;
  late final double keysTop = 16 + 7 * roomy;
  late final double keyboardHeight = keysTop + keyPitch * 4 + 58.6 + _inset;

  static const cell = 10.95;
  static const line = 21.0;
  static const margin = 24.0;

  static const railHeight = 21.0;
  static const capsuleSize = Size(103, 44);
  static const buttonSize = Size(126, 52);
  static const cardInset = 32.0;

  double get width => size.width;
  double get height => size.height;

  /// Typing columns. 20 at 393 px, like the reference.
  late final int columns = ((width - 168) / cell).floor().clamp(12, 34);
  late final double left = (width - columns * cell) / 2;

  /// Rail center while writing, and while the box is open.
  late final double deskRail = height - keyboardHeight - 58 - 14 * roomy;
  late final double boxRail = height - 190;

  /// Baseline of the line being typed, relative to the rail.
  static const baselineAboveRail = 54.0;
  double get baseline => deskRail - baselineAboveRail;

  /// Heading of an introduction page.
  late final double titleY = math.max(deskRail - 247, top + 30);

  /// "Next" on the first page: moves up a line at a time, off the text.
  double nextTop(int rows) =>
      math.max(deskRail - 128 - math.min(rows, 3) * line, titleY + 36);

  /// Front card of the box, and how tightly the others stack behind it.
  late final double cardHeight = (boxRail - top - 190).clamp(150.0, 300.0);
  late final double stack = ((boxRail - cardHeight - top - 34) / 222).clamp(0.2, 1.0);

  double columnX(num column) => left + (column + 0.5) * cell;

  /// Carriage travel while it scrubs through the box.
  double get scrubMin => 18 + capsuleSize.width / 2 + 8;
  double get scrubMax => width - scrubMin;

  late final double buttonTop = height - 145;

  @override
  bool operator ==(Object other) =>
      other is LamplightGeo &&
      other.size == size &&
      other.top == top &&
      other._inset == _inset;

  @override
  int get hashCode => Object.hash(size, top, _inset);
}
