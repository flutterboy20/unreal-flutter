import 'dart:ui';

import '../theme.dart';

/// Body and crown keyframes, in the 402-wide design frame with the origin 247 pt
/// below the frame top. Measured from the front and left frames of the
/// design; the right pose is the left one mirrored. The face, visor,
/// seam and strap are not keyframed: the painter projects them in 3D.
///
/// Lists that run across the body are ordered left to right, so mirroring
/// reverses them. Left/right pairs swap when mirrored.
class Pose {
  const Pose({
    required this.domeCenter,
    required this.domeRadius,
    required this.domeFrom,
    required this.domeTo,
    required this.capBottom,
    required this.hairLeft,
    required this.hairRight,
    required this.neck,
    required this.collarOuter,
    required this.collarInner,
    required this.shoulderLeft,
    required this.shoulderRight,
    required this.cuffLeft,
    required this.cuffRight,
  });

  final Offset domeCenter;
  final double domeRadius;

  /// Dome arc, in degrees (counter-clockwise, y up), from its left end over
  /// the crown to its right end.
  final double domeFrom;
  final double domeTo;

  /// Bottom edge of the cap crown, left to right.
  final List<Offset> capBottom;

  /// Sideburn/back-hair wedges, four corners each.
  final List<Offset> hairLeft;
  final List<Offset> hairRight;

  /// Neck line x positions, in dx.
  final List<Offset> neck;

  /// Crew-neck curves: start, lowest point, end.
  final List<Offset> collarOuter;
  final List<Offset> collarInner;

  /// Shoulder curves: bottom, control, control, top at the collar.
  final List<Offset> shoulderLeft;
  final List<Offset> shoulderRight;

  /// Sleeve cuff line x.
  final double cuffLeft;
  final double cuffRight;

  static const front = Pose(
    domeCenter: Offset(201, 135),
    domeRadius: 111,
    domeFrom: 192,
    domeTo: -12,
    capBottom: [Offset(91, 184), Offset(142, 164), Offset(201, 153), Offset(260, 164), Offset(311, 184)],
    hairLeft: [Offset(101, 172), Offset(90, 172), Offset(92, 216), Offset(98, 218)],
    hairRight: [Offset(301, 172), Offset(312, 172), Offset(310, 216), Offset(304, 218)],
    neck: [Offset(162, 0), Offset(240, 0)],
    collarOuter: [Offset(136, 373), Offset(201, 412), Offset(266, 373)],
    collarInner: [Offset(142, 379), Offset(201, 393), Offset(260, 379)],
    shoulderLeft: [Offset(27, 560), Offset(27, 455), Offset(66, 378), Offset(136, 373)],
    shoulderRight: [Offset(375, 560), Offset(375, 455), Offset(336, 378), Offset(266, 373)],
    cuffLeft: 93,
    cuffRight: 309,
  );

  static const left = Pose(
    domeCenter: Offset(208, 137),
    domeRadius: 109,
    domeFrom: 185,
    domeTo: -15,
    capBottom: [Offset(100, 165), Offset(178, 163), Offset(240, 151), Offset(290, 157), Offset(318, 170)],
    hairLeft: [Offset(102, 172), Offset(94, 172), Offset(95, 210), Offset(100, 212)],
    hairRight: [Offset(265, 151), Offset(320, 150), Offset(320, 193), Offset(285, 209)],
    neck: [Offset(170, 0), Offset(253, 0)],
    collarOuter: [Offset(150, 377), Offset(185, 409), Offset(272, 372)],
    collarInner: [Offset(154, 382), Offset(191, 392), Offset(265, 376)],
    shoulderLeft: [Offset(61, 560), Offset(61, 462), Offset(94, 382), Offset(150, 377)],
    shoulderRight: [Offset(378, 560), Offset(378, 458), Offset(345, 376), Offset(272, 372)],
    cuffLeft: 104,
    cuffRight: 298,
  );

  static final right = left.mirrored();

  /// The pose for a turn in -1 (left) .. 1 (right).
  static Pose at(double turn) =>
      turn < 0 ? lerp(front, left, -turn) : lerp(front, right, turn);

  Pose mirrored() {
    const w = LookAtMeSpace.frameWidth;
    Offset m(Offset p) => Offset(w - p.dx, p.dy);
    List<Offset> each(List<Offset> l) => [for (final p in l) m(p)];
    List<Offset> across(List<Offset> l) => each(l).reversed.toList();
    return Pose(
      domeCenter: m(domeCenter),
      domeRadius: domeRadius,
      domeFrom: 180 - domeTo,
      domeTo: 180 - domeFrom,
      capBottom: across(capBottom),
      hairLeft: each(hairRight),
      hairRight: each(hairLeft),
      neck: across(neck),
      collarOuter: across(collarOuter),
      collarInner: across(collarInner),
      shoulderLeft: each(shoulderRight),
      shoulderRight: each(shoulderLeft),
      cuffLeft: w - cuffRight,
      cuffRight: w - cuffLeft,
    );
  }

  static Pose lerp(Pose a, Pose b, double t) {
    List<Offset> l(List<Offset> x, List<Offset> y) =>
        [for (var i = 0; i < x.length; i++) Offset.lerp(x[i], y[i], t)!];
    double d(double x, double y) => x + (y - x) * t;
    return Pose(
      domeCenter: Offset.lerp(a.domeCenter, b.domeCenter, t)!,
      domeRadius: d(a.domeRadius, b.domeRadius),
      domeFrom: d(a.domeFrom, b.domeFrom),
      domeTo: d(a.domeTo, b.domeTo),
      capBottom: l(a.capBottom, b.capBottom),
      hairLeft: l(a.hairLeft, b.hairLeft),
      hairRight: l(a.hairRight, b.hairRight),
      neck: l(a.neck, b.neck),
      collarOuter: l(a.collarOuter, b.collarOuter),
      collarInner: l(a.collarInner, b.collarInner),
      shoulderLeft: l(a.shoulderLeft, b.shoulderLeft),
      shoulderRight: l(a.shoulderRight, b.shoulderRight),
      cuffLeft: d(a.cuffLeft, b.cuffLeft),
      cuffRight: d(a.cuffRight, b.cuffRight),
    );
  }
}
