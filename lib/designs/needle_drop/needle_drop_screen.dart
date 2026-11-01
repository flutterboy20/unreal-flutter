import 'dart:async';
import 'dart:math' as math;
import 'dart:ui' show lerpDouble;

import 'package:flutter/material.dart';
import 'package:flutter/physics.dart';
import 'package:flutter/scheduler.dart';
import 'package:flutter/services.dart';
import 'package:flutter_animate/flutter_animate.dart';

import '../../core/motion/motion.dart';
import 'albums.dart';
import 'layout.dart';
import 'motion.dart';
import 'showcase.dart';
import 'theme.dart';
import 'widgets/continue_button.dart';
import 'widgets/crate.dart';
import 'widgets/onboarding_copy.dart';
import 'widgets/sleeve_art.dart';
import 'widgets/sleeve_spine.dart';
import 'widgets/tonearm.dart';
import 'widgets/vinyl.dart';

enum _Step { crate, cover, turntable, playing }

/// Vinyl onboarding: pick a sleeve from the crate, watch it give up its
/// record, then drag the tonearm onto the vinyl to start the music.
class NeedleDropScreen extends StatefulWidget {
  const NeedleDropScreen({super.key});

  @override
  State<NeedleDropScreen> createState() => _NeedleDropScreenState();
}

class _NeedleDropScreenState extends State<NeedleDropScreen> with TickerProviderStateMixin {
  /// Arm angle with the stylus on the lead-in groove, measured on the design.
  static const _playAngle = 0.43;

  _Step _step = _Step.crate;
  int? _selected;
  double _selectedD = 0;
  int _run = 0;

  late final _flow = AnimationController(vsync: this, duration: NeedleDropMotion.flow)..addListener(_onFlow);
  late final _crateExit = CurvedAnimation(parent: _flow, curve: NeedleDropMotion.crateExit);
  late final _flip = CurvedAnimation(parent: _flow, curve: NeedleDropMotion.flip);
  late final _sleeveOut = CurvedAnimation(parent: _flow, curve: NeedleDropMotion.sleeveOut);
  late final _vinylOut = CurvedAnimation(parent: _flow, curve: NeedleDropMotion.vinylOut);
  late final _vinylGrow = CurvedAnimation(parent: _flow, curve: NeedleDropMotion.vinylGrow);
  late final _armIn = CurvedAnimation(parent: _flow, curve: NeedleDropMotion.armIn);

  late final _arm = AnimationController.unbounded(vsync: this);
  late final _drop = AnimationController(vsync: this, duration: NeedleDropMotion.drop);
  late final _hint = AnimationController(vsync: this, duration: NeedleDropMotion.hintLoop);
  late final _glow = AnimationController(vsync: this, duration: NeedleDropMotion.glowBreath);

  final _spin = ValueNotifier<double>(0);
  late final Ticker _spinTicker = createTicker(_onSpin);
  Duration _lastSpin = Duration.zero;

  final _stackKey = GlobalKey();
  Timer? _hintTimer;
  bool _hintOn = false;

  @override
  void dispose() {
    _hintTimer?.cancel();
    for (final c in [_crateExit, _flip, _sleeveOut, _vinylOut, _vinylGrow, _armIn]) {
      c.dispose();
    }
    _flow.dispose();
    _arm.dispose();
    _drop.dispose();
    _hint.dispose();
    _glow.dispose();
    _spinTicker.dispose();
    _spin.dispose();
    super.dispose();
  }

  // Step 1 → 2

  void _select(int index, double d) {
    setState(() {
      _selected = index;
      _selectedD = d;
      _step = _Step.cover;
    });
    _flow.forward(from: 0);
  }

  void _onFlow() {
    if (_step == _Step.cover && _flow.value >= 0.82) {
      setState(() => _step = _Step.turntable);
      _scheduleHint();
    }
  }

  // Step 3: tonearm

  void _scheduleHint() {
    _hintTimer?.cancel();
    _hintTimer = Timer(NeedleDropMotion.hintDelay, () {
      if (!mounted || _step != _Step.turntable) return;
      setState(() => _hintOn = true);
      _hint.repeat();
    });
  }

  void _hideHint() {
    _hintTimer?.cancel();
    if (_hintOn) setState(() => _hintOn = false);
    _hint.stop();
  }

  void _armStart(DragStartDetails _) {
    if (_step != _Step.turntable) return;
    _hideHint();
    _arm.stop();
    HapticFeedback.selectionClick();
  }

  void _armUpdate(DragUpdateDetails e) {
    if (_step != _Step.turntable) return;
    final box = _stackKey.currentContext?.findRenderObject() as RenderBox?;
    if (box == null) return;
    final l = NeedleLayout(box.size);
    final v = box.globalToLocal(e.globalPosition) - l.pivot;
    _arm.value = math.atan2(-v.dx, v.dy).clamp(-0.06, _playAngle + 0.08);
  }

  void _armEnd(DragEndDetails _) {
    if (_step != _Step.turntable) return;
    if (_arm.value > _playAngle * 0.45) {
      _arm.animateWith(SpringSimulation(NeedleDropMotion.armSpring, _arm.value, _playAngle, 0));
      Future<void>.delayed(const Duration(milliseconds: 200), _needleDown);
    } else {
      _arm.animateWith(SpringSimulation(NeedleDropMotion.armSpring, _arm.value, 0, 0));
      _scheduleHint();
    }
  }

  void _needleDown() {
    if (!mounted || _step != _Step.turntable) return;
    HapticFeedback.mediumImpact();
    setState(() => _step = _Step.playing);
    _drop.forward(from: 0);
    _glow.repeat(reverse: true);
    _lastSpin = Duration.zero;
    _spinTicker.start();
  }

  void _onSpin(Duration elapsed) {
    final dt = (elapsed - _lastSpin).inMicroseconds / 1e6;
    _lastSpin = elapsed;
    final up = (elapsed.inMicroseconds / NeedleDropMotion.spinUp.inMicroseconds).clamp(0.0, 1.0);
    final speed = NeedleDropMotion.rpm / 60 * 2 * math.pi * Curves.easeInQuad.transform(up);
    _spin.value = (_spin.value + speed * dt) % (2 * math.pi);
  }

  void _reset() {
    _hideHint();
    _flow.reset();
    _arm.value = 0;
    _drop.reset();
    _glow.reset();
    _spinTicker.stop();
    _spin.value = 0;
    setState(() {
      _step = _Step.crate;
      _selected = null;
      _run++;
    });
  }

  String? get _copy => switch (_step) {
    _Step.crate => 'Your music, reimagined as records. Pick an album to start.',
    _Step.cover => null,
    _Step.turntable => 'Gently place the stylus on the vinyl to start the music.',
    _Step.playing => 'A fresh way to browse, play, and enjoy your music—all in Needle Drop',
  };

  @override
  Widget build(BuildContext context) {
    final pad = MediaQuery.paddingOf(context);
    final bottom = math.max(pad.bottom, 16.0) + 24;
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle.light,
      child: Material(
        color: NeedleDropColors.background,
        child: LayoutBuilder(
          builder: (context, c) {
            final l = NeedleLayout(c.biggest);
            final album = _selected == null ? null : albums[_selected!];
            return Stack(
              key: _stackKey,
              fit: StackFit.expand,
              children: [
                const DecoratedBox(
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      begin: Alignment.topCenter,
                      end: Alignment.bottomCenter,
                      colors: [NeedleDropColors.background, NeedleDropColors.backgroundDeep],
                    ),
                  ),
                ),
                if (album != null) _recordGlow(l, album),
                if (_step == _Step.crate || _step == _Step.cover)
                  Crate(
                    key: ValueKey(_run),
                    layout: l,
                    exit: _crateExit,
                    selected: _selected,
                    onSelect: _select,
                  ),
                if (album != null) _flight(l, album),
                if (album != null) ..._arm3(l),
                Positioned(
                  top: math.max(pad.top, 54.0) + 30,
                  right: 20,
                  child: GestureDetector(
                    key: NeedleDropKeys.skip,
                    behavior: HitTestBehavior.opaque,
                    onTap: _reset,
                    child: Padding(
                      padding: const EdgeInsets.all(4),
                      child: Text('Skip', style: NeedleDropText.skip),
                    ),
                  ),
                ),
                Positioned(
                  left: NeedleDropSpace.gutter,
                  right: NeedleDropSpace.gutter,
                  bottom: bottom,
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      IgnorePointer(child: OnboardingCopy(text: _copy)),
                      AnimatedSize(
                        duration: NeedleDropMotion.copySwap,
                        curve: Motion.standard,
                        alignment: Alignment.topCenter,
                        child: _step == _Step.playing
                            ? Padding(
                                padding: const EdgeInsets.only(top: 20),
                                child: ContinueButton(onTap: _reset)
                                    .animate(delay: 250.ms)
                                    .fadeIn(duration: 450.ms)
                                    .slideY(begin: 0.6, curve: NeedleDropMotion.enterCurve),
                              )
                            : const SizedBox(height: 20, width: double.infinity),
                      ),
                    ],
                  ),
                ),
              ],
            );
          },
        ),
      ),
    );
  }

  /// The picked sleeve flipping up to face the viewer, then sliding away to
  /// reveal its record, which grows into the turntable.
  Widget _flight(NeedleLayout l, Album album) {
    return AnimatedBuilder(
      animation: _flow,
      builder: (context, _) {
        final children = <Widget>[];
        final t = _flow.value;
        final settled = _step == _Step.turntable || _step == _Step.playing;

        // Record.
        if (t >= NeedleDropMotion.vinylOut.begin || settled) {
          final out = settled ? 1.0 : _vinylOut.value;
          final grow = settled ? 1.0 : _vinylGrow.value;
          final small = lerpDouble(l.vinylSmall * 0.9, l.vinylSmall, out)!;
          final d = lerpDouble(small, l.vinylBig, grow)!;
          final peek = Offset(math.sin(math.pi * out) * l.w * 0.16, 0);
          final center = Offset.lerp(
            Offset.lerp(l.coverCenter, l.vinylSmallCenter, out)! + peek,
            l.vinylBigCenter,
            grow,
          )!;
          children.add(
            Positioned.fromRect(
              rect: Rect.fromCenter(center: center, width: d, height: d),
              child: Vinyl(album: album, spin: _spin),
            ),
          );
        }

        // Sleeve.
        if (!settled && _sleeveOut.value < 1) {
          final above = _selectedD <= 0;
          final f = _flip.value;
          final width = lerpDouble(l.cardWidth, l.coverSize, f)!;
          final spineY = l.spineY(_selectedD);
          final half = NeedleDropSpace.spine / 2;
          final start = above ? spineY - half : spineY + half;
          final end = above
              ? l.coverCenter.dy - l.coverSize / 2 - NeedleDropSpace.spine
              : l.coverCenter.dy + l.coverSize / 2 + NeedleDropSpace.spine;
          final anchor = lerpDouble(start, end, f)!;
          final a0 = l.faceAngle(_selectedD);
          final angle = lerpDouble(above ? a0 : -a0, 0, f)!;
          final arc = math.sin(math.pi * f.clamp(0.0, 1.0));
          final s = _sleeveOut.value;

          final face = Transform(
            alignment: above ? Alignment.topCenter : Alignment.bottomCenter,
            transform: Matrix4.identity()
              ..setEntry(3, 2, NeedleLayout.perspective + 0.0009 * arc)
              ..rotateX(angle)
              ..rotateY(0.14 * arc),
            child: SizedBox.square(
              dimension: width,
              child: DecoratedBox(
                position: DecorationPosition.foreground,
                decoration: BoxDecoration(
                  border: Border.all(color: const Color(0x14FFFFFF), width: 0.8),
                ),
                child: SleeveArt(album: album),
              ),
            ),
          );
          final spine = Opacity(
            opacity: (1 - f / 0.35).clamp(0.0, 1.0),
            child: SizedBox(width: width, child: SleeveSpine(album: album)),
          );
          children.add(
            Positioned(
              left: (l.w - width) / 2 - s * l.w * 1.05,
              top: above ? anchor : anchor - width - NeedleDropSpace.spine,
              width: width,
              child: Transform.rotate(
                angle: -0.08 * s,
                child: Opacity(
                  opacity: 1 - s * 0.4,
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: above ? [spine, face] : [face, spine],
                  ),
                ),
              ),
            ),
          );
        }
        return Stack(fit: StackFit.expand, children: children);
      },
    );
  }

  /// Tonearm, its drag handle and the idle hint.
  List<Widget> _arm3(NeedleLayout l) {
    return [
      AnimatedBuilder(
        animation: _armIn,
        builder: (context, child) {
          final v = _step == _Step.turntable || _step == _Step.playing ? 1.0 : _armIn.value;
          return Opacity(
            opacity: v,
            child: Transform.translate(offset: Offset((1 - v) * 36 * l.u, 0), child: child),
          );
        },
        child: Tonearm(layout: l, angle: _arm, drop: _drop),
      ),
      if (_hintOn) DropHint(layout: l, t: _hint, playAngle: _playAngle).animate().fadeIn(duration: 300.ms),
      if (_step == _Step.turntable)
        AnimatedBuilder(
          animation: _arm,
          builder: (context, _) {
            final tip = l.armTip(_arm.value);
            return Positioned.fromRect(
              rect: Rect.fromCenter(center: tip - Offset(0, 24 * l.u), width: 76 * l.u, height: 96 * l.u),
              child: GestureDetector(
                key: NeedleDropKeys.armHead,
                behavior: HitTestBehavior.opaque,
                onPanStart: _armStart,
                onPanUpdate: _armUpdate,
                onPanEnd: _armEnd,
              ),
            );
          },
        ),
    ];
  }

  /// Cover-tinted light that breathes behind the record while it plays.
  Widget _recordGlow(NeedleLayout l, Album album) {
    final color = glowOf(album);
    return Positioned.fromRect(
      rect: Rect.fromCircle(center: l.vinylBigCenter, radius: l.vinylBig * 0.78),
      child: IgnorePointer(
        child: AnimatedBuilder(
          animation: Listenable.merge([_glow, _drop]),
          builder: (context, _) {
            final k = Curves.easeOut.transform(_drop.value) * (0.7 + 0.3 * Curves.easeInOut.transform(_glow.value));
            if (k <= 0) return const SizedBox.shrink();
            return DecoratedBox(
              decoration: BoxDecoration(
                gradient: RadialGradient(
                  colors: [color.withValues(alpha: 0.42 * k), color.withValues(alpha: 0)],
                ),
              ),
            );
          },
        ),
      ),
    );
  }
}
