import 'dart:async';

import 'package:flutter/widgets.dart';

import '../machine.dart';
import '../model/typeset.dart';
import '../motion.dart';
import '../theme.dart';
import 'ink.dart';

/// What has been typed on the sheet in the machine, plus the caret dot.
class TypedSheet extends StatefulWidget {
  const TypedSheet({
    super.key,
    required this.machine,
    required this.geo,
    required this.set,
    required this.showCaret,
    required this.fadeTop,
    this.placeholder = 'Begin here.',
  });

  final LampMachine machine;
  final LamplightGeo geo;
  final Typeset set;
  final bool showCaret;

  /// Lines fade out above this height, under the header or the heading.
  final double fadeTop;
  final String placeholder;

  @override
  State<TypedSheet> createState() => _TypedSheetState();
}

class _TypedSheetState extends State<TypedSheet> {
  final _caret = ValueNotifier(true);
  Timer? _blink;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _blink?.cancel();
    if (MediaQuery.disableAnimationsOf(context)) return;
    _blink = Timer.periodic(LamplightMotion.caret, (_) => _caret.value = !_caret.value);
  }

  @override
  void didUpdateWidget(TypedSheet old) {
    super.didUpdateWidget(old);
    if (old.set.text != widget.set.text) _caret.value = true;
  }

  @override
  void dispose() {
    _blink?.cancel();
    _caret.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Semantics(
    label: widget.set.text.isEmpty ? 'Blank page' : widget.set.text,
    textField: true,
    child: CustomPaint(
      size: Size.infinite,
      painter: _SheetPainter(
        widget.machine,
        widget.geo,
        widget.set,
        widget.showCaret ? _caret : null,
        widget.placeholder,
        widget.fadeTop,
      ),
    ),
  );
}

class _SheetPainter extends CustomPainter {
  _SheetPainter(this.m, this.geo, this.set, this.caret, this.placeholder, this.fadeTop)
    : super(repaint: Listenable.merge([m, caret]));

  final LampMachine m;
  final LamplightGeo geo;
  final Typeset set;
  final ValueNotifier<bool>? caret;
  final String placeholder;
  final double fadeTop;

  @override
  void paint(Canvas canvas, Size size) {
    final shift = m.scroll.value + m.pull.value;
    final current = m.railY - LamplightGeo.baselineAboveRail + shift;
    if (set.text.isEmpty) {
      Ink.line(
        canvas,
        m,
        placeholder,
        startX: geo.left,
        baseline: current,
        size: 18,
        cell: LamplightGeo.cell,
        seed: 3,
        strength: 0.62,
      );
    } else {
      Ink.page(
        canvas,
        m,
        set,
        left: geo.left,
        firstBaseline: current - m.feed.value * LamplightGeo.line,
        top: 0,
        bottom: size.height + LamplightGeo.line,
        fadeTop: fadeTop,
        hideLast: !m.inked,
      );
    }
    if (caret?.value ?? false) {
      final x = geo.left + set.cursorColumn * LamplightGeo.cell + 1;
      final lit = m.lightAt(Offset(x, current));
      canvas.drawCircle(
        Offset(x, current + 1),
        1.7,
        Paint()
          ..color = m.dark > 0.5 && lit < 0.3 ? LamplightColors.inkPale : LamplightColors.ink,
      );
    }
  }

  @override
  bool shouldRepaint(_SheetPainter old) =>
      old.set != set || old.fadeTop != fadeTop || old.geo != geo || old.caret != caret || old.m != m;
}

/// Shows on the fresh sheet while the old one is being pulled out.
class PullHintPainter extends CustomPainter {
  PullHintPainter(this.m, this.geo, {required this.threshold, required this.blank})
    : super(repaint: m);

  final LampMachine m;
  final LamplightGeo geo;
  final double threshold;
  final bool blank;

  @override
  void paint(Canvas canvas, Size size) {
    final pull = m.pull.value;
    final t = ((-pull - 66) / 22).clamp(0.0, 1.0);
    if (t <= 0) return;
    Ink.line(
      canvas,
      m,
      blank
          ? 'Nothing to file yet'
          : pull < threshold
          ? 'Let go to file it'
          : 'Keep pulling',
      centerX: geo.width / 2,
      baseline: m.railY - 61,
      size: 13.4,
      cell: 7.9,
      seed: 88,
      strength: t,
    );
  }

  @override
  bool shouldRepaint(PullHintPainter old) =>
      old.blank != blank || old.geo != geo || old.m != m;
}
