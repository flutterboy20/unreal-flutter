import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../theme.dart';

/// Outside of the book: title, byline and a twinkling moon, with a slow band
/// of light sliding across the cloth.
class CoverFront extends StatelessWidget {
  const CoverFront({super.key, required this.sheen, required this.twinkle});

  /// 0 to 1 across one sheen pass.
  final double sheen;

  /// 0 to 1 across one twinkle cycle.
  final double twinkle;

  static const radius = BorderRadius.horizontal(
    left: Radius.circular(DreamJournalSpace.spineRadius),
    right: Radius.circular(DreamJournalSpace.radius),
  );

  @override
  Widget build(BuildContext context) {
    // The band rests off the cover for most of the cycle and sweeps quickly.
    final sweep = Curves.easeInOutSine.transform((sheen * 1.8).clamp(0, 1));
    final band = -1.6 + 3.2 * sweep;
    final star = 0.5 + 0.5 * math.sin(twinkle * 2 * math.pi);

    return ClipRRect(
      borderRadius: radius,
      child: DecoratedBox(
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [Color(0xFF3F3D40), DreamJournalColors.cover, Color(0xFF39373A)],
          ),
        ),
        child: Stack(
          fit: StackFit.expand,
          children: [
            // Spine band and the hinge groove beside it.
            const Positioned(
              left: 0,
              top: 0,
              bottom: 0,
              width: 12,
              child: DecoratedBox(
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    colors: [Color(0x40000000), Color(0x26000000), Color(0x38000000), Color(0x0AFFFFFF)],
                    stops: [0, 0.7, 0.86, 1],
                  ),
                ),
              ),
            ),
            Positioned.fill(
              child: DecoratedBox(
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment(band - 0.6, -1),
                    end: Alignment(band + 0.6, 1),
                    colors: const [Color(0x00FFFFFF), Color(0x14FFFFFF), Color(0x00FFFFFF)],
                  ),
                ),
              ),
            ),
            Column(
              children: [
                const SizedBox(height: 62),
                Text('Dreams', style: DreamJournalText.coverTitle),
                Text('written by Dennis', style: DreamJournalText.coverByline),
                const Spacer(),
                SizedBox(
                  width: 34,
                  height: 34,
                  child: Stack(
                    alignment: Alignment.center,
                    children: [
                      const Icon(Icons.nightlight_round, size: 22, color: DreamJournalColors.coverInkMuted),
                      Positioned(
                        right: 4,
                        top: 2,
                        child: Transform.scale(
                          scale: 0.6 + 0.4 * star,
                          child: CustomPaint(
                            size: const Size.square(11),
                            painter: _Sparkle(
                              Color.lerp(DreamJournalColors.coverInkMuted, DreamJournalColors.coverInk, star)!,
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 26),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

/// Four-point star with pinched sides.
class _Sparkle extends CustomPainter {
  _Sparkle(this.color);

  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final c = size.center(Offset.zero);
    final r = size.width / 2;
    final pinch = r * 0.18;
    final path = Path()
      ..moveTo(c.dx, c.dy - r)
      ..quadraticBezierTo(c.dx + pinch, c.dy - pinch, c.dx + r, c.dy)
      ..quadraticBezierTo(c.dx + pinch, c.dy + pinch, c.dx, c.dy + r)
      ..quadraticBezierTo(c.dx - pinch, c.dy + pinch, c.dx - r, c.dy)
      ..quadraticBezierTo(c.dx - pinch, c.dy - pinch, c.dx, c.dy - r)
      ..close();
    canvas.drawPath(path, Paint()..color = color);
  }

  @override
  bool shouldRepaint(_Sparkle old) => old.color != color;
}
