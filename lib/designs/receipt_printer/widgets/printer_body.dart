import 'package:flutter/widgets.dart';

import '../theme.dart';

const _w = ReceiptPrinterSpace.printerWidth;
const _cap = ReceiptPrinterSpace.capHeight;
const _leg = ReceiptPrinterSpace.legWidth;
const _legH = ReceiptPrinterSpace.legHeight;

/// Behind the paper: the amber halo and the throat of the slot.
class PrinterBack extends StatelessWidget {
  const PrinterBack({super.key});

  @override
  Widget build(BuildContext context) {
    return const RepaintBoundary(
      child: CustomPaint(size: Size(_w, _legH), painter: _BackPainter()),
    );
  }
}

/// In front of the paper: the glossy cap and the two roller ends.
class PrinterFront extends StatelessWidget {
  const PrinterFront({super.key});

  @override
  Widget build(BuildContext context) {
    return const RepaintBoundary(
      child: CustomPaint(size: Size(_w, _legH), painter: _FrontPainter()),
    );
  }
}

class _BackPainter extends CustomPainter {
  const _BackPainter();

  @override
  void paint(Canvas canvas, Size size) {
    // Warm halo that hugs the lower edge, as if lit from inside.
    final halo = RRect.fromLTRBR(-2, 10, _w + 2, _legH + 2, const Radius.circular(16));
    canvas.drawRRect(
      halo,
      Paint()
        ..color = const Color(0xB3F0A443)
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 11),
    );

    // Throat: the dark amber mouth the paper feeds out of.
    final throat = Rect.fromLTRB(_leg - 1, 26, _w - _leg + 1, 74);
    canvas.drawRect(
      throat,
      Paint()
        ..shader = const LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [ReceiptPrinterColors.throatDeep, ReceiptPrinterColors.throat, Color(0xFFEDB467)],
          stops: [0, 0.45, 1],
        ).createShader(throat),
    );
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

class _FrontPainter extends CustomPainter {
  const _FrontPainter();

  @override
  void paint(Canvas canvas, Size size) {
    _drawLeg(canvas, left: true);
    _drawLeg(canvas, left: false);

    // Cap.
    final cap = RRect.fromLTRBAndCorners(
      0,
      0,
      _w,
      _cap,
      topLeft: const Radius.circular(13),
      topRight: const Radius.circular(13),
      bottomLeft: const Radius.circular(9),
      bottomRight: const Radius.circular(9),
    );
    final capRect = cap.outerRect;
    canvas.drawRRect(
      cap,
      Paint()
        ..shader = const LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [
            ReceiptPrinterColors.capEdge,
            ReceiptPrinterColors.capFace,
            ReceiptPrinterColors.capHighlight,
            Color(0xFFF9EFDC),
            ReceiptPrinterColors.capShade,
            ReceiptPrinterColors.rim,
          ],
          stops: [0, 0.1, 0.36, 0.62, 0.86, 1],
        ).createShader(capRect),
    );
    // Rounded ends catch less light.
    canvas.drawRRect(
      cap,
      Paint()
        ..shader = const LinearGradient(
          colors: [Color(0x80E3AE5F), Color(0x00E3AE5F), Color(0x00E3AE5F), Color(0x80E3AE5F)],
          stops: [0, 0.07, 0.93, 1],
        ).createShader(capRect),
    );
    // Specular line along the top.
    canvas.drawLine(
      const Offset(16, 4),
      const Offset(_w - 16, 4),
      Paint()
        ..color = const Color(0xCCFFFFFF)
        ..strokeWidth = 1.6
        ..strokeCap = StrokeCap.round,
    );
    // Glossy band.
    final band = Rect.fromLTRB(10, 13, _w - 10, 22);
    canvas.drawRRect(
      RRect.fromRectAndRadius(band, const Radius.circular(5)),
      Paint()
        ..color = const Color(0x66FFFFFF)
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 3),
    );

    // Lip of the slot, right above the paper.
    canvas.drawLine(
      const Offset(_leg, _cap - 1),
      const Offset(_w - _leg, _cap - 1),
      Paint()
        ..color = const Color(0xFFCF7A22)
        ..strokeWidth = 2,
    );
  }

  void _drawLeg(Canvas canvas, {required bool left}) {
    final x0 = left ? 0.0 : _w - _leg;
    final r = RRect.fromLTRBAndCorners(
      x0,
      18,
      x0 + _leg,
      _legH,
      bottomLeft: Radius.circular(left ? 10 : 4),
      bottomRight: Radius.circular(left ? 4 : 10),
    );
    final rect = r.outerRect;
    final outer = const Color(0xFFE9B868);
    final inner = const Color(0xFFE2A552);
    canvas.drawRRect(
      r,
      Paint()
        ..shader = LinearGradient(
          colors: left
              ? [outer, const Color(0xFFFBF2E0), const Color(0xFFF6E6C6), inner]
              : [inner, const Color(0xFFF6E6C6), const Color(0xFFFBF2E0), outer],
          stops: const [0, 0.35, 0.75, 1],
        ).createShader(rect),
    );
    // Bottom of each roller end darkens toward the glow.
    canvas.drawRRect(
      r,
      Paint()
        ..shader = const LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [Color(0x00E39A3C), Color(0x00E39A3C), Color(0x99E39A3C)],
          stops: [0, 0.6, 1],
        ).createShader(rect),
    );
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}
