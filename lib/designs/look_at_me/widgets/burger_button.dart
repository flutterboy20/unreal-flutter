import 'dart:math' as math;

import 'package:flutter/widgets.dart';

import '../../../core/widgets/pressable.dart';
import '../theme.dart';

/// Three bars that fold into an X on tap.
class BurgerButton extends StatefulWidget {
  const BurgerButton({super.key});

  @override
  State<BurgerButton> createState() => _BurgerButtonState();
}

class _BurgerButtonState extends State<BurgerButton> with SingleTickerProviderStateMixin {
  late final _c = AnimationController(vsync: this, duration: const Duration(milliseconds: 380));

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Pressable(
      scale: 0.88,
      onTap: () => _c.isForwardOrCompleted ? _c.reverse() : _c.forward(),
      child: Padding(
        padding: const EdgeInsets.all(8),
        child: CustomPaint(
          size: const Size(32, 27),
          painter: _BurgerPainter(CurvedAnimation(parent: _c, curve: Curves.easeOutCubic, reverseCurve: Curves.easeInCubic)),
        ),
      ),
    );
  }
}

class _BurgerPainter extends CustomPainter {
  _BurgerPainter(this.t) : super(repaint: t);

  final Animation<double> t;

  @override
  void paint(Canvas canvas, Size size) {
    final v = t.value;
    final paint = Paint()
      ..color = LookAtMeColors.ink
      ..strokeWidth = 4.5
      ..strokeCap = StrokeCap.round;
    final c = size.center(Offset.zero);
    const half = 14.0;
    // Bars meet in the middle first, then cross.
    final gap = 11.0 * (1 - (v * 2).clamp(0.0, 1.0));
    final turn = ((v - 0.5) * 2).clamp(0.0, 1.2);
    for (final dir in const [-1.0, 1.0]) {
      canvas.save();
      canvas.translate(c.dx, c.dy + dir * gap);
      canvas.rotate(dir * turn * math.pi / 4);
      canvas.drawLine(const Offset(-half, 0), const Offset(half, 0), paint);
      canvas.restore();
    }
    final mid = (1 - v * 2.2).clamp(0.0, 1.0);
    if (mid > 0) {
      canvas.drawLine(c - Offset(half * mid, 0), c + Offset(half * mid, 0), paint);
    }
  }

  @override
  bool shouldRepaint(_BurgerPainter old) => old.t != t;
}
