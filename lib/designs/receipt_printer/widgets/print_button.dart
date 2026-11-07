import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../../core/widgets/pressable.dart';
import '../theme.dart';

/// White pill with a printer icon. The icon's paper tray nudges on tap.
class PrintButton extends StatefulWidget {
  const PrintButton({super.key, required this.onPressed});

  final VoidCallback onPressed;

  @override
  State<PrintButton> createState() => _PrintButtonState();
}

class _PrintButtonState extends State<PrintButton> with SingleTickerProviderStateMixin {
  late final _nudge = AnimationController(vsync: this, duration: const Duration(milliseconds: 380));

  @override
  void dispose() {
    _nudge.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final icon = AnimatedBuilder(
      animation: _nudge,
      child: const Icon(LucideIcons.printer, size: 19, color: ReceiptPrinterColors.buttonInk),
      builder: (_, child) {
        final t = _nudge.value;
        // Quick down-up bob, like the head clicking.
        final dy = t < 0.35 ? 2.2 * (t / 0.35) : 2.2 * (1 - Curves.easeOutBack.transform((t - 0.35) / 0.65));
        return Transform.translate(offset: Offset(0, dy), child: child);
      },
    );

    return Pressable(
      scale: 0.95,
      onTap: () {
        _nudge.forward(from: 0);
        widget.onPressed();
      },
      child: Container(
        width: ReceiptPrinterSpace.buttonWidth,
        height: ReceiptPrinterSpace.buttonHeight,
        decoration: BoxDecoration(
          color: ReceiptPrinterColors.button,
          borderRadius: BorderRadius.circular(ReceiptPrinterSpace.buttonRadius),
          border: Border.all(color: const Color(0x0F000000), width: 0.6),
          boxShadow: const [
            BoxShadow(color: Color(0x14000000), blurRadius: 20, offset: Offset(0, 8)),
            BoxShadow(color: Color(0x0D000000), blurRadius: 3, offset: Offset(0, 1)),
          ],
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            icon,
            const SizedBox(width: 9),
            Text('Print receipt', style: ReceiptPrinterText.button),
          ],
        ),
      ),
    );
  }
}
