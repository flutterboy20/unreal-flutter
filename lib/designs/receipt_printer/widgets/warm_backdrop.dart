import 'dart:math' as math;

import 'package:flutter/widgets.dart';

import '../theme.dart';

/// Off-white backdrop with an amber halo around the printer. The halo
/// breathes slowly ([breath], repeating 0 → 1) and heats up while printing.
class WarmBackdrop extends StatelessWidget {
  const WarmBackdrop({super.key, required this.center, required this.breath, required this.heat});

  final Offset center;
  final Animation<double> breath;
  final Animation<double> heat;

  @override
  Widget build(BuildContext context) {
    return RepaintBoundary(
      child: CustomPaint(
        painter: _BackdropPainter(center, breath, heat),
        child: const SizedBox.expand(),
      ),
    );
  }
}

class _BackdropPainter extends CustomPainter {
  _BackdropPainter(this.center, this.breath, this.heat) : super(repaint: Listenable.merge([breath, heat]));

  final Offset center;
  final Animation<double> breath;
  final Animation<double> heat;

  @override
  void paint(Canvas canvas, Size size) {
    final all = Offset.zero & size;
    canvas.drawRect(
      all,
      Paint()
        ..shader = const LinearGradient(
          begin: Alignment(-0.9, -1),
          end: Alignment(0.5, 1),
          colors: [ReceiptPrinterColors.bgTop, ReceiptPrinterColors.bgMid, ReceiptPrinterColors.bgBottom],
          stops: [0, 0.5, 1],
        ).createShader(all),
    );

    // Soft window light from the top-left.
    canvas.drawCircle(
      Offset(size.width * 0.12, size.height * 0.04),
      size.width * 0.75,
      Paint()
        ..shader = RadialGradient(
          colors: const [Color(0x99FFFFFF), Color(0x00FFFFFF)],
        ).createShader(Rect.fromCircle(center: Offset(size.width * 0.12, size.height * 0.04), radius: size.width * 0.75)),
    );

    final b = 0.5 - 0.5 * math.cos(breath.value * 2 * math.pi);
    final h = heat.value;
    final wide = 0.30 + 0.08 * b + 0.22 * h;
    final tight = 0.32 + 0.10 * b + 0.30 * h;

    _halo(canvas, center, 270 + 30 * h, ReceiptPrinterColors.glow.withValues(alpha: wide), 0.8);
    _halo(canvas, center, 205 + 20 * h, const Color(0xFFF3AE52).withValues(alpha: tight), 0.5);
  }

  void _halo(Canvas canvas, Offset c, double r, Color color, double squash) {
    final rect = Rect.fromCenter(center: c, width: r * 2, height: r * 2 * squash);
    canvas.drawOval(
      rect,
      Paint()
        ..shader = RadialGradient(
          colors: [color, color.withValues(alpha: 0)],
        ).createShader(rect),
    );
  }

  @override
  bool shouldRepaint(_BackdropPainter old) => old.center != center;
}
