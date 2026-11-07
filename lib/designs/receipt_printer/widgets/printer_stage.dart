import 'dart:math' as math;

import 'package:flutter/gestures.dart';
import 'package:flutter/widgets.dart';

import '../motion.dart';
import '../showcase.dart';
import '../theme.dart';
import 'printer_body.dart';
import 'receipt_paper.dart';

/// Printer with the receipt feeding out of it.
///
/// [feed] is how far the paper is out of the slot (px, smooth; stepped here).
/// [swing] is the hanging angle in radians, [pull] the finger's extra drag,
/// [tear] runs 0 → 1 while a torn receipt falls away.
class PrinterStage extends StatelessWidget {
  const PrinterStage({
    super.key,
    required this.feed,
    required this.feeding,
    required this.swing,
    required this.pull,
    required this.tear,
    required this.remnant,
    required this.torn,
    required this.tearSpin,
    required this.amount,
    required this.stamp,
    required this.onPullStart,
    required this.onPull,
    required this.onRelease,
  });

  final Animation<double> feed;
  final ValueGetter<bool> feeding;
  final Animation<double> swing;
  final Animation<double> pull;
  final Animation<double> tear;
  final Animation<double> remnant;
  final bool torn;
  final double tearSpin;
  final Animation<double> amount;
  final Animation<double> stamp;
  final VoidCallback onPullStart;
  final ValueChanged<double> onPull;
  final ValueChanged<double> onRelease;

  static const height = ReceiptPrinterSpace.mouthY + ReceiptPrinterSpace.paperHeight + 120;

  @override
  Widget build(BuildContext context) {
    const paperH = ReceiptPrinterSpace.paperHeight;
    const paperLeft = (ReceiptPrinterSpace.printerWidth - ReceiptPrinterSpace.paperWidth) / 2;

    final paper = RepaintBoundary(
      child: GestureDetector(
        key: ReceiptPrinterKeys.paper,
        behavior: HitTestBehavior.opaque,
        onVerticalDragStart: (_) => onPullStart(),
        onVerticalDragUpdate: (d) => onPull(d.delta.dy),
        onVerticalDragEnd: (d) => onRelease(d.velocity.pixelsPerSecond.dy),
        dragStartBehavior: DragStartBehavior.down,
        child: ReceiptPaper(torn: torn, amount: amount, stamp: stamp),
      ),
    );

    return SizedBox(
      width: ReceiptPrinterSpace.printerWidth,
      height: height,
      child: AnimatedBuilder(
        animation: Listenable.merge([feed, swing, pull, tear, remnant]),
        builder: (context, _) {
          final fed = ReceiptPrinterMotion.stepped(feed.value);
          final t = tear.value;
          final fall = 1150 * t * t;
          final shudder = feeding() ? 0.6 * math.sin(feed.value * 2.3) : 0.0;
          final out = torn ? remnant.value : fed + pull.value;

          return Stack(
            clipBehavior: Clip.none,
            children: [
              Positioned(top: shudder, left: 0, child: const PrinterBack()),
              Positioned(
                top: ReceiptPrinterSpace.mouthY,
                left: paperLeft,
                width: ReceiptPrinterSpace.paperWidth,
                height: height - ReceiptPrinterSpace.mouthY,
                child: ClipRect(
                  clipper: const _BelowMouth(),
                  child: Transform.rotate(
                    angle: swing.value,
                    alignment: Alignment.topCenter,
                    child: Stack(
                      clipBehavior: Clip.none,
                      children: [
                        Positioned(
                          left: 0,
                          top: fed - paperH - receiptLead + pull.value + fall,
                          child: Transform.rotate(angle: tearSpin * t * t, child: paper),
                        ),
                        if (torn) Positioned(left: 0, top: 0, child: ReceiptRemnant(height: remnant.value)),
                        Positioned(left: 0, top: 0, child: SlotShade(visible: out)),
                      ],
                    ),
                  ),
                ),
              ),
              Positioned(top: shudder, left: 0, child: const PrinterFront()),
            ],
          );
        },
      ),
    );
  }
}

/// Hides paper that is still inside the printer; free below and to the sides.
class _BelowMouth extends CustomClipper<Rect> {
  const _BelowMouth();

  @override
  Rect getClip(Size size) => const Rect.fromLTRB(-600, 0, 900, 4000);

  @override
  bool shouldReclip(covariant CustomClipper<Rect> oldClipper) => false;
}
