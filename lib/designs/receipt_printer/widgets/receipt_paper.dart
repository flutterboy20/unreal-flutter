import 'dart:math' as math;

import 'package:flutter/widgets.dart';

import '../theme.dart';
import 'brand_stamp.dart';

const _w = ReceiptPrinterSpace.paperWidth;
const _h = ReceiptPrinterSpace.paperHeight;
const _px = ReceiptPrinterSpace.paperPadX;

/// Blank roll above the printed receipt; hidden in the slot until the tear.
const receiptLead = 60.0;

/// The thermal receipt, [receiptLead] + paperHeight tall. The printed part
/// starts at y = [receiptLead]. While [torn] is false the top is a plain
/// continuation of the roll; once torn it gets a zigzag edge.
class ReceiptPaper extends StatelessWidget {
  const ReceiptPaper({
    super.key,
    required this.torn,
    required this.amount,
    required this.stamp,
  });

  final bool torn;
  final Animation<double> amount;
  final Animation<double> stamp;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: _w,
      height: _h + receiptLead,
      child: CustomPaint(
        painter: _PaperPainter(torn: torn),
        child: Padding(
          padding: const EdgeInsets.only(top: receiptLead),
          child: Stack(
            children: [
              Positioned(left: _px, top: 46, child: Text('PAYMENT SUCCESSFUL', style: ReceiptPrinterText.rcHead)),
              Positioned(
                left: _px,
                top: 68,
                child: AnimatedBuilder(
                  animation: amount,
                  builder: (_, _) => Text(
                    '₹${(332.86 * amount.value).toStringAsFixed(2)}',
                    style: ReceiptPrinterText.rcAmount,
                  ),
                ),
              ),
              Positioned(
                left: _px,
                top: 94,
                child: Text('28TH APRIL 2025 | UPI(PAID)', style: ReceiptPrinterText.rcMeta),
              ),
              Positioned(
                left: 250 - BrandStamp.size / 2,
                top: 75 - BrandStamp.size / 2,
                child: BrandStamp(progress: stamp),
              ),
              const _Rule(125),
              ..._rows(146, const [
                ('1X Kulhad Chai', '₹79'),
                ('1X Bun Maska', '₹59'),
                ('1X Paneer Paratha', '₹179'),
              ], ReceiptPrinterText.rcItem),
              const _Rule(222),
              ..._rows(244, const [('Subtotal', '₹317.00'), ('Tax(5%)', '₹15.86')], ReceiptPrinterText.rcItem),
              const _Rule(299),
              ..._rows(312, const [('TOTAL', '₹332.86')], ReceiptPrinterText.rcTotal),
              const _Rule(340),
              Positioned(
                left: 0,
                right: 0,
                top: 366,
                child: Text('HAVE A NICE DAY!', textAlign: TextAlign.center, style: ReceiptPrinterText.rcFooter),
              ),
            ],
          ),
        ),
      ),
    );
  }

  static List<Widget> _rows(double top, List<(String, String)> rows, TextStyle style) => [
    for (var i = 0; i < rows.length; i++)
      Positioned(
        left: _px,
        right: _px,
        top: top + i * 21.5,
        child: Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [Text(rows[i].$1, style: style), Text(rows[i].$2, style: style)],
        ),
      ),
  ];
}

class _Rule extends StatelessWidget {
  const _Rule(this.y);

  final double y;

  @override
  Widget build(BuildContext context) {
    return Positioned(
      left: _px,
      right: _px,
      top: y,
      child: const SizedBox(height: 1, child: ColoredBox(color: ReceiptPrinterColors.rcDivider)),
    );
  }
}

/// Zigzag edge from [x0] to [x1]: teeth point down when [down] is true.
void _zigzag(Path p, double y, {required bool down, required bool leftToRight}) {
  const pitch = ReceiptPrinterSpace.toothPitch;
  const depth = ReceiptPrinterSpace.toothDepth;
  final n = (_w / pitch).round();
  final step = _w / n;
  for (var i = 1; i <= n * 2; i++) {
    final x = leftToRight ? i * step / 2 : _w - i * step / 2;
    final tip = i.isOdd;
    final dy = tip ? (down ? 0.0 : -depth) : (down ? -depth : 0.0);
    p.lineTo(x, y + dy + (down ? 0 : depth));
  }
}

Path receiptOutline({required bool torn, double top = 0, double bottom = _h + receiptLead}) {
  final p = Path();
  if (torn) {
    final y = top + receiptLead;
    p.moveTo(0, y + ReceiptPrinterSpace.toothDepth);
    _zigzag(p, y, down: false, leftToRight: true);
  } else {
    p
      ..moveTo(0, top)
      ..lineTo(_w, top);
  }
  p.lineTo(_w, bottom - ReceiptPrinterSpace.toothDepth);
  _zigzag(p, bottom, down: true, leftToRight: false);
  p.close();
  return p;
}

class _PaperPainter extends CustomPainter {
  const _PaperPainter({required this.torn});

  final bool torn;

  @override
  void paint(Canvas canvas, Size size) {
    final path = receiptOutline(torn: torn);
    canvas.drawShadow(path, ReceiptPrinterColors.paperShadow, 3, false);
    canvas.drawPath(
      path,
      Paint()
        ..shader = const LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [ReceiptPrinterColors.paperWarm, Color(0xFFFDFBF1), ReceiptPrinterColors.paper],
          stops: [0.1, 0.45, 0.8],
        ).createShader(Offset.zero & size),
    );
  }

  @override
  bool shouldRepaint(_PaperPainter old) => old.torn != torn;
}

/// The strip of roll left hanging under the slot right after a tear.
class ReceiptRemnant extends StatelessWidget {
  const ReceiptRemnant({super.key, required this.height});

  final double height;

  @override
  Widget build(BuildContext context) {
    if (height <= 0.5) return const SizedBox.shrink();
    return CustomPaint(size: Size(_w, height), painter: _RemnantPainter(height));
  }
}

class _RemnantPainter extends CustomPainter {
  const _RemnantPainter(this.h);

  final double h;

  @override
  void paint(Canvas canvas, Size size) {
    final p = Path()..moveTo(0, -2)..lineTo(_w, -2)..lineTo(_w, h - ReceiptPrinterSpace.toothDepth);
    _zigzag(p, h, down: true, leftToRight: false);
    p.close();
    canvas.drawPath(p, Paint()..color = ReceiptPrinterColors.paperWarm);
  }

  @override
  bool shouldRepaint(_RemnantPainter old) => old.h != h;
}

/// Amber shadow cast by the slot onto whatever paper is below it.
class SlotShade extends StatelessWidget {
  const SlotShade({super.key, required this.visible});

  /// How much paper is out of the slot, in px.
  final double visible;

  static const depth = 210.0;

  @override
  Widget build(BuildContext context) {
    final h = visible.clamp(0.0, depth);
    if (h <= 0) return const SizedBox.shrink();
    return IgnorePointer(
      child: CustomPaint(size: Size(_w, h), painter: _ShadePainter(h)),
    );
  }
}

class _ShadePainter extends CustomPainter {
  const _ShadePainter(this.h);

  final double h;

  @override
  void paint(Canvas canvas, Size size) {
    const full = Rect.fromLTWH(0, 0, _w, SlotShade.depth);
    canvas.drawRect(
      Rect.fromLTWH(0, 0, _w, h),
      Paint()
        ..shader = const LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [
            Color(0xFAC46C1A),
            Color(0xE6D58228),
            Color(0x8CE8A048),
            Color(0x47F2CC85),
            Color(0x1FF6DFA8),
            Color(0x08F6DFA8),
            Color(0x00F6DFA8),
          ],
          stops: [0, 0.045, 0.085, 0.16, 0.35, 0.7, 1],
        ).createShader(full),
    );
    // Soft side shading where the paper runs past the roller ends, fading out
    // downward so it never ends in a hard line.
    for (final left in [true, false]) {
      final strip = Rect.fromLTWH(left ? 0 : _w - 14, 0, 14, math.min(h, 70));
      canvas.drawRect(
        strip,
        Paint()
          ..shader = LinearGradient(
            begin: left ? Alignment.centerLeft : Alignment.centerRight,
            end: left ? Alignment.centerRight : Alignment.centerLeft,
            colors: const [Color(0x40E39A3C), Color(0x00E39A3C)],
          ).createShader(strip),
      );
    }
  }

  @override
  bool shouldRepaint(_ShadePainter old) => old.h != h;
}
