import 'dart:ui';

/// The bookmark mark from the design: square top-left, big round
/// top-right, rounded V notch at the bottom. Fills [r].
Path bookmarkPath(Rect r, {double corner = 0.02}) {
  final w = r.width;
  final h = r.height;
  final tl = corner * w;
  final tr = 0.31 * w;
  final bc = 0.07 * w;
  final tip = Offset(r.left + w / 2, r.top + 0.76 * h);
  final bl = Offset(r.left, r.bottom);
  final br = Offset(r.right, r.bottom);

  // Points a short way along each edge from a corner, for rounded joins.
  Offset toward(Offset from, Offset to, double d) {
    final v = to - from;
    return from + v / v.distance * d;
  }

  return Path()
    ..moveTo(r.left, r.top + tl)
    ..quadraticBezierTo(r.left, r.top, r.left + tl, r.top)
    ..lineTo(r.right - tr, r.top)
    ..arcToPoint(Offset(r.right, r.top + tr), radius: Radius.circular(tr))
    ..lineTo(br.dx, br.dy - bc)
    ..quadraticBezierTo(br.dx, br.dy, toward(br, tip, bc).dx, toward(br, tip, bc).dy)
    ..lineTo(toward(tip, br, bc).dx, toward(tip, br, bc).dy)
    ..quadraticBezierTo(tip.dx, tip.dy, toward(tip, bl, bc).dx, toward(tip, bl, bc).dy)
    ..lineTo(toward(bl, tip, bc).dx, toward(bl, tip, bc).dy)
    ..quadraticBezierTo(bl.dx, bl.dy, bl.dx, bl.dy - bc)
    ..close();
}
