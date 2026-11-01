import 'dart:math' as math;

import 'package:flutter/widgets.dart';

import 'theme.dart';

/// Screen geometry measured on the 393×852 design, scaled to the device.
/// Shared by the crate, the flying sleeve and the turntable so the hand-offs
/// between them line up exactly.
class NeedleLayout {
  NeedleLayout(this.size);

  final Size size;

  double get w => size.width;
  double get h => size.height;

  /// Width-based unit: 1 at the design's 393 pt.
  double get u => w / 393;

  // Crate

  double get crateCenterY => h * 0.514;
  double get pitch => h * 0.101;
  double get cardWidth => w - NeedleDropSpace.cardInset * 2;

  /// Perspective strength for the tilted sleeves. Small, so a sleeve's far
  /// edge is ~90% of its near edge like in the design.
  static const perspective = 0.0003;

  /// Strip centre of the card [d] slots from the centre (negative is above).
  double spineY(double d, {double pitchScale = 1}) => crateCenterY + d * pitch * pitchScale;

  /// How far the sleeve face is turned away from the viewer. Edge-on (π/2)
  /// at the centre, opening up toward the top and bottom of the crate.
  /// [spread] (0–1) opens it further while the crate is moving fast.
  double faceAngle(double d, {double spread = 0}) {
    // Fitted to the design: ~36, 60, 72 pt of face showing 1, 2, 3 slots out.
    final visible = pitch * 0.95 * (1 - math.exp(-math.pow(d.abs() / 1.6, 1.2))) * (1 + 0.35 * spread);
    return math.acos((visible / cardWidth).clamp(0.0, 1.0));
  }

  // Flat sleeve (step 2)

  double get coverSize => w * 0.776;
  Offset get coverCenter => Offset(w / 2, h * 0.40);

  // Vinyl

  double get vinylSmall => w * 0.71;
  Offset get vinylSmallCenter => Offset(w / 2, h * 0.415);
  double get vinylBig => w * 1.21;
  Offset get vinylBigCenter => Offset(w * 0.267, h * 0.407);

  // Tonearm

  Offset get pivot => Offset(w * 0.896, h * 0.225);

  /// Distance from the pivot to the stylus tip, in design points.
  static const armReach = 336.0;

  /// Stylus tip for the arm turned [angle] radians (clockwise from straight down).
  Offset armTip(double angle) =>
      pivot + Offset(-math.sin(angle), math.cos(angle)) * armReach * u;
}
