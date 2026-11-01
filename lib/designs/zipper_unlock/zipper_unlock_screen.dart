import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/physics.dart';
import 'package:flutter/services.dart';

import 'motion.dart';
import 'showcase.dart';
import 'theme.dart';
import 'widgets/fabric.dart';
import 'widgets/hello_text.dart';
import 'widgets/swatch_fan.dart';
import 'widgets/zipper_painter.dart';

enum _Phase { locked, opening, open, closing }

/// Lock screen sewn shut with a zipper. Drag the pull down to unzip the
/// fabric, then pick another fabric to zip the screen back up in it.
class ZipperUnlockScreen extends StatefulWidget {
  const ZipperUnlockScreen({super.key});

  @override
  State<ZipperUnlockScreen> createState() => _ZipperUnlockScreenState();
}

class _ZipperUnlockScreenState extends State<ZipperUnlockScreen> with TickerProviderStateMixin {
  late final _pull = AnimationController.unbounded(vsync: this);
  late final _fall = AnimationController(
    vsync: this,
    duration: ZipperUnlockMotion.fall,
    reverseDuration: ZipperUnlockMotion.arrive,
  );
  late final _fallCurve = CurvedAnimation(
    parent: _fall,
    curve: ZipperUnlockMotion.fallCurve,
    reverseCurve: ZipperUnlockMotion.arriveCurve.flipped,
  );
  late final _hint = AnimationController(vsync: this, duration: ZipperUnlockMotion.hint);
  late final _swing = AnimationController.unbounded(vsync: this);
  late final _hello = AnimationController(vsync: this, duration: ZipperUnlockMotion.hello);
  late final _fan = AnimationController(vsync: this, duration: ZipperUnlockMotion.fan);
  final _textures = FabricTextures();

  var _phase = _Phase.locked;
  var _fabric = Fabric.denim;
  Fabric? _picked;
  var _touched = false;
  var _size = Size.zero;

  /// The drag box sits around the slider; the tab's pivot inside it.
  static const _box = Size(96, 120);
  static const _boxAbove = 30.0;
  static const _tabPivot = Offset(48, _boxAbove + 4);

  double get _track =>_size.height - ZipperUnlockSpace.pullBottom - ZipperUnlockSpace.pullTop;

  @override
  void initState() {
    super.initState();
    _hint.repeat();
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _textures.load(createLocalImageConfiguration(context));
    if (MediaQuery.disableAnimationsOf(context)) _hint.stop();
  }

  @override
  void dispose() {
    _fallCurve.dispose();
    for (final c in [_pull, _fall, _hint, _swing, _hello, _fan]) {
      c.dispose();
    }
    _textures.dispose();
    super.dispose();
  }

  void _onPanStart(DragStartDetails _) {
    if (_phase != _Phase.locked) return;
    if (!_touched) {
      _hint.stop();
      setState(() => _touched = true);
    }
    _pull.stop();
    _swing.stop();
    HapticFeedback.selectionClick();
  }

  void _onPanUpdate(DragUpdateDetails d) {
    if (_phase != _Phase.locked) return;
    _pull.value = (_pull.value.clamp(0.0, 1.0) + d.delta.dy / _track).clamp(0.0, 1.0);

    // The tab points at the finger holding it.
    final rel = d.localPosition - _tabPivot;
    final target = (-math.atan2(rel.dx, math.max(rel.dy, 36.0))).clamp(-0.7, 0.7);
    _swing.value += (target - _swing.value) * 0.35;
  }

  void _onPanEnd(DragEndDetails d) {
    if (_phase != _Phase.locked) return;
    final v = d.velocity.pixelsPerSecond;
    _swing.animateWith(SpringSimulation(ZipperUnlockMotion.swing, _swing.value, 0, -v.dx * 0.004));
    final p = _pull.value;
    final fling = v.dy / _track;
    if (p > ZipperUnlockMotion.commit || (fling > ZipperUnlockMotion.flingVelocity && p > 0.25)) {
      _unzip();
    } else {
      _pull.animateWith(SpringSimulation(ZipperUnlockMotion.snapBack, p, 0, fling));
    }
  }

  Future<void> _unzip() async {
    setState(() => _phase = _Phase.opening);
    final rest = ZipperUnlockMotion.finish * (1 - _pull.value).clamp(0.3, 1.0);
    await _pull.animateTo(1, duration: rest, curve: ZipperUnlockMotion.finishCurve);
    if (!mounted) return;
    HapticFeedback.mediumImpact();
    _fall.forward(from: 0);
    await Future<void>.delayed(const Duration(milliseconds: 160));
    if (!mounted) return;
    _hello.forward(from: 0);
    await Future<void>.delayed(ZipperUnlockMotion.fanDelay);
    if (!mounted) return;
    _fan.forward(from: 0);
    await _fall.forward();
    if (!mounted) return;
    setState(() => _phase = _Phase.open);
  }

  Future<void> _pick(Fabric fabric) async {
    if (_phase != _Phase.open) return;
    setState(() {
      _phase = _Phase.closing;
      _picked = fabric;
    });
    await Future<void>.delayed(ZipperUnlockMotion.spread);
    if (!mounted) return;
    setState(() => _fabric = fabric);
    _pull.value = 1;
    await _fall.reverse(from: 1);
    if (!mounted) return;
    HapticFeedback.lightImpact();
    await _pull.animateTo(0, duration: ZipperUnlockMotion.zipUp, curve: ZipperUnlockMotion.zipUpCurve);
    if (!mounted) return;
    HapticFeedback.mediumImpact();
    _hello.value = 0;
    _fan.value = 0;
    setState(() {
      _phase = _Phase.locked;
      _picked = null;
    });
  }

  @override
  Widget build(BuildContext context) {
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle.light,
      child: Scaffold(
        backgroundColor: ZipperUnlockColors.background,
        body: LayoutBuilder(
          builder: (context, constraints) {
            _size = constraints.biggest;
            return Stack(
              fit: StackFit.expand,
              children: [
                const DecoratedBox(
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      begin: Alignment.topCenter,
                      end: Alignment.bottomCenter,
                      colors: ZipperUnlockColors.reveal,
                      stops: ZipperUnlockColors.revealStops,
                    ),
                  ),
                ),
                Align(
                  alignment: const Alignment(0, -0.02),
                  child: RepaintBoundary(child: HelloText(animation: _hello)),
                ),
                Positioned(
                  left: 0,
                  right: 0,
                  bottom: -ZipperUnlockSpace.cardSink,
                  height: ZipperUnlockSpace.cardHeight + 60,
                  child: IgnorePointer(
                    ignoring: _phase != _Phase.open,
                    child: SwatchFan(animation: _fan, picked: _picked, onPick: _pick),
                  ),
                ),
                IgnorePointer(
                  child: RepaintBoundary(
                    child: CustomPaint(
                      painter: ZipperPainter(
                        pull: _pull,
                        fall: _fallCurve,
                        hint: _hint,
                        swing: _swing,
                        textures: _textures,
                        fabric: _fabric,
                        hintOn: !_touched && _phase == _Phase.locked,
                      ),
                    ),
                  ),
                ),
                AnimatedBuilder(
                  animation: _pull,
                  builder: (context, child) {
                    final y = sliderY(_pull.value.clamp(0.0, 1.0), _size);
                    return Positioned(
                      left: _size.width / 2 - _box.width / 2,
                      top: y - _boxAbove,
                      width: _box.width,
                      height: _box.height,
                      child: child!,
                    );
                  },
                  child: IgnorePointer(
                    ignoring: _phase != _Phase.locked,
                    child: GestureDetector(
                      key: ZipperUnlockKeys.pull,
                      behavior: HitTestBehavior.opaque,
                      onPanStart: _onPanStart,
                      onPanUpdate: _onPanUpdate,
                      onPanEnd: _onPanEnd,
                      onPanCancel: () => _onPanEnd(DragEndDetails()),
                    ),
                  ),
                ),
              ],
            );
          },
        ),
      ),
    );
  }
}
