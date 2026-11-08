import 'dart:math' as math;

import 'package:flutter/widgets.dart';

import '../pages.dart';

/// The light, blurry gradient behind a page: a soft base with three color
/// blobs that drift slowly. Painted at the card's current size, so it shrinks
/// with the page during the pinch.
class PageBackdrop extends StatelessWidget {
  const PageBackdrop({
    super.key,
    required this.palette,
    required this.drift,
    required this.opacity,
  });

  final PagePalette palette;
  final Animation<double> drift;
  final double opacity;

  @override
  Widget build(BuildContext context) {
    return RepaintBoundary(
      child: CustomPaint(
        painter: _BackdropPainter(palette, drift, opacity),
        size: Size.infinite,
      ),
    );
  }
}

class _BackdropPainter extends CustomPainter {
  _BackdropPainter(this.palette, this.drift, this.opacity)
    : super(repaint: drift);

  final PagePalette palette;
  final Animation<double> drift;
  final double opacity;

  @override
  void paint(Canvas canvas, Size size) {
    if (opacity <= 0) return;
    final rect = Offset.zero & size;
    final w = size.width;
    final h = size.height;
    final a = drift.value * 2 * math.pi;

    Color o(Color c, [double k = 1]) => c.withValues(alpha: c.a * opacity * k);

    canvas.drawRect(
      rect,
      Paint()
        ..shader = LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [o(palette.top), o(palette.bottom)],
        ).createShader(rect),
    );

    void blob(Color color, Offset c, double r, double k) {
      canvas.drawCircle(
        c,
        r,
        Paint()
          ..shader = RadialGradient(
            colors: [o(color, k), o(color, k * 0.55), o(color, 0)],
            stops: const [0, 0.45, 1],
          ).createShader(Rect.fromCircle(center: c, radius: r)),
      );
    }

    final d = w * 0.045;
    blob(
      palette.halo,
      Offset(w * 0.55 + math.sin(a) * d, h * 0.24 + math.cos(a) * d * 0.6),
      w * 0.78,
      1,
    );
    blob(
      palette.blobA,
      Offset(w * 0.86 + math.cos(a + 1.3) * d, h * 0.4 + math.sin(a + 1.3) * d),
      w * 0.7,
      1,
    );
    blob(
      palette.blobB,
      Offset(
        w * 0.12 + math.sin(a + 2.6) * d,
        h * 0.66 + math.cos(a + 2.6) * d,
      ),
      w * 0.62,
      0.95,
    );
  }

  @override
  bool shouldRepaint(_BackdropPainter old) =>
      old.palette != palette || old.opacity != opacity || old.drift != drift;
}
