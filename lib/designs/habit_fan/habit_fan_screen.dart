import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/physics.dart';
import 'package:flutter/services.dart';
import 'package:google_fonts/google_fonts.dart';

import 'data.dart';
import 'fan_geometry.dart';
import 'motion.dart';
import 'showcase.dart';
import 'theme.dart';
import 'widgets/fan_overlay_painter.dart';
import 'widgets/fan_painter.dart';
import 'widgets/habit_chip.dart';

/// Radial habit calendar: weeks fan around a dial; tap a day to zoom in.
class HabitFanScreen extends StatefulWidget {
  const HabitFanScreen({super.key});

  @override
  State<HabitFanScreen> createState() => _HabitFanScreenState();
}

class _HabitFanScreenState extends State<HabitFanScreen>
    with TickerProviderStateMixin {
  final _log = HabitLog();
  final _text = FanTextCache();
  final _clock = Stopwatch()..start();
  final _bursts = <Burst>[];

  late final _enter = AnimationController(vsync: this, duration: HabitFanMotion.enter)
    ..forward();
  late final _dial = AnimationController.unbounded(
    vsync: this,
    value: (HabitCalendar.indexOf(DateTime.utc(2026, 9, 21)) ~/ 7).toDouble(),
  );
  late final _zoom = AnimationController(
    vsync: this,
    duration: HabitFanMotion.zoomIn,
    reverseDuration: HabitFanMotion.zoomOut,
  );
  late final _ring = AnimationController(vsync: this, duration: HabitFanMotion.ringDraw);
  late final _highlight = AnimationController(vsync: this, duration: HabitFanMotion.highlight);
  late final _ambient = AnimationController(vsync: this, duration: HabitFanMotion.ambient)
    ..repeat();
  late final _weights = {
    for (final h in Habit.values)
      h: AnimationController(vsync: this, duration: HabitFanMotion.toggle),
  };

  late final Listenable _fanTicks = Listenable.merge([
    _enter, _dial, _zoom, _ring, _highlight, _log, ..._weights.values,
  ]);
  late final Listenable _allTicks = Listenable.merge([_fanTicks, _ambient]);

  int? _focusIndex;
  int _focusStartMs = 0;
  int? _highlightMonth;
  int? _fadingMonth;
  int _lastDetent = 0;
  double _panAngle = 0;
  Size _size = Size.zero;

  @override
  void initState() {
    super.initState();
    _lastDetent = _dial.value.round();
    _dial.addListener(_detent);
    GoogleFonts.pendingFonts().then((_) {
      if (!mounted) return;
      setState(_text.clear);
    });
  }

  @override
  void dispose() {
    for (final c in [_enter, _dial, _zoom, _ring, _highlight, _ambient, ..._weights.values]) {
      c.dispose();
    }
    _log.dispose();
    _text.clear();
    if (HabitFanProbe._state == this) HabitFanProbe._state = null;
    super.dispose();
  }

  // Geometry ------------------------------------------------------------------

  double get _focusT => HabitFanMotion.zoomCurve.transform(_zoom.value);

  FanGeometry get _geometry {
    final base = FanGeometry(size: _size, dial: _dial.value);
    final i = _focusIndex;
    if (i == null) return base;
    return FanGeometry(
      size: _size,
      dial: _dial.value,
      focusWorld: base.dayWorld(i),
      focusT: _focusT,
    );
  }

  // Dial ----------------------------------------------------------------------

  void _detent() {
    final r = _dial.value.round();
    if (r != _lastDetent) {
      _lastDetent = r;
      HapticFeedback.selectionClick();
    }
  }

  void _dialTo(double target, {double velocity = 0}) {
    _dial.animateWith(
      SpringSimulation(HabitFanMotion.spring, _dial.value, target, velocity),
    );
  }

  double _fingerAngle(Offset p) {
    final v = p - _geometry.pivot;
    return math.atan2(v.dx, -v.dy);
  }

  void _onPanStart(DragStartDetails d) {
    if (_focusIndex != null) return;
    _dial.stop();
    _panAngle = _fingerAngle(d.localPosition);
  }

  void _onPanUpdate(DragUpdateDetails d) {
    if (_focusIndex != null) return;
    final a = _fingerAngle(d.localPosition);
    final next = _dial.value - (a - _panAngle) / FanGeometry.step;
    _dial.value = next.clamp(-0.5, HabitCalendar.weeks - 0.5);
    _panAngle = a;
  }

  void _onPanEnd(DragEndDetails d) {
    if (_focusIndex != null) return;
    final r = d.localPosition - _geometry.pivot;
    final v = d.velocity.pixelsPerSecond;
    final omega = (r.dx * v.dy - r.dy * v.dx) / r.distanceSquared;
    final velocity = -omega / FanGeometry.step;
    final target = (_dial.value + velocity * 0.22)
        .roundToDouble()
        .clamp(0.0, HabitCalendar.weeks - 1.0);
    _dialTo(target, velocity: velocity);
  }

  // Taps ----------------------------------------------------------------------

  void _onTapUp(TapUpDetails d) {
    if (_focusIndex != null) {
      _unfocus();
      return;
    }
    final g = _geometry;
    final world = g.toWorld(d.localPosition);
    final month = g.pillAt(world);
    if (month != null) return _selectMonth(month);
    final day = g.dayAt(world);
    if (day != null) _focus(day);
  }

  void _selectMonth(int m) {
    HapticFeedback.lightImpact();
    setState(() {
      _fadingMonth = _highlightMonth;
      _highlightMonth = _highlightMonth == m ? null : m;
      if (_highlightMonth == null) _fadingMonth = m;
    });
    _highlight.forward(from: 0);
    if (_highlightMonth != null) _dialTo(HabitCalendar.pillPosition(m));
  }

  void _focus(int index) {
    HapticFeedback.mediumImpact();
    setState(() {
      _focusIndex = index;
      _focusStartMs = _clock.elapsedMilliseconds;
      if (_highlightMonth != null) {
        _fadingMonth = _highlightMonth;
        _highlightMonth = null;
        _highlight.forward(from: 0);
      }
    });
    for (final h in Habit.values) {
      _weights[h]!.value = _log.isDone(index, h) ? 1 : 0;
    }
    _dial.animateTo(
      (index ~/ 7).toDouble(),
      duration: HabitFanMotion.zoomIn,
      curve: HabitFanMotion.zoomCurve,
    );
    _zoom.forward();
    _ring.forward(from: 0);
  }

  Future<void> _unfocus() async {
    HapticFeedback.selectionClick();
    await _zoom.reverse();
    if (mounted && _zoom.isDismissed) setState(() => _focusIndex = null);
  }

  void _toggle(Habit h, Offset origin) {
    final i = _focusIndex;
    if (i == null) return;
    _log.toggle(i, h);
    final done = _log.isDone(i, h);
    _weights[h]!.animateTo(done ? 1 : 0, curve: Curves.easeOutCubic);
    if (done) {
      HapticFeedback.mediumImpact();
      final now = _clock.elapsedMilliseconds;
      _bursts
        ..removeWhere((b) => now - b.startMs > HabitFanMotion.burst.inMilliseconds)
        ..add(Burst(origin, h, now, now));
    }
  }

  // Chips ---------------------------------------------------------------------

  double _chipAngle(int index, Habit h) {
    // Upper, lower-left and right spots leave the most room for labels; a
    // per-day jitter keeps each day looking different, like the reference.
    const spots = {Habit.walk: 128.0, Habit.gym: -112.0, Habit.advent: 12.0};
    final jitter = ((index * 37) % 40 - 20).toDouble();
    final drift = (_clock.elapsedMilliseconds - _focusStartMs) /
        1000 *
        HabitFanMotion.chipDriftDegPerSec;
    return (spots[h]! + jitter + drift) * math.pi / 180;
  }

  List<Widget> _chips(FanGeometry g) {
    final i = _focusIndex;
    if (i == null) return const [];
    final center = g.toScreen(g.dayWorld(i));
    final radius = (HabitFanSpace.dayRadius) * g.scale + 4;
    final focusT = g.focusT;
    return [
      for (final h in Habit.values)
        Builder(
          builder: (_) {
            final angle = _chipAngle(i, h);
            final dir = Offset(math.cos(angle), math.sin(angle));
            final anchor = center + dir * radius;
            final a = 0.1 + h.index * 0.13;
            final t = Curves.easeOutBack.transform(
              ((_ring.value - a) / 0.5).clamp(0.0, 1.0),
            );
            return Positioned.fill(
              child: CustomSingleChildLayout(
                delegate: OrbitChipDelegate(anchor: anchor, angle: angle),
                child: Opacity(
                  opacity: (t.clamp(0.0, 1.0) * focusT).clamp(0.0, 1.0),
                  child: Transform.translate(
                    offset: -dir * (1 - t) * 22,
                    child: Transform.scale(
                      scale: 0.7 + 0.3 * t,
                      child: HabitChip(
                        key: HabitFanKeys.chip(h),
                        habit: h,
                        done: _weights[h]!.value,
                        iconFirst: dir.dx > 0,
                        onTap: () => _toggle(h, anchor),
                      ),
                    ),
                  ),
                ),
              ),
            );
          },
        ),
    ];
  }

  // Build ---------------------------------------------------------------------

  @override
  Widget build(BuildContext context) {
    HabitFanProbe._state = this;
    return AnnotatedRegion(
      value: SystemUiOverlayStyle.light,
      child: Scaffold(
        backgroundColor: HabitFanColors.background,
        body: LayoutBuilder(
          builder: (context, constraints) {
            _size = constraints.biggest;
            return Stack(
              children: [
                Positioned.fill(
                  child: GestureDetector(
                    key: HabitFanKeys.fan,
                    behavior: HitTestBehavior.opaque,
                    onTapUp: _onTapUp,
                    onPanStart: _onPanStart,
                    onPanUpdate: _onPanUpdate,
                    onPanEnd: _onPanEnd,
                    child: RepaintBoundary(
                      child: AnimatedBuilder(
                        animation: _fanTicks,
                        builder: (context, _) => CustomPaint(
                          size: Size.infinite,
                          painter: FanPainter(
                            geometry: _geometry,
                            log: _log,
                            text: _text,
                            enter: _enter.value,
                            focus: _focusIndex == null
                                ? null
                                : FocusRing(
                                    index: _focusIndex!,
                                    weights: {
                                      for (final e in _weights.entries)
                                        e.key: e.value.value,
                                    },
                                    draw: Curves.easeInOutCubic.transform(_ring.value),
                                  ),
                            highlightMonth: _highlightMonth,
                            fadingMonth: _fadingMonth,
                            highlight: Curves.easeOut.transform(_highlight.value),
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
                Positioned.fill(
                  child: IgnorePointer(
                    child: RepaintBoundary(
                      child: AnimatedBuilder(
                        animation: _allTicks,
                        builder: (context, _) => _overlay(),
                      ),
                    ),
                  ),
                ),
                Positioned.fill(
                  child: AnimatedBuilder(
                    animation: _allTicks,
                    builder: (context, _) => Stack(children: _chips(_geometry)),
                  ),
                ),
              ],
            );
          },
        ),
      ),
    );
  }

  Widget _overlay() {
    final g = _geometry;
    final today = HabitCalendar.todayIndex;
    final focusOther = _focusIndex != null && _focusIndex != today;
    final enter = ((_enter.value - 0.7) / 0.3).clamp(0.0, 1.0);
    final halo = enter * (focusOther ? 1 - g.focusT : 1);
    return CustomPaint(
      size: Size.infinite,
      painter: FanOverlayPainter(
        today: g.toScreen(g.dayWorld(today)),
        todayRadius: HabitFanSpace.dayRadius * g.scale,
        haloAlpha: halo,
        breath: _ambient.value,
        bursts: _bursts,
        nowMs: _clock.elapsedMilliseconds,
        burstMs: HabitFanMotion.burst.inMilliseconds,
      ),
    );
  }
}

/// Lets the showcase script find days and pills on screen (local coords of
/// [HabitFanKeys.fan]).
abstract final class HabitFanProbe {
  static _HabitFanScreenState? _state;

  static FanGeometry? get _g => _state?._geometry;

  static Offset day(DateTime date) =>
      _g!.toScreen(_g!.dayWorld(HabitCalendar.indexOf(date)));

  static Offset pill(int month) => _g!.toScreen(
    _g!.polar(
      _g!.columnAngle(HabitCalendar.pillPosition(month)),
      HabitFanSpace.pillRadius,
    ),
  );
}
