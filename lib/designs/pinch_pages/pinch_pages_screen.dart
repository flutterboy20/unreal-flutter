import 'dart:math' as math;
import 'dart:ui' show ImageFilter;

import 'package:flutter/physics.dart';
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';

import 'motion.dart';
import 'pages.dart';
import 'showcase.dart';
import 'theme.dart';
import 'widgets/deck_card.dart';

/// Pinch a page to fold it into a dark stack of all pages; tap a card (or
/// spread two fingers on it) to unfold it again.
class PinchPagesScreen extends StatefulWidget {
  const PinchPagesScreen({super.key});

  @override
  State<PinchPagesScreen> createState() => _PinchPagesScreenState();
}

class _PinchPagesScreenState extends State<PinchPagesScreen>
    with TickerProviderStateMixin {
  /// 0 = full page, 1 = stack. Unbounded so springs can settle past the ends.
  late final AnimationController _t = AnimationController.unbounded(vsync: this)
    ..addStatusListener(_onStatus);
  late final AnimationController _intro = AnimationController(
    vsync: this,
    duration: PinchPagesMotion.intro,
  )..forward();
  late final AnimationController _drift = AnimationController(
    vsync: this,
    duration: PinchPagesMotion.drift,
  )..repeat();

  int _selected = pinchStartPage;
  bool _pinching = false;
  bool _springing = false;
  double _t0 = 0;
  double _baseScale = 1;
  Size _size = PinchPagesSpace.frame;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    for (final asset in const ['greenhouse.jpg', 'brunch.jpg']) {
      precacheImage(AssetImage('assets/designs/pinch-pages/$asset'), context);
    }
  }

  @override
  void dispose() {
    _t.dispose();
    _intro.dispose();
    _drift.dispose();
    super.dispose();
  }

  void _onStatus(AnimationStatus status) {
    if (!status.isAnimating && _springing) setState(() => _springing = false);
  }

  double get _sx => _size.width / PinchPagesSpace.frame.width;
  double get _sy => _size.height / PinchPagesSpace.frame.height;

  Rect _deckRect(int i) {
    final r = pinchPages[i].deckRect;
    return Rect.fromLTWH(
      r.left * _sx,
      r.top * _sy,
      r.width * _sx,
      r.height * _sy,
    );
  }

  // ---- Gestures ----------------------------------------------------------

  void _onScaleUpdate(ScaleUpdateDetails d) {
    if (d.pointerCount < 2) return;
    if (!_pinching) {
      _t.stop();
      _t0 = _t.value;
      _baseScale = d.scale;
      if (_t0 > 0.95) {
        // Spreading in the stack opens the card under the fingers.
        for (var i = 0; i < pinchPages.length; i++) {
          if (_deckRect(i).contains(d.localFocalPoint)) {
            _selected = i;
            break;
          }
        }
      }
      setState(() => _pinching = true);
    }
    final ratio = d.scale / _baseScale;
    final span = ratio < 1
        ? PinchPagesMotion.pinchSpan
        : PinchPagesMotion.spreadSpan;
    var next = _t0 + (1 - ratio) / span;
    // Rubber-band past either end.
    if (next < 0) next = -_rubber(-next);
    if (next > 1) next = 1 + _rubber(next - 1);
    if ((next - 0.5).sign != (_t.value - 0.5).sign) {
      HapticFeedback.selectionClick();
    }
    _t.value = next;
  }

  double _rubber(double over) => 0.12 * (1 - 1 / (over * 3 + 1));

  void _onScaleEnd(ScaleEndDetails d) {
    if (!_pinching) return;
    setState(() => _pinching = false);
    final t = _t.value;
    final span = t < _t0
        ? PinchPagesMotion.pinchSpan
        : PinchPagesMotion.spreadSpan;
    final velocity = -d.scaleVelocity / span;
    final double target;
    if (velocity.abs() > 0.9) {
      target = velocity > 0 ? 1 : 0;
    } else {
      target = t > 0.5 ? 1 : 0;
    }
    _settle(target, velocity);
  }

  void _settle(double target, [double velocity = 0]) {
    if (target == 1) HapticFeedback.mediumImpact();
    final spring = target == 1
        ? PinchPagesMotion.toDeck
        : PinchPagesMotion.toPage;
    setState(() => _springing = true);
    _t.animateWith(SpringSimulation(spring, _t.value, target, velocity));
  }

  void _open(int i) {
    setState(() => _selected = i);
    _settle(0, -1.5);
  }

  // ---- Layout ------------------------------------------------------------

  @override
  Widget build(BuildContext context) {
    return ColoredBox(
      color: PinchPagesColors.backdrop,
      child: DefaultTextStyle(
        style: const TextStyle(decoration: TextDecoration.none),
        child: LayoutBuilder(
          builder: (context, constraints) {
            _size = constraints.biggest;
            return GestureDetector(
              key: PinchPagesKeys.stage,
              behavior: HitTestBehavior.opaque,
              onScaleUpdate: _onScaleUpdate,
              onScaleEnd: _onScaleEnd,
              child: AnimatedBuilder(
                animation: Listenable.merge([_t, _intro]),
                builder: (context, _) => _stage(),
              ),
            );
          },
        ),
      ),
    );
  }

  Widget _stage() {
    final t = _t.value;
    final tc = t.clamp(0.0, 1.0);
    final sel = _deckRect(_selected);
    final r = Rect.lerp(Offset.zero & _size, sel, t)!;
    // Neighbours scale with the selected card, so the stack stays one piece.
    final ws = r.width / sel.width;
    final settled = !_pinching && !_springing && t > 0.98;
    final neighbourOpacity = PinchPagesMotion.neighbours.transform(tc);

    final cards = <Widget>[];
    for (var i = 0; i < pinchPages.length; i++) {
      if (i == _selected || neighbourOpacity <= 0) continue;
      final d = _deckRect(i);
      final top = i < _selected
          ? r.top - (sel.top - d.top) * ws
          : r.bottom + (d.top - sel.bottom) * ws;
      // Cards further from the selected one arrive a touch later.
      final lag =
          (1 - tc) *
          26 *
          _sy *
          (i - _selected).abs() *
          (i < _selected ? -1 : 1);
      final rect = Rect.fromLTWH(
        r.left + (d.left - sel.left) * ws,
        top + lag,
        d.width * ws,
        d.height * ws,
      );
      cards.add(_card(i, rect, 1, neighbourOpacity, settled));
    }
    cards.add(_card(_selected, r, t, 1, settled));

    Widget stage = Stack(children: cards);

    // Soft blur while the page is in flight, as in the reference.
    final moving = _pinching || _springing;
    final sigma = moving ? math.sin(math.pi * tc) * 3.2 : 0.0;
    if (sigma > 0.3) {
      stage = ImageFiltered(
        imageFilter: ImageFilter.blur(sigmaX: sigma, sigmaY: sigma),
        child: stage,
      );
    }

    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: tc > 0.45 ? SystemUiOverlayStyle.light : SystemUiOverlayStyle.dark,
      child: stage,
    );
  }

  Widget _card(int i, Rect rect, double t, double opacity, bool settled) {
    // Keyed at the Stack's direct child, with a fixed subtree shape, so a
    // card keeps its state (and press animation) when the order changes.
    return Positioned.fromRect(
      key: PinchPagesKeys.card(i),
      rect: rect,
      child: Opacity(
        opacity: opacity,
        child: DeckCard(
          spec: pinchPages[i],
          t: t,
          sx: _sx,
          sy: _sy,
          drift: _drift,
          intro: i == pinchStartPage ? _intro.value : 1,
          interactive: settled,
          onOpen: () => _open(i),
        ),
      ),
    );
  }
}
