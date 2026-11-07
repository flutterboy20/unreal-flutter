import 'dart:math' as math;

import 'package:flutter/widgets.dart';

import '../theme.dart';

/// Fictional cafe stamp. Lands like a rubber stamp as [progress] runs 0 → 1.
class BrandStamp extends StatelessWidget {
  const BrandStamp({super.key, required this.progress});

  final Animation<double> progress;

  static const size = 58.0;

  @override
  Widget build(BuildContext context) {
    final face = SizedBox.square(
      dimension: size,
      child: CustomPaint(
        painter: const _StampPainter(),
        child: Center(child: Text('Chai Co.', style: ReceiptPrinterText.stamp)),
      ),
    );
    return AnimatedBuilder(
      animation: progress,
      child: face,
      builder: (context, child) {
        final t = progress.value;
        if (t <= 0) return const SizedBox.square(dimension: size);
        final c = Curves.easeOutBack.transform(t);
        return Opacity(
          opacity: (t * 3).clamp(0.0, 1.0),
          child: Transform.rotate(
            angle: (1 - c) * -0.38,
            child: Transform.scale(scale: 1.8 - 0.8 * c, child: child),
          ),
        );
      },
    );
  }
}

class _StampPainter extends CustomPainter {
  const _StampPainter();

  @override
  void paint(Canvas canvas, Size size) {
    final c = size.center(Offset.zero);
    final r = size.shortestSide / 2;
    canvas.drawCircle(c, r - 3.2, Paint()..color = ReceiptPrinterColors.stamp);

    // Dashed outer ring.
    final ring = Paint()
      ..color = ReceiptPrinterColors.stamp
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.1;
    const dashes = 34;
    const sweep = 2 * math.pi / dashes;
    final rect = Rect.fromCircle(center: c, radius: r - 0.8);
    for (var i = 0; i < dashes; i++) {
      canvas.drawArc(rect, i * sweep, sweep * 0.55, false, ring);
    }
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}
