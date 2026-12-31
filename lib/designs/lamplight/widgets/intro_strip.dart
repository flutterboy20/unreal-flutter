import 'dart:math' as math;

import 'package:flutter/widgets.dart';

import '../machine.dart';
import '../theme.dart';
import 'ink.dart';

/// Copy for the three introduction pages.
abstract final class IntroCopy {
  static const titles = ['Type something.', 'Meet your light.', 'Keep what you write.'];
  static const lines = [
    ['A thought. A plan. Something to remember.'],
    ['Hold either side of the capsule to turn on', 'night mode.'],
    ['Pull the paper up to file it in the box.', 'It will be there later.'],
  ];
}

/// Headings and pointer arrows of the introduction. They ride a horizontal
/// strip while paper, rail and carriage stay where they are.
class IntroPainter extends CustomPainter {
  IntroPainter({
    required this.m,
    required this.geo,
    required this.from,
    required this.to,
    required this.slide,
    required this.retype,
    required this.arrow,
  }) : super(repaint: Listenable.merge([m, slide, retype, arrow]));

  final LampMachine m;
  final LamplightGeo geo;

  /// 0, 1, 2 are the pages; 3 is the desk, which has no heading.
  final int from;
  final int to;
  final Animation<double> slide;

  /// After a slide lands, the old heading is typed over with the new one.
  final Animation<double> retype;
  final Animation<double> arrow;

  @override
  void paint(Canvas canvas, Size size) {
    final t = slide.value;
    final way = to >= from ? 1 : -1;
    if (t >= 1) {
      _page(canvas, to, 0, from < 3 && to != from ? retype.value : 1, arrow.value);
      return;
    }
    _page(canvas, from, -t * size.width * way, 1, 1);
    // The next page slides in still wearing the previous heading.
    _page(canvas, to, (1 - t) * size.width * way, from < 3 && to < 3 ? 0 : 1, 0);
  }

  void _page(Canvas canvas, int page, double dx, double sweep, double arrow) {
    if (page > 2) return;
    canvas.save();
    canvas.translate(dx, 0);
    _heading(canvas, page, sweep, Offset(dx, 0));
    if (page > 0) _arrow(canvas, page, arrow);
    canvas.restore();
  }

  void _heading(Canvas canvas, int page, double sweep, Offset screen) {
    void typed(String now, String before, double baseline, double size, double cell, int seed) {
      if (now.isEmpty && before.isEmpty) return;
      final cx = geo.width / 2;
      if (sweep >= 1) {
        Ink.line(canvas, m, now, centerX: cx, baseline: baseline, size: size, cell: cell, seed: seed, screen: screen);
        return;
      }
      // One wipe position in px, so both strings change at the same place.
      final span = math.max(now.length, before.length) * cell;
      final cut = cx - span / 2 + span * sweep;
      int index(String s) => ((cut - (cx - s.length * cell / 2)) / cell).round().clamp(0, s.length);
      Ink.line(canvas, m, now, centerX: cx, baseline: baseline, size: size, cell: cell, seed: seed, screen: screen, upTo: index(now));
      Ink.line(canvas, m, before, centerX: cx, baseline: baseline, size: size, cell: cell, seed: seed - 5, screen: screen, from: index(before));
    }

    final prev = from < 3 ? from : page;
    typed(IntroCopy.titles[page], IntroCopy.titles[prev], geo.titleY, 15.8, 9.6, 5 + page * 5);
    final now = IntroCopy.lines[page], before = IntroCopy.lines[prev];
    for (var i = 0; i < 2; i++) {
      typed(
        i < now.length ? now[i] : '',
        i < before.length ? before[i] : '',
        geo.titleY + 23.5 + i * 12,
        12.6,
        7.5,
        50 + page * 5 + i,
      );
    }
  }

  void _arrow(Canvas canvas, int page, double drawn) {
    final t = Curves.easeInOutCubic.transform(drawn);
    if (t <= 0) return;
    final rail = geo.deskRail;
    final w = geo.width;
    final path = Path();
    final Offset tip, from;
    if (page == 1) {
      // From the hint, around the right side, to the capsule's shoulder.
      final x = math.min(m.carriage.value + 37, w - 90);
      tip = Offset(x, rail - 25);
      final bulge = w - 49;
      path
        ..moveTo(w - 82, rail - 193)
        ..cubicTo(w - 63, rail - 174, bulge, rail - 155, bulge, rail - 135)
        ..cubicTo(bulge, rail - 88, bulge - 82, rail - 54, tip.dx, tip.dy);
      from = Offset(bulge - 70, rail - 47);
    } else {
      // Up from beside the typed text: this is the way to pull.
      tip = Offset(w - 58, rail - 176);
      path
        ..moveTo(w - 74, rail - 44)
        ..cubicTo(w - 42, rail - 74, w - 40, rail - 132, tip.dx, tip.dy);
      from = Offset(w - 48, rail - 148);
    }
    final paint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.15
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round
      // By night the arrow starts in the dark and ends in the light, so it
      // takes a mid tone that reads on both.
      ..color = Color.lerp(
        LamplightColors.ink.withValues(alpha: 0.86),
        const Color(0xFFB6AA98),
        m.dark,
      )!;
    for (final metric in path.computeMetrics()) {
      canvas.drawPath(metric.extractPath(0, metric.length * t), paint);
    }
    final head = ((t - 0.86) / 0.14).clamp(0.0, 1.0);
    if (head > 0) {
      final back = (from - tip).direction;
      for (final side in const [-0.42, 0.42]) {
        canvas.drawLine(tip, tip + Offset.fromDirection(back + side, 10 * head), paint);
      }
    }
  }

  @override
  bool shouldRepaint(IntroPainter old) =>
      old.from != from || old.to != to || old.geo != geo || old.m != m;
}

/// A plain sans label that is also a button: "Turn on the lamp".
class LampLabel extends StatefulWidget {
  const LampLabel({super.key, required this.machine, required this.on, required this.onTap});

  final LampMachine machine;
  final bool on;
  final VoidCallback onTap;

  @override
  State<LampLabel> createState() => _LampLabelState();
}

class _LampLabelState extends State<LampLabel> {
  bool _down = false;

  void _set(bool v) => setState(() => _down = v);

  @override
  Widget build(BuildContext context) => Semantics(
    button: true,
    child: GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTapDown: (_) => _set(true),
      onTapUp: (_) => _set(false),
      onTapCancel: () => _set(false),
      onTap: widget.onTap,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 28, vertical: 14),
        child: AnimatedOpacity(
          opacity: _down ? 0.16 : 1,
          duration: Duration(milliseconds: _down ? 30 : 260),
          child: AnimatedSwitcher(
            duration: const Duration(milliseconds: 260),
            child: AnimatedBuilder(
              key: ValueKey(widget.on),
              animation: widget.machine.night,
              builder: (_, _) => Text(
                widget.on ? 'Turn off the lamp' : 'Turn on the lamp',
                style: LamplightText.label.copyWith(
                  color: Color.lerp(
                    const Color(0xE629231D),
                    const Color(0xFFE9E1D5),
                    widget.machine.night.value,
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    ),
  );
}

/// Quiet typed link: "Skip introduction", "Replay introduction".
class TypedLink extends StatelessWidget {
  const TypedLink({
    super.key,
    required this.machine,
    required this.text,
    required this.onTap,
    this.alignRight = false,
  });

  final LampMachine machine;
  final String text;
  final VoidCallback onTap;
  final bool alignRight;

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
