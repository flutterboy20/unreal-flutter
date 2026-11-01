import 'dart:math' as math;
import 'dart:ui' show lerpDouble;

import 'package:flutter/physics.dart';
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';

import '../albums.dart';
import '../layout.dart';
import '../motion.dart';
import '../showcase.dart';
import '../theme.dart';
import 'sleeve_art.dart';
import 'sleeve_spine.dart';

/// Step 1: the scrollable crate of sleeves. Each sleeve is tilted by its
/// distance from the centre, where one sits edge-on. Fast scrolling opens
/// the tilt a little; letting go settles a sleeve back onto the centre.
class Crate extends StatefulWidget {
  const Crate({
    super.key,
    required this.layout,
    required this.exit,
    required this.selected,
    required this.onSelect,
  });

  final NeedleLayout layout;

  /// 0 → 1 while the other sleeves clear away after a pick.
  final Animation<double> exit;
  final int? selected;

  /// Called with the album index and its slot offset from the centre.
  final void Function(int index, double d) onSelect;

  @override
  State<Crate> createState() => _CrateState();
}

class _CrateState extends State<Crate> with TickerProviderStateMixin {
  late final _pos = AnimationController.unbounded(vsync: this, value: startAlbum.toDouble())
    ..addListener(_tick);
  late final _enter = AnimationController(vsync: this, duration: NeedleDropMotion.enter)..forward();
  late final _enterCurve = CurvedAnimation(parent: _enter, curve: NeedleDropMotion.enterCurve);

  int _lastTick = startAlbum;
  int? _pressed;
  double _dragSpread = 0;
  Duration? _lastDragTime;

  static final double _max = albums.length - 1.0;

  @override
  void dispose() {
    _pos.dispose();
    _enterCurve.dispose();
    _enter.dispose();
    super.dispose();
  }

  void _tick() {
    final r = _pos.value.round();
    if (r != _lastTick && r >= 0 && r <= _max) {
      _lastTick = r;
      HapticFeedback.selectionClick();
    }
  }

  bool get _locked => widget.selected != null;

  void _dragStart(DragStartDetails _) {
    _pos.stop();
    _lastDragTime = null;
  }

  void _dragUpdate(DragUpdateDetails e) {
    final pitch = widget.layout.pitch;
    var delta = -e.delta.dy / pitch;
    final v = _pos.value;
    if (v < 0 || v > _max) delta *= 0.35; // rubber band past the ends
    final t = e.sourceTimeStamp;
    if (t != null && _lastDragTime != null) {
      final dt = (t - _lastDragTime!).inMicroseconds / 1e6;
      if (dt > 0) {
        final speed = (delta / dt).abs();
        _dragSpread = lerpDouble(_dragSpread, (speed / 14).clamp(0.0, 1.0), 0.3)!;
      }
    }
    _lastDragTime = t;
    _pos.value = v + delta;
  }

  void _dragEnd(DragEndDetails e) {
    _dragSpread = 0;
    final velocity = -(e.primaryVelocity ?? 0) / widget.layout.pitch;
    final target = (_pos.value + velocity * 0.32).roundToDouble().clamp(0.0, _max);
    _pos.animateWith(SpringSimulation(NeedleDropMotion.crateSpring, _pos.value, target, velocity));
  }

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      key: NeedleDropKeys.crate,
      behavior: HitTestBehavior.opaque,
      onVerticalDragStart: _locked ? null : _dragStart,
      onVerticalDragUpdate: _locked ? null : _dragUpdate,
      onVerticalDragEnd: _locked ? null : _dragEnd,
      child: AnimatedBuilder(
        animation: Listenable.merge([_pos, _enterCurve, widget.exit]),
        builder: (context, _) => _build(),
      ),
    );
  }

  Widget _build() {
    final l = widget.layout;
    final pos = _pos.value;
    final enterT = _enterCurve.value;
    final exitT = widget.exit.value;
    final spread = math.max(_dragSpread, (_pos.velocity.abs() / 14).clamp(0.0, 1.0));

    final slots = <(int, double)>[];
    for (var i = (pos - 6).floor(); i <= (pos + 6).ceil(); i++) {
      if (i < 0 || i >= albums.length) continue;
      final d = i - pos;
      if (d < -5.3 || d > 5.2) continue;
      slots.add((i, d));
    }
    // Sleeves nearest the centre paint last, over the ones further out.
    slots.sort((a, b) => b.$2.abs().compareTo(a.$2.abs()));

    final glowAlbum = albums[(pos.round() + 4).clamp(0, albums.length - 1)];

    return Stack(
      clipBehavior: Clip.none,
      children: [
        for (final (i, d) in slots) _card(l, i, d, spread, enterT, exitT),
        // Bottom of the crate sinks into the background behind the copy.
        Positioned(
          left: 0,
          right: 0,
          top: l.h * 0.66,
          bottom: 0,
          child: IgnorePointer(
            child: DecoratedBox(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: [
                    NeedleDropColors.background.withValues(alpha: 0),
                    NeedleDropColors.background.withValues(alpha: 0.6),
                    NeedleDropColors.background.withValues(alpha: 0.88),
                    NeedleDropColors.backgroundDeep.withValues(alpha: 0.92),
                  ],
                  stops: const [0, 0.3, 0.6, 1],
                ),
              ),
            ),
          ),
        ),
        Positioned(
          left: -l.w * 0.15,
          right: -l.w * 0.15,
          bottom: -l.h * 0.09,
          height: l.h * 0.26,
          child: IgnorePointer(
            child: Opacity(
              opacity: (enterT * (1 - exitT)).clamp(0.0, 1.0),
              child: TweenAnimationBuilder<Color?>(
                tween: ColorTween(end: glowOf(glowAlbum)),
                duration: const Duration(milliseconds: 500),
                builder: (context, c, _) => DecoratedBox(
                  decoration: BoxDecoration(
                    gradient: RadialGradient(
                      radius: 0.5,
                      colors: [c!.withValues(alpha: 0.75), c.withValues(alpha: 0)],
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }

  Widget _card(NeedleLayout l, int i, double d, double spread, double enterT, double exitT) {
    final album = albums[i];
    final above = d <= 0;
    final pressed = _pressed == i;
    var angle = l.faceAngle(d, spread: spread);
    if (pressed) angle = math.max(angle - 0.14, 0.0);

    final width = l.cardWidth * lerpDouble(0.86, 1, enterT)!;
    var y = l.spineY(d, pitchScale: lerpDouble(0.5, 1, enterT)!) + (1 - enterT) * 50;

    var opacity = enterT;
    if (d < -4.3) opacity *= (1 - (-4.3 - d) / 0.5).clamp(0.0, 1.0);
    if (d > 3.8) opacity *= (1 - (d - 3.8) / 1.4).clamp(0.0, 1.0);

    final selected = widget.selected;
    if (selected != null) {
      if (i == selected) {
        opacity = 0; // the screen flies its own copy of this sleeve
      } else {
        y += (i < selected ? -1 : 1) * exitT * l.h * 0.5;
        opacity *= 1 - exitT;
      }
    }

    final face = Transform(
      alignment: above ? Alignment.topCenter : Alignment.bottomCenter,
      transform: Matrix4.identity()
        ..setEntry(3, 2, NeedleLayout.perspective)
        ..rotateX(above ? angle : -angle),
      child: KeyedSubtree(
        key: NeedleDropKeys.face(i),
        child: SizedBox.square(
          dimension: width,
          child: Stack(
            fit: StackFit.expand,
            children: [
              SleeveArt(album: album),
              AnimatedContainer(
                duration: Duration(milliseconds: pressed ? 90 : 260),
                color: Color.fromRGBO(255, 255, 255, pressed ? 0.14 : 0),
              ),
            ],
          ),
        ),
      ),
    );
    final spine = SleeveSpine(album: album);
    final top = above ? y - NeedleDropSpace.spine / 2 : y + NeedleDropSpace.spine / 2 - NeedleDropSpace.spine - width;

    return Positioned(
      key: ValueKey(i),
      left: (l.w - width) / 2,
      top: top,
      width: width,
      child: Opacity(
        opacity: opacity.clamp(0.0, 1.0),
        child: GestureDetector(
          onTapDown: _locked ? null : (_) => setState(() => _pressed = i),
          onTapCancel: () => setState(() => _pressed = null),
          onTap: _locked
              ? null
              : () {
                  HapticFeedback.lightImpact();
                  setState(() => _pressed = null);
                  widget.onSelect(i, d);
                },
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: above ? [spine, face] : [face, spine],
          ),
        ),
      ),
    );
  }
}
