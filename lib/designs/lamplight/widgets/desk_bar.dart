import 'package:flutter/widgets.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../machine.dart';
import '../showcase.dart';
import '../theme.dart';
import 'embossed.dart';
import 'ink.dart';

/// Header of the desk and the box: box / back, a typed caption, lamp switch.
class DeskBar extends StatelessWidget {
  const DeskBar({
    super.key,
    required this.machine,
    required this.inBox,
    required this.count,
    required this.caption,
    required this.dark,
    required this.onBox,
    required this.onLamp,
  });

  final LampMachine machine;
  final bool inBox;
  final int count;
  final String caption;
  final bool dark;
  final VoidCallback onBox;
  final VoidCallback onLamp;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.symmetric(horizontal: LamplightGeo.margin),
    child: Row(
      children: [
        EmbossedTap(
          key: LamplightKeys.box,
          machine: machine,
          size: const Size(66, 38),
          radius: 19,
          label: inBox ? 'Back to the desk' : 'Open the box, $count pages',
          onTap: onBox,
          child: AnimatedSwitcher(
            duration: const Duration(milliseconds: 240),
            child: inBox
                ? _BarIcon(LucideIcons.arrowLeft, machine, key: const ValueKey('back'))
                : Row(
                    key: ValueKey(count),
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      _BarIcon(LucideIcons.archive, machine),
                      const SizedBox(width: 6),
                      _Count(machine, count),
                    ],
                  ),
          ),
        ),
        Expanded(
          child: AnimatedSwitcher(
            duration: const Duration(milliseconds: 260),
            child: Semantics(
              key: ValueKey(caption),
              label: caption,
              child: CustomPaint(
                size: const Size(double.infinity, 38),
                painter: _CaptionPainter(machine, caption),
              ),
            ),
          ),
        ),
        LampSwitch(
          key: LamplightKeys.lampSwitch,
          machine: machine,
          on: dark,
          onTap: onLamp,
        ),
      ],
    ),
  );
}

Color _barInk(double night) =>
    Color.lerp(const Color(0xFF4A4036), const Color(0xFFEFE7DB), night)!;

class _BarIcon extends StatelessWidget {
  const _BarIcon(this.icon, this.machine, {super.key});

  final IconData icon;
  final LampMachine machine;

  @override
  Widget build(BuildContext context) => ValueListenableBuilder(
    valueListenable: machine.night,
    builder: (_, night, _) => Icon(icon, size: 17, color: _barInk(night)),
  );
}

class _Count extends StatelessWidget {
  const _Count(this.machine, this.count);

  final LampMachine machine;
  final int count;

  @override
  Widget build(BuildContext context) => ValueListenableBuilder(
    valueListenable: machine.night,
    builder: (_, night, _) => Padding(
      padding: const EdgeInsets.only(top: 3),
      child: Text(
        '$count',
        style: TextStyle(
          fontFamily: LamplightText.typeFamily,
          fontSize: 15,
          height: 1,
          color: _barInk(night),
        ),
      ),
    ),
  );
}

class _CaptionPainter extends CustomPainter {
  _CaptionPainter(this.m, this.text) : super(repaint: m);

  final LampMachine m;
  final String text;

  @override
  void paint(Canvas canvas, Size size) => Ink.line(
    canvas,
    m,
    text,
    centerX: size.width / 2,
    baseline: size.height / 2 + 4.4,
    size: 13.6,
    cell: 8,
    seed: 23,
    strength: 0.8,
    screen: const Offset(0, 4000),
  );

  @override
  bool shouldRepaint(_CaptionPainter old) => old.text != text || old.m != m;
}
