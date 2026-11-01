import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/scheduler.dart';
import 'package:flutter/services.dart';
import 'package:sensors_plus/sensors_plus.dart';

import 'motion.dart';
import 'showcase.dart';
import 'theme.dart';
import 'widgets/burger_button.dart';
import 'widgets/character_painter.dart';
import 'widgets/headline.dart';
import 'widgets/rig.dart';

/// Tilt the phone and he turns to look at you. A finger (or cursor) does the
/// same where there is no accelerometer. Leave him alone and he dozes off.
class LookAtMeScreen extends StatefulWidget {
  const LookAtMeScreen({super.key});

  @override
  State<LookAtMeScreen> createState() => _LookAtMeScreenState();
}

class _LookAtMeScreenState extends State<LookAtMeScreen> with SingleTickerProviderStateMixin {
  final _rig = LookRig();
  late final Ticker _ticker = createTicker(_onTick);
  StreamSubscription<AccelerometerEvent>? _accel;
  final _random = math.Random();

  final _turn = RigSpring(LookAtMeMotion.followStiffness, LookAtMeMotion.followDamping);
  final _pitch = RigSpring(LookAtMeMotion.followStiffness, LookAtMeMotion.followDamping);
  final _cap = RigSpring(LookAtMeMotion.capStiffness, LookAtMeMotion.capDamping, -70);

  Duration _last = Duration.zero;
  double _now = 0;

  // Tilt targets, low-passed. Null until the first reading arrives.
  double? _tiltTurn;
  double _tiltPitch = 0;
  double? _restLean;
  double _anchorTurn = 0;
  double _anchorPitch = 0;

  // Finger or cursor, in global coordinates.
  Offset? _touch;
  Offset? _hover;
  Rect _stage = Rect.zero;

  double _lastActive = 0;
  double _nextBlink = 1.6;
  double _blinkAt = -1;
  bool _doubleBlink = false;
  bool _maxed = false;
  bool _reducedMotion = false;

  @override
  void initState() {
    super.initState();
    _ticker.start();
    try {
      _accel = accelerometerEventStream(samplingPeriod: SensorInterval.gameInterval).listen(
        _onAccel,
        onError: (Object _) {},
        cancelOnError: true,
      );
    } catch (_) {
      // No accelerometer here; finger and cursor still drive him.
    }
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _reducedMotion = MediaQuery.disableAnimationsOf(context);
  }

  @override
  void dispose() {
    _accel?.cancel();
    _ticker.dispose();
    _rig.dispose();
    super.dispose();
  }

  void _onAccel(AccelerometerEvent e) {
    final g = math.sqrt(e.x * e.x + e.y * e.y + e.z * e.z);
    if (g < 1) return;
    const deg = 180 / math.pi;
    // Roll out of the screen's vertical plane, and how far back it leans.
    final roll = math.asin((e.x / g).clamp(-1.0, 1.0)) * deg;
    final lean = math.atan2(e.z, e.y) * deg;
    final rest = _restLean = _restLean == null ? lean : _restLean! + (lean - _restLean!) * 0.004;
    final turn = (LookAtMeMotion.tiltSign * roll / LookAtMeMotion.tiltRange).clamp(-1.0, 1.0);
    final pitch = ((lean - rest) / LookAtMeMotion.nodRange).clamp(-1.0, 1.0);
    _tiltTurn = _tiltTurn == null ? turn : _tiltTurn! + (turn - _tiltTurn!) * 0.25;
    _tiltPitch += (pitch - _tiltPitch) * 0.25;
  }

  void _onTick(Duration elapsed) {
    final dt = ((elapsed - _last).inMicroseconds / 1e6).clamp(0.0, 1 / 20);
    _last = elapsed;
    _now += dt;
    final r = _rig;

    // Entrance: trace the strokes, fade the fills, drop the cap.
    final intro = _reducedMotion ? 2.0 : _now / 1.4;
    r.trace = Curves.easeInOutCubic.transform(_progress(intro, LookAtMeMotion.traceStart, LookAtMeMotion.traceEnd));
    r.fill = Curves.easeOut.transform(_progress(intro, LookAtMeMotion.fillStart, LookAtMeMotion.fillEnd));
    if (intro >= LookAtMeMotion.capDrop) _cap.target = 0;

    // Where to look: finger, then cursor, then tilt, else straight ahead.
    var turn = 0.0;
    var pitch = 0.0;
    final point = _touch ?? _hover;
    if (point != null && !_stage.isEmpty) {
      final head = _stage.topLeft + Offset(_stage.width / 2, _stage.height * 0.39);
      turn = ((point.dx - head.dx) / (_stage.width * 0.42)).clamp(-1.0, 1.0);
      pitch = ((point.dy - head.dy) / (_stage.height * 0.45)).clamp(-1.0, 1.0);
    } else if (_tiltTurn != null) {
      turn = _tiltTurn!;
      pitch = _tiltPitch;
    }

    // Anything bigger than hand jitter counts as attention.
    if (_touch != null || (turn - _anchorTurn).abs() > 0.12 || (pitch - _anchorPitch).abs() > 0.25) {
      _anchorTurn = turn;
      _anchorPitch = pitch;
      _wake();
    }
    final sleepy = intro > 1 && _now - _lastActive > LookAtMeMotion.idleBeforeSleep && !_reducedMotion;
    r.sleep = sleepy ? math.min(1, r.sleep + dt * 0.9) : math.max(0, r.sleep - dt * 6);
    r.snore = r.sleep > 0 ? r.snore + dt : 0;

    _turn.target = turn * (1 - r.sleep);
    _pitch.target = pitch + (0.7 - pitch) * r.sleep;
    _turn.step(dt);
    _pitch.step(dt);
    _cap.step(dt);
    r.turn = _turn.x.clamp(-1.0, 1.0);
    r.pitch = _pitch.x.clamp(-1.0, 1.0);
    r.capLift = _cap.x;
    r.pop = math.max(0, r.pop - dt * 2.2);

    // A tick when he hits full turn, re-armed once he comes back.
    final maxed = r.turn.abs() > 0.95;
    if (maxed && !_maxed) HapticFeedback.selectionClick();
    if (maxed || r.turn.abs() < 0.8) _maxed = maxed;

    r.eyeOpen = math.min(_blink(), 1 - r.sleep);
    r.tick();
  }

  void _wake() {
    if (_rig.sleep > 0.5) {
      _rig.pop = 1;
      _cap.v = -420;
      HapticFeedback.lightImpact();
    }
    _lastActive = _now;
  }

  /// Eye openness from the blink schedule: every 2.5–5 s, sometimes twice.
  double _blink() {
    if (_now >= _nextBlink) {
      _blinkAt = _now;
      _doubleBlink = _random.nextDouble() < 0.25;
      _nextBlink = _now + 2.5 + _random.nextDouble() * 2.5;
    }
    final since = _now - _blinkAt;
    const b = LookAtMeMotion.blink;
    if (since < b) return 1 - math.sin(math.pi * since / b);
    if (_doubleBlink && since > b * 1.6 && since < b * 2.6) {
      return 1 - math.sin(math.pi * (since - b * 1.6) / b);
    }
    return 1;
  }

  static double _progress(double t, double from, double to) => ((t - from) / (to - from)).clamp(0.0, 1.0);

  @override
  Widget build(BuildContext context) {
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle.dark,
      child: Scaffold(
        backgroundColor: LookAtMeColors.background,
        body: Listener(
          behavior: HitTestBehavior.translucent,
          onPointerDown: (e) => _touch = e.position,
          onPointerMove: (e) => _touch = e.position,
          onPointerUp: (_) => _touch = null,
          onPointerCancel: (_) => _touch = null,
          child: MouseRegion(
            onHover: (e) => _hover = e.position,
            onExit: (_) => _hover = null,
            child: SafeArea(child: LayoutBuilder(builder: _layout)),
          ),
        ),
      ),
    );
  }

  Widget _layout(BuildContext context, BoxConstraints box) {
    const frame = LookAtMeSpace.frameWidth;
    const tall = LookAtMeSpace.characterHeight + LookAtMeSpace.characterBottom;
    final scale = math.min(box.maxWidth / frame, (box.maxHeight - 190) / tall);
    final size = Size(frame * scale, LookAtMeSpace.characterHeight * scale);
    final left = (box.maxWidth - size.width) / 2;
    final top = box.maxHeight - LookAtMeSpace.characterBottom * scale - size.height;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final box = context.findRenderObject() as RenderBox?;
      if (box != null && box.attached) _stage = (box.localToGlobal(Offset.zero) + Offset(left, top)) & size;
    });

    return Stack(
      children: [
        Positioned(
          left: left,
          top: top,
          width: size.width,
          height: size.height,
          child: RepaintBoundary(
            key: LookAtMeKeys.stage,
            child: CustomPaint(painter: CharacterPainter(_rig)),
          ),
        ),
        Positioned(
          left: LookAtMeSpace.gutter,
          right: LookAtMeSpace.gutter - 8,
          top: LookAtMeSpace.top,
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(child: Headline(rig: _rig)),
              const BurgerButton(key: LookAtMeKeys.menu),
            ],
          ),
        ),
      ],
    );
  }
}
