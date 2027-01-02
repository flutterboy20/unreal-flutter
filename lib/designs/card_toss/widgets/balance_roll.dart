import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter/scheduler.dart';
import 'package:flutter/widgets.dart';

import '../model/spring.dart';
import '../theme.dart';

/// An amount on number wheels. Every wheel is a spring, so a new amount can
/// come in while the last one is still rolling.
class BalanceRoll extends StatefulWidget {
  const BalanceRoll({super.key, required this.amount, required this.color});

  final int amount;
  final Color color;

  @override
  State<BalanceRoll> createState() => _BalanceRollState();
}

class _Wheel {
  _Wheel(int place)
    // The leading digits settle first.
    : digit = Spring(0, (9.0 + place * 1.1, 0.8)),
      width = Spring(0, const (14, 1));

  final Spring digit;

  /// 1 while the amount is long enough to need this digit.
  final Spring width;
}

class _BalanceRollState extends State<BalanceRoll> with SingleTickerProviderStateMixin {
  static const _places = 6;
  final _wheels = [for (var i = 0; i < _places; i++) _Wheel(i)];
  final _ink = Spring(1, const (11, 1));
  final _frame = ValueNotifier(0);
  late Color _from = widget.color;
  late final Ticker _ticker = createTicker(_tick);
  Duration _last = Duration.zero;
  final _glyphs = <String, TextPainter>{
    for (final g in [r'$', ',', for (var i = 0; i < 10; i++) '$i'])
      g: TextPainter(
        text: TextSpan(text: g, style: CardTossText.balance.copyWith(color: const Color(0xFFFFFFFF))),
        textDirection: TextDirection.ltr,
      )..layout(),
  };

  Color get _color => Color.lerp(_from, widget.color, _ink.value.clamp(0, 1))!;

  @override
  void initState() {
    super.initState();
    _roll();
  }

  @override
  void didUpdateWidget(BalanceRoll old) {
    super.didUpdateWidget(old);
    if (old.color != widget.color) {
      _from = Color.lerp(_from, old.color, _ink.value.clamp(0, 1))!;
      _ink
        ..jump(0)
        ..target = 1;
    }
    if (old.amount != widget.amount) _roll();
  }

  void _roll() {
    var rest = widget.amount;
    for (final w in _wheels) {
      w.width.target = rest > 0 ? 1 : 0;
      w.digit.target = (rest % 10).toDouble();
      rest ~/= 10;
    }
    if (MediaQueryData.fromView(View.of(context)).disableAnimations) {
      for (final w in _wheels) {
        w.width.jump(w.width.target);
        w.digit.jump(w.digit.target);
      }
    }
    if (!_ticker.isActive) {
      _last = Duration.zero;
      _ticker.start();
    }
  }

  void _tick(Duration now) {
    final dt = math.min((now - _last).inMicroseconds / 1e6, 1 / 24);
    _last = now;
    _ink.step(dt);
    for (final w in _wheels) {
      w.digit.step(dt);
      w.width.step(dt);
    }
    _frame.value++;
    if (_ink.still && _wheels.every((w) => w.digit.still && w.width.still)) _ticker.stop();
  }

  @override
  void dispose() {
    _ticker.dispose();
    _frame.dispose();
    for (final g in _glyphs.values) {
      g.dispose();
    }
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => RepaintBoundary(
    child: CustomPaint(size: Size(300, _glyphs['0']!.height), painter: _RollPainter(this, _frame)),
  );
}

class _RollPainter extends CustomPainter {
  _RollPainter(this.roll, Listenable frame) : super(repaint: frame);

  final _BalanceRollState roll;

  /// The window is a little taller than the line, so the dollar sign fits.
  static const _spill = 7.0;

  @override
  void paint(Canvas canvas, Size size) {
    final bounds = Rect.fromLTRB(-6, -_spill, size.width + 6, size.height + _spill);
    canvas
      ..saveLayer(bounds, Paint()..colorFilter = ui.ColorFilter.mode(roll._color, BlendMode.srcIn))
      ..clipRect(bounds);
    var x = 0.0;

    double glyph(String g, double y, double shown) {
      final p = roll._glyphs[g]!;
      if (shown > 0.01) p.paint(canvas, Offset(x, y));
      return p.width;
    }

    x += glyph(r'$', 0, 1);
    for (var i = _BalanceRollState._places - 1; i >= 0; i--) {
      final w = roll._wheels[i], shown = w.width.value.clamp(0.0, 1.0);
      if (shown > 0.01) {
        final v = w.digit.value, low = v.floor(), part = v - low;
        // A digit that isn't needed rolls away upwards.
        final hide = -(1 - shown) * size.height;
        final a = glyph('${low % 10}', hide - part * size.height, shown);
        final b = glyph('${(low + 1) % 10}', hide + (1 - part) * size.height, part > 0.001 ? shown : 0);
        x += (a + (b - a) * part) * shown;
      }
      if (i == 3) x += glyph(',', -(1 - shown) * size.height, shown) * shown;
    }

    // The wheels fade out at the top and bottom of their window.
    canvas
      ..drawRect(
        bounds,
        Paint()
          ..blendMode = BlendMode.dstIn
          ..shader = ui.Gradient.linear(
            bounds.topLeft,
            bounds.bottomLeft,
            const [Color(0x00000000), Color(0xFF000000), Color(0xFF000000), Color(0x00000000)],
            const [0, 0.15, 0.87, 1],
          ),
      )
      ..restore();
  }

  @override
  bool shouldRepaint(_RollPainter old) => old.roll != roll;
}
