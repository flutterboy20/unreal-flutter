import 'dart:math' as math;

import 'package:flutter/rendering.dart';

import '../layout.dart';
import '../theme.dart';

/// Spokes from the centre to its satellites, faint lines out to the far
/// nodes, the ring around the centre and the gooey trail of visited albums.
class LinksPainter extends CustomPainter {
  LinksPainter({
    required this.discs,
    required this.center,
    required this.satellites,
    required this.far,
    required this.trail,
    required this.visibility,
    required this.glow,
  });

  final Map<int, DiscSpec> discs;
  final int center;
  final List<int> satellites;
  final Map<int, int> far;
  final List<int> trail;
  final double visibility;
  final Color glow;

  @override
  void paint(Canvas canvas, Size size) {
    if (visibility <= 0) return;
    final c = discs[center];
    if (c == null) return;

    // Gooey trail: centre → newest trail node → … → oldest.
    final chain = [center, ...trail.reversed];
    final goo = Paint()..color = Color.lerp(VinylConstellationColors.goo, glow, 0.18)!;
    for (var i = 0; i + 1 < chain.length; i++) {
      final a = discs[chain[i]];
      final b = discs[chain[i + 1]];
      if (a == null || b == null) continue;
      final alpha = math.min(a.opacity, b.opacity) * visibility * 0.9;
      if (alpha <= 0.01) continue;
      goo.color = goo.color.withValues(alpha: alpha);
      final r1 = a.width / 2 + 7;
      final r2 = b.width / 2 + 7;
      canvas
        ..drawPath(_metaball(a.center, r1, b.center, r2), goo)
        ..drawCircle(a.center, r1, goo)
        ..drawCircle(b.center, r2, goo);
    }

    final spoke = Paint()
      ..strokeWidth = 1.3
      ..strokeCap = StrokeCap.round;
    final spokeColor = Color.lerp(VinylConstellationColors.spoke, glow.withValues(alpha: 0.5), 0.35)!;
    for (final s in satellites) {
      final d = discs[s];
      if (d == null) continue;
      spoke.color = spokeColor.withValues(alpha: spokeColor.a * d.opacity * visibility);
      _edgeLine(canvas, c, d, spoke);
    }
    spoke.strokeWidth = 0.9;
    far.forEach((track, parent) {
      final d = discs[track];
      final p = discs[parent];
      if (d == null || p == null) return;
      spoke.color = VinylConstellationColors.farSpoke
          .withValues(alpha: VinylConstellationColors.farSpoke.a * p.opacity * visibility * 2.2 * d.opacity);
      _edgeLine(canvas, p, d, spoke);
    });

    if (c.ring > 0) {
      canvas.drawCircle(
        c.center,
        c.width / 2 + 8,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1.6
          ..color = VinylConstellationColors.ring
              .withValues(alpha: VinylConstellationColors.ring.a * c.ring * visibility),
      );
    }
  }

  void _edgeLine(Canvas canvas, DiscSpec a, DiscSpec b, Paint paint) {
    final delta = b.center - a.center;
    final len = delta.distance;
    final ra = a.width / 2 + (a.ring > 0 ? 8 : 0);
    final rb = b.width / 2;
    if (len <= ra + rb) return;
    final dir = delta / len;
    canvas.drawLine(a.center + dir * ra, b.center - dir * rb, paint);
  }

  /// Metaball bridge between two circles (after Hiroyuki Sato's construction).
  static Path _metaball(Offset c1, double r1, Offset c2, double r2) {
    const v = 0.55;
    const handle = 2.4;
    final d = (c2 - c1).distance;
    final path = Path();
    if (d <= (r1 - r2).abs() || d == 0) return path;
    var u1 = 0.0;
    var u2 = 0.0;
    if (d < r1 + r2) {
      u1 = math.acos(((r1 * r1 + d * d - r2 * r2) / (2 * r1 * d)).clamp(-1.0, 1.0));
      u2 = math.acos(((r2 * r2 + d * d - r1 * r1) / (2 * r2 * d)).clamp(-1.0, 1.0));
    }
    final angle = math.atan2(c2.dy - c1.dy, c2.dx - c1.dx);
    final spread = math.acos(((r1 - r2) / d).clamp(-1.0, 1.0));
    final a1 = angle + u1 + (spread - u1) * v;
    final a2 = angle - u1 - (spread - u1) * v;
    final a3 = angle + math.pi - u2 - (math.pi - u2 - spread) * v;
    final a4 = angle - math.pi + u2 + (math.pi - u2 - spread) * v;
    Offset polar(Offset c, double a, double r) => c + Offset(math.cos(a), math.sin(a)) * r;
    final p1 = polar(c1, a1, r1);
    final p2 = polar(c1, a2, r1);
    final p3 = polar(c2, a3, r2);
    final p4 = polar(c2, a4, r2);
    final d2 = math.min(v * handle, (p1 - p3).distance / (r1 + r2)) * math.min(1, d * 2 / (r1 + r2));
    final h1 = polar(p1, a1 - math.pi / 2, r1 * d2);
    final h2 = polar(p2, a2 + math.pi / 2, r1 * d2);
    final h3 = polar(p3, a3 + math.pi / 2, r2 * d2);
    final h4 = polar(p4, a4 - math.pi / 2, r2 * d2);
    return path
      ..moveTo(p1.dx, p1.dy)
      ..cubicTo(h1.dx, h1.dy, h3.dx, h3.dy, p3.dx, p3.dy)
      ..lineTo(p4.dx, p4.dy)
      ..cubicTo(h4.dx, h4.dy, h2.dx, h2.dy, p2.dx, p2.dy)
      ..close();
  }

  @override
  bool shouldRepaint(LinksPainter old) => true;
}
