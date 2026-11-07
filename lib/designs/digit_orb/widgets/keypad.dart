import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../../core/widgets/pressable.dart';
import '../showcase.dart';
import '../theme.dart';

/// Minimal dark number pad that lives in the space below the card content.
class Keypad extends StatelessWidget {
  const Keypad({super.key, required this.onDigit, required this.onBackspace});

  final ValueChanged<String> onDigit;
  final VoidCallback onBackspace;

  static const _rows = [
    ['1', '2', '3'],
    ['4', '5', '6'],
    ['7', '8', '9'],
    ['', '0', '<'],
  ];

  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        for (final (r, row) in _rows.indexed) ...[
          if (r > 0) const SizedBox(height: DigitOrbSpace.keyGap),
          Row(
            children: [
              for (final (c, k) in row.indexed) ...[
                if (c > 0) const SizedBox(width: DigitOrbSpace.keyGap),
                Expanded(
                  child: k.isEmpty
                      ? const SizedBox(height: DigitOrbSpace.keyH)
                      : _Key(
                          key: k == '<' ? DigitOrbKeys.backspace : DigitOrbKeys.digit(k),
                          onTap: k == '<' ? onBackspace : () => onDigit(k),
                          child: k == '<'
                              ? const Icon(LucideIcons.delete, size: 21, color: DigitOrbColors.muted)
                              : Text(k, style: DigitOrbText.key),
                        ),
                ),
              ],
            ],
          ),
        ],
      ],
    );
  }
}

/// A key that flashes white on press, then fades back.
class _Key extends StatefulWidget {
  const _Key({super.key, required this.onTap, required this.child});

  final VoidCallback onTap;
  final Widget child;

  @override
  State<_Key> createState() => _KeyState();
}

class _KeyState extends State<_Key> with SingleTickerProviderStateMixin {
  late final _flash = AnimationController(vsync: this, duration: const Duration(milliseconds: 520));

  @override
  void dispose() {
    _flash.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Pressable(
      scale: 0.93,
      onTap: () {
        _flash.forward(from: 0);
        widget.onTap();
      },
      child: AnimatedBuilder(
        animation: _flash,
        builder: (context, child) {
          final f = _flash.isAnimating ? 1 - Curves.easeOut.transform(_flash.value) : 0.0;
          return Container(
            height: DigitOrbSpace.keyH,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: Color.lerp(DigitOrbColors.keyFill, const Color(0xFF3A3A3A), f),
              borderRadius: BorderRadius.circular(DigitOrbSpace.keyRadius),
              border: Border.all(color: Color.lerp(DigitOrbColors.keyBorder, DigitOrbColors.ink, f * 0.7)!),
            ),
            child: child,
          );
        },
        child: widget.child,
      ),
    );
  }
}
