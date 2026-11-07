import 'package:flutter/widgets.dart';

import '../showcase.dart';
import '../theme.dart';
import 'print_button.dart';

/// Title, subtitle and the print button. [visible] 1 = shown; it fades and
/// drops as it hides, each line a little behind the one above on the way in.
class SuccessCopy extends StatelessWidget {
  const SuccessCopy({super.key, required this.visible, required this.onPrint});

  final Animation<double> visible;
  final VoidCallback onPrint;

  @override
  Widget build(BuildContext context) {
    final lines = <Widget>[
      Text('Payment Successful', style: ReceiptPrinterText.title, textAlign: TextAlign.center),
      Text(
        "You're all set—now let the chai-times roll!",
        style: ReceiptPrinterText.subtitle,
        textAlign: TextAlign.center,
      ),
      PrintButton(key: ReceiptPrinterKeys.button, onPressed: onPrint),
    ];
    const gaps = [0.0, 8.0, 26.0];

    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        for (var i = 0; i < lines.length; i++)
          Padding(
            padding: EdgeInsets.only(top: gaps[i]),
            child: _Line(visible: visible, index: i, child: lines[i]),
          ),
      ],
    );
  }
}

class _Line extends StatelessWidget {
  const _Line({required this.visible, required this.index, required this.child});

  final Animation<double> visible;
  final int index;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: visible,
      child: child,
      builder: (_, child) {
        // Stagger: later lines lag slightly behind.
        final v = ((visible.value - index * 0.12) / (1 - 0.24)).clamp(0.0, 1.0);
        return IgnorePointer(
          ignoring: visible.value < 0.95,
          child: Opacity(
            opacity: v,
            child: Transform.translate(offset: Offset(0, (1 - v) * 26), child: child),
          ),
        );
      },
    );
  }
}
