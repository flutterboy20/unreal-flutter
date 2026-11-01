import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/scheduler.dart';
import 'package:flutter/services.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:sensors_plus/sensors_plus.dart';

import 'motion.dart';
import 'showcase.dart';
import 'theme.dart';
import 'widgets/portal_label.dart';
import 'widgets/portal_rig.dart';
import 'widgets/portal_rim.dart';
import 'widgets/portal_scene.dart';

/// A gold-framed window into a deep dotted box where two glossy balls bounce.
/// Tilt the phone and the eye moves, so the box shows real parallax. A finger
/// does the same where there is no gyro; left alone it drifts on its own.
class GyroPortalScreen extends StatefulWidget {
  const GyroPortalScreen({super.key});

  @override
  State<GyroPortalScreen> createState() => _GyroPortalScreenState();
}

class _GyroPortalScreenState extends State<GyroPortalScreen> with SingleTickerProviderStateMixin {
  final _rig = PortalRig();
  late final Ticker _ticker = createTicker(_onTick);
  StreamSubscription<AccelerometerEvent>? _accel;

  final _eyeX = PortalSpring(GyroPortalMotion.eyeStiffness, GyroPortalMotion.eyeDamping);
  final _eyeY = PortalSpring(GyroPortalMotion.eyeStiffness, GyroPortalMotion.eyeDamping);
  final _depth = PortalSpring(GyroPortalMotion.depthStiffness, GyroPortalMotion.depthDamping, 0.02);

  Duration _last = Duration.zero;
  double _now = 0;
  bool _ready = false;
  bool _opened = false;
  bool _reducedMotion = false;

  // Gyro targets, low-passed. Null until the first reading arrives.
  double? _tiltX;
  double _tiltY = 0;
  double? _restLean;
  double _lastGyro = -10;

  // Finger drag: eye position when it started, and how far it has moved.
  Offset? _dragFrom;
  Offset _drag = Offset.zero;
  double _cardHalfWidth = 150;
  double _wobble = 0;

  @override
  void initState() {
    super.initState();
    _ticker.start();
    try {
      _accel = accelerometerEventStream(samplingPeriod: SensorInterval.gameInterval)
          .listen(_onAccel, onError: (Object _) {}, cancelOnError: true);
    } catch (_) {
      // No accelerometer here; a finger drives the eye instead.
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
    // Roll about the long edge, and how far back the phone leans. The rest
    // lean drifts slowly, so any comfortable holding angle becomes centre.
    final roll = math.asin((e.x / g).clamp(-1.0, 1.0)) * deg;
    final lean = math.atan2(e.z, e.y) * deg;
    final rest = _restLean = _restLean == null ? lean : _restLean! + (lean - _restLean!) * 0.004;
    final x =
        (GyroPortalMotion.tiltSign * roll / GyroPortalMotion.tiltRange).clamp(-1.0, 1.0) * GyroPortalMotion.eyeTravelX;
    final y = (-(lean - rest) / GyroPortalMotion.leanRange).clamp(-1.0, 1.0) * GyroPortalMotion.eyeTravelY;
    _tiltX = _tiltX == null ? x : _tiltX! + (x - _tiltX!) * 0.2;
    _tiltY += (y - _tiltY) * 0.2;
    _lastGyro = _now;
  }

  void _onTick(Duration elapsed) {
    final dt = ((elapsed - _last).inMicroseconds / 1e6).clamp(0.0, 1 / 20);
    _last = elapsed;
    // Hold the entrance until the shader has compiled, so none of it is lost.
    if (!_ready) return;
    _now += dt;
    final r = _rig;

    // Entrance: rim traces in, the box opens, the balls pop in mid-bounce.
    final t = _reducedMotion ? 10.0 : _now;
    r.trace = GyroPortalMotion.rimTraceCurve.transform((t / GyroPortalMotion.rimTraceEnd).clamp(0.0, 1.0));
    if (t >= GyroPortalMotion.depthOpen && !_opened) {
      _opened = true;
      _depth.target = GyroPortalSpace.depth;
      if (!_reducedMotion) HapticFeedback.mediumImpact();
    }
    if (t >= GyroPortalMotion.ballsIn) {
      for (final b in r.balls) {
        b.grow.target = 1;
      }
    }
    if (_reducedMotion) {
      _depth.x = _depth.target;
      for (final b in r.balls) {
        b.grow.x = b.grow.target;
      }
    }

    // Where the eye wants to be: finger, else gyro, else centre, plus drift.
    final hasGyro = _tiltX != null && _now - _lastGyro < 1;
    var tx = 0.0, ty = 0.0;
    final from = _dragFrom;
    if (from != null) {
      tx = from.dx + _drag.dx / _cardHalfWidth * GyroPortalMotion.dragTravel;
      ty = from.dy - _drag.dy / _cardHalfWidth * GyroPortalMotion.dragTravel;
    } else if (hasGyro) {
      tx = _tiltX!;
      ty = _tiltY;
    }
    final wobbleTarget = _reducedMotion || from != null
        ? 0.0
        : (hasGyro ? GyroPortalMotion.wobbleWithGyro / GyroPortalMotion.wobbleX : 1.0);
    final ramp = ((_now - 1.6) / 1.2).clamp(0.0, 1.0);
    _wobble += (wobbleTarget * ramp - _wobble) * math.min(1, dt * 1.5);
    tx += _wobble * GyroPortalMotion.wobbleX * math.sin(_now * 0.55);
    ty += _wobble * GyroPortalMotion.wobbleY * math.sin(_now * 0.41 + 1.1);
    _eyeX.target = tx.clamp(-1.5, 1.5);
    _eyeY.target = ty.clamp(-1.2, 1.2);

    _eyeX.step(dt);
    _eyeY.step(dt);
    _depth.step(dt);

    r.eyeX = _eyeX.x;
    r.eyeY = _eyeY.x;
    r.depth = math.max(0.02, _depth.x);
    r.time = _reducedMotion ? 0.0 : _now;
    // Balls keep inside the box while it opens; reduced motion holds them still.
    final open = (r.depth / GyroPortalSpace.depth).clamp(0.0, 1.0);
    for (final b in r.balls) {
      final landed = b.step(_reducedMotion ? 0 : dt, open);
      if (landed && b.grow.x > 0.5) HapticFeedback.selectionClick();
    }
    r.glow = math.max(0, r.glow - dt * GyroPortalMotion.glowDecay * r.glow - dt * 0.05);
    r.tick();
  }

  void _poke() {
    for (final b in _rig.balls) {
      b.kick.v += GyroPortalMotion.kickVelocity;
    }
    _rig.glow = 1;
    HapticFeedback.lightImpact();
  }

  @override
  Widget build(BuildContext context) {
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle.light,
      child: Scaffold(
        backgroundColor: GyroPortalColors.background,
        body: SafeArea(child: LayoutBuilder(builder: _layout)),
      ),
    );
  }

  Widget _layout(BuildContext context, BoxConstraints box) {
    var width = math.min(box.maxWidth * GyroPortalSpace.cardWidthFactor, GyroPortalSpace.cardMaxWidth);
    var height = width * GyroPortalSpace.cardAspect;
    if (height > box.maxHeight * GyroPortalSpace.cardMaxHeightFactor) {
      height = box.maxHeight * GyroPortalSpace.cardMaxHeightFactor;
      width = height / GyroPortalSpace.cardAspect;
    }
    _cardHalfWidth = width / 2;
    final left = (box.maxWidth - width) / 2;
    final top = box.maxHeight * GyroPortalSpace.cardCentreY - height / 2;
    final half = height / 2;

    return Stack(
      children: [
        // Room light: a faint violet haze behind the card, falling to black.
        Positioned.fill(
          child: IgnorePointer(
            child: DecoratedBox(
              decoration: BoxDecoration(
                gradient: RadialGradient(
                  center: Alignment(0, GyroPortalSpace.cardCentreY * 2 - 1),
                  radius: 0.95,
                  colors: const [GyroPortalColors.haze, GyroPortalColors.background],
                ),
              ),
            ),
          ),
        ),
        // Soft violet bloom the box casts, and a contact shadow under the frame.
        Positioned(
          left: left + width * 0.08,
          top: top + height * 0.12,
          width: width * 0.84,
          height: height * 0.8,
          child: const IgnorePointer(
            child: DecoratedBox(
              decoration: BoxDecoration(
                boxShadow: [
                  BoxShadow(color: Color(0x406B4CA8), blurRadius: 110, spreadRadius: 6),
                  BoxShadow(color: Color(0x1FE9C96B), blurRadius: 40, offset: Offset(0, 24)),
                ],
              ),
            ),
          ),
        ),
        Positioned(
          left: left,
          top: top,
          width: width,
          height: height,
          child: GestureDetector(
            key: GyroPortalKeys.card,
            behavior: HitTestBehavior.opaque,
            onTap: _poke,
            onPanStart: (_) {
              _dragFrom = Offset(_eyeX.x, _eyeY.x);
              _drag = Offset.zero;
            },
            onPanUpdate: (d) => _drag += d.delta,
            onPanEnd: (_) => _dragFrom = null,
            onPanCancel: () => _dragFrom = null,
            child: Stack(
              clipBehavior: Clip.none,
              children: [
                Positioned.fill(
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(GyroPortalSpace.radius),
                    child: Stack(
                      children: [
                        PortalScene(rig: _rig, onReady: () => setState(() => _ready = true)),
                        if (_ready)
                          PortalLabel(
                            rig: _rig,
                            depth: GyroPortalSpace.titleDepth,
                            halfHeight: half,
                            child: Align(
                              alignment: Alignment.topCenter,
                              child:
                                  Padding(
                                        padding: EdgeInsets.only(top: height * GyroPortalSpace.titleTop),
                                        child: ShaderMask(
                                          blendMode: BlendMode.srcIn,
                                          shaderCallback: (b) => const LinearGradient(
                                            begin: Alignment.topCenter,
                                            end: Alignment.bottomCenter,
                                            colors: [
                                              GyroPortalColors.titleTop,
                                              GyroPortalColors.titleMid,
                                              GyroPortalColors.titleBottom,
                                            ],
                                            stops: [0.1, 0.55, 1],
                                          ).createShader(b),
                                          child: Text('Portal', style: GyroPortalText.title),
                                        ),
                                      )
                                      .animate(delay: GyroPortalMotion.labelsIn)
                                      .fadeIn(duration: GyroPortalMotion.labelFade, curve: GyroPortalMotion.labelCurve)
                                      .slideY(begin: 0.6, curve: GyroPortalMotion.labelCurve),
                            ),
                          ),
                        if (_ready)
                          PortalLabel(
                            rig: _rig,
                            depth: GyroPortalSpace.captionDepth,
                            halfHeight: half,
                            child: Align(
                              alignment: Alignment.bottomCenter,
                              child:
                                  Padding(
                                        padding: EdgeInsets.only(bottom: height * GyroPortalSpace.captionBottom),
                                        child: Text(
                                          'Flutter Shader\ngyro playground',
                                          textAlign: TextAlign.center,
                                          style: GyroPortalText.caption,
                                        ),
                                      )
                                      .animate(delay: GyroPortalMotion.captionIn)
                                      .fadeIn(duration: GyroPortalMotion.labelFade, curve: GyroPortalMotion.labelCurve)
                                      .slideY(begin: -0.6, curve: GyroPortalMotion.labelCurve),
                            ),
                          ),
                      ],
                    ),
                  ),
                ),
                Positioned.fill(child: PortalRim(rig: _rig)),
              ],
            ),
          ),
        ),
      ],
    );
  }
}
