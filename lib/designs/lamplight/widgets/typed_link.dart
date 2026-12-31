import 'package:flutter/widgets.dart';

import '../machine.dart';
import 'ink.dart';

/// Quiet typed link, such as "Page removed. Undo".
class TypedLink extends StatelessWidget {
  const TypedLink({
    super.key,
    required this.machine,
    required this.text,
    required this.onTap,
  });

  final LampMachine machine;
  final String text;
  final VoidCallback onTap;

  static const cell = 8.6;

  @override
  Widget build(BuildContext context) => Semantics(
    button: true,
    label: text,
    onTap: onTap,
    excludeSemantics: true,
    child: GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 14),
        child: CustomPaint(
          size: Size(text.length * cell, 16),
          painter: _LinkPainter(machine, text),
        ),
      ),
    ),
  );
}

class _LinkPainter extends CustomPainter {
  _LinkPainter(this.m, this.text) : super(repaint: m);

  final LampMachine m;
  final String text;

  @override
  void paint(Canvas canvas, Size size) => Ink.line(
    canvas,
    m,
    text,
    startX: 0,
    baseline: 12.4,
    size: 14.2,
    cell: TypedLink.cell,
    seed: 71,
    strength: 0.62 + 0.4 * m.dark,
    screen: const Offset(0, 4000),
  );

  @override
  bool shouldRepaint(_LinkPainter old) => old.text != text || old.m != m;
}
