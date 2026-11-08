import 'dart:async';
import 'dart:math' as math;
import 'dart:ui' show lerpDouble;

import 'package:flutter/material.dart';
import 'package:flutter/physics.dart';
import 'package:flutter/services.dart';
import 'package:flutter_animate/flutter_animate.dart';

import '../../core/design_host.dart';
import '../../core/widgets/pressable.dart';
import 'motion.dart';
import 'showcase.dart';
import 'theme.dart';
import 'widgets/big_time.dart';
import 'widgets/bottom_bar.dart';
import 'widgets/city_hand.dart';
import 'widgets/city_sheet.dart';
import 'widgets/dial_face.dart';
import 'widgets/offset_chip.dart';
import 'widgets/sky_background.dart';
import 'widgets/slide_ruler.dart';
import 'widgets/top_bar.dart';
import 'world_clock.dart';

/// 24-hour world clock: every city is a hand on one dial, the ruler scrubs
/// time and the sky follows. Tap "City" to focus the dial on one city.
class WorldDialScreen extends StatefulWidget {
  const WorldDialScreen({super.key});

  @override
  State<WorldDialScreen> createState() => _WorldDialScreenState();
}

class _WorldDialScreenState extends State<WorldDialScreen>
    with TickerProviderStateMixin {
  /// Scrub offset in minutes. Unbounded so flings and springs can drive it.
  late final AnimationController _offset = AnimationController.unbounded(
    vsync: this,
  )..addListener(_onOffset);
  late final AnimationController _focus = AnimationController(
    vsync: this,
    duration: WorldDialMotion.focus,
  );
  late final AnimationController _intro = AnimationController(
    vsync: this,
    duration: WorldDialMotion.intro,
  );

  Timer? _clock;
  bool _started = false;

  /// Minutes since UTC midnight of "now", and the device's zone in minutes.
  double _utcMinute = 0;
  int _localZone = 0;

  String? _focused;
  double _zoneFrom = 0;
  double _zoneTo = 0;

  bool _dragging = false;
  bool _resetting = false;
  bool _forward = true;
  double _lastOffset = 0;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_started) return;
    _started = true;
    // The showcase and ?at=HH:MM pin the clock to the reference's 8:22 pm in
    // Chicago (UTC-6), so recordings match it; otherwise the dial runs on real time.
    final autoplay =
        context.findAncestorWidgetOfExactType<DesignHost>()?.autoplay ?? false;
    final at = Uri.base.queryParameters['at'];
    if (autoplay || at != null) {
      _localZone = -360;
      final parts = (at ?? '20:22').split(':');
      final local =
          (int.tryParse(parts.first) ?? 20) * 60 +
          (int.tryParse(parts.last) ?? 22);
      _utcMinute = ((local - _localZone) % 1440).toDouble();
    } else {
      _syncNow();
      _clock = Timer.periodic(
        const Duration(seconds: 1),
        (_) => setState(_syncNow),
      );
    }
    _zoneFrom = _zoneTo = _localZone.toDouble();
    _intro.forward();
  }

  void _syncNow() {
    final now = DateTime.now();
    final utc = now.toUtc();
    _localZone = now.timeZoneOffset.inMinutes;
    _utcMinute = utc.hour * 60 + utc.minute + utc.second / 60;
  }

  void _onOffset() {
    final v = _offset.value;
    if (v != _lastOffset) _forward = v > _lastOffset;
    // A tick of haptic every half hour scrubbed.
    if ((v / 30).floor() != (_lastOffset / 30).floor() && _dragging) {
      HapticFeedback.selectionClick();
    }
    _lastOffset = v;
  }

  @override
  void dispose() {
    _clock?.cancel();
    _offset.dispose();
    _focus.dispose();
    _intro.dispose();
    super.dispose();
  }

  // ── Ruler ────────────────────────────────────────────────────────────────

  void _dragStart() {
    _offset.stop();
    setState(() {
      _dragging = true;
      _resetting = false;
    });
  }

  void _dragUpdate(double dx) {
    _offset.value = (_offset.value - dx * WorldDialMotion.minutesPerPixel)
        .clamp(-DialTime.day, DialTime.day);
  }

  void _dragEnd(double vx) {
    setState(() => _dragging = false);
    final v = -vx * WorldDialMotion.minutesPerPixel;
    if (v.abs() > 150) {
      _offset
          .animateWith(
            BoundedFrictionSimulation(
              WorldDialMotion.flingDrag,
              _offset.value,
              v,
              -DialTime.day,
              DialTime.day,
            ),
          )
          .whenComplete(_snap);
    } else {
      _snap();
    }
  }

  void _snap() {
    const step = WorldDialMotion.snapMinutes;
    final target = (_offset.value / step).round() * step.toDouble();
    if ((target - _offset.value).abs() > 0.01) {
      _offset.animateTo(
        target,
        duration: WorldDialMotion.snap,
        curve: Curves.easeOutCubic,
      );
    }
  }

  void _reset() {
    HapticFeedback.mediumImpact();
    setState(() => _resetting = true);
    _offset
        .animateTo(
          0,
          duration: WorldDialMotion.reset,
          curve: WorldDialMotion.resetCurve,
        )
        .whenComplete(() {
          if (mounted) setState(() => _resetting = false);
        });
  }

  // ── Focus (own feature) ──────────────────────────────────────────────────

  List<City> get _cities => [
    WorldCities.local(_localZone),
    ...WorldCities.others,
  ];

  double get _zone => lerpDouble(
    _zoneFrom,
    _zoneTo,
    WorldDialMotion.focusCurve.transform(_focus.value),
  )!;

  Future<void> _openCities() async {
    final pick = await CitySheet.show(
      context,
      cities: _cities,
      utcMinute: _utcMinute,
      offset: _offset.value,
      localZone: _localZone,
      focused: _focused,
    );
    if (pick == null || !mounted) return;
    _setFocus(pick == CitySheet.all ? null : pick);
  }

  void _setFocus(String? id) {
    if (id == _focused) return;
    HapticFeedback.lightImpact();
    final city = id == null ? null : _cities.firstWhere((c) => c.id == id);
    setState(() {
      _zoneFrom = _zone;
      _zoneTo = (city?.utcMinutes ?? _localZone).toDouble();
      _forward = _zoneTo >= _zoneFrom;
      _focused = id;
    });
    _focus.forward(from: 0);
  }

  void _tapHand(City c) => _setFocus(_focused == c.id ? null : c.id);

  // ── Build ────────────────────────────────────────────────────────────────

  @override
  Widget build(BuildContext context) {
    final size = MediaQuery.sizeOf(context);
    final pad = MediaQuery.paddingOf(context);
    final dial = math.min(
      math.min(size.width - 25, WorldDialSpace.maxDial),
      size.height * 0.44,
    );

    return AnnotatedRegion(
      value: SystemUiOverlayStyle.light,
      child: Scaffold(
        body: AnimatedBuilder(
          animation: Listenable.merge([_offset, _focus, _intro]),
          builder: (context, _) {
            final offset = _offset.value;
            final zone = _zone;
            final focusMinute = DialTime.minuteOfDay(_utcMinute, zone, offset);
            final hour = focusMinute / 60;
            final dayShift =
                ((_utcMinute + zone + offset) / DialTime.day).floor() -
                ((_utcMinute + _localZone) / DialTime.day).floor();
            final scrubbed = offset.abs() >= 0.5;
            final focusedCity = _focused == null
                ? null
                : _cities.firstWhere((c) => c.id == _focused);

            return Stack(
              fit: StackFit.expand,
              children: [
                SkyBackground(
                  sky: WorldDialSkies.at(hour),
                  nightness: WorldDialSkies.nightness(hour),
                ),
                Column(
                  children: [
                    SizedBox(height: math.max(pad.top, 47) + 20),
                    Padding(
                      padding: const EdgeInsets.symmetric(
                        horizontal: WorldDialSpace.gutter,
                      ),
                      child: TopBar(
                        onCity: _openCities,
                        focused: focusedCity == null || focusedCity.isLocal
                            ? null
                            : focusedCity.name,
                      ),
                    ),
                    const SizedBox(height: 22),
                    BigTime(
                      time: DialTime.clock(focusMinute),
                      day: DialTime.dayLabel(dayShift),
                      forward: _forward,
                      roll:
                          !_dragging &&
                          !_offset.isAnimating &&
                          !_focus.isAnimating,
                    ),
                    const SizedBox(height: 14),
                    SizedBox(height: 24, child: _focusIndicator(focusedCity)),
                    const SizedBox(height: 6),
                    _dial(dial, offset, zone),
                    Expanded(
                      child: Center(
                        child: OffsetChip(
                          label: DialTime.offsetLabel(offset),
                          visible: scrubbed && !_resetting,
                          onReset: _reset,
                          onAdd: _openCities,
                        ),
                      ),
                    ),
                    Padding(
                      padding: const EdgeInsets.symmetric(
                        horizontal: WorldDialSpace.gutter,
                      ),
                      child: SlideRuler(
                        offset: offset,
                        showLabel: !_dragging && !_resetting && !scrubbed,
                        onStart: _dragStart,
                        onUpdate: _dragUpdate,
                        onEnd: _dragEnd,
                      ),
                    ),
                    const SizedBox(height: 12),
                    Padding(
                      padding: const EdgeInsets.symmetric(
                        horizontal: WorldDialSpace.gutter,
                      ),
                      child: BottomBar(onAdd: _openCities),
                    ),
                    SizedBox(height: math.max(pad.bottom, 16) + 2),
                  ],
                ).animate().fadeIn(
                  duration: 500.ms,
                  curve: WorldDialMotion.enterCurve,
                ),
              ],
            );
          },
        ),
      ),
    );
  }

  /// Page dots normally; a "Tokyo ✕" chip while one city is focused.
  Widget _focusIndicator(City? focused) {
    return AnimatedSwitcher(
      duration: WorldDialMotion.fade,
      transitionBuilder: (child, a) => FadeTransition(
        opacity: a,
        child: ScaleTransition(
          scale: Tween(begin: 0.8, end: 1.0).animate(a),
          child: child,
        ),
      ),
      child: focused == null
          ? const Row(
              key: ValueKey('dots'),
              mainAxisAlignment: MainAxisAlignment.center,
              children: [_Dot(on: true), SizedBox(width: 6), _Dot(on: false)],
            )
          : Pressable(
              key: WorldDialKeys.showAll,
              onTap: () => _setFocus(null),
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 10),
                decoration: BoxDecoration(
                  color: WorldDialColors.glass,
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: WorldDialColors.hairline),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      focused.isLocal ? 'Local only' : '${focused.name} only',
                      style: WorldDialText.tab.copyWith(fontSize: 12),
                    ),
                    const SizedBox(width: 6),
                    const Icon(
                      Icons.close_rounded,
                      size: 14,
                      color: WorldDialColors.textMuted,
                    ),
                  ],
                ),
              ),
            ),
    );
  }

  Widget _dial(double size, double offset, double zone) {
    final cities = _cities;
    final outer = size / 2 - 40;
    final arcStart = DialTime.angle(DialTime.minuteOfDay(_utcMinute, zone, 0));
    final sweep = (offset / DialTime.day * 2 * math.pi).clamp(
      -2 * math.pi,
      2 * math.pi,
    );

    bool light(City c) =>
        c.isLocal ? (_focused == null || _focused == c.id) : _focused == c.id;

    // Light pills on top.
    final order = [...cities]
      ..sort((a, b) => (light(a) ? 1 : 0) - (light(b) ? 1 : 0));

    return SizedBox.square(
      dimension: size,
      child: Stack(
        alignment: Alignment.center,
        children: [
          DialFace(size: size),
          Positioned.fill(
            child: CustomPaint(
              painter: DialArcPainter(
                start: arcStart,
                sweep: sweep,
                opacity: _intro.value,
              ),
            ),
          ),
          for (final c in order)
            CityHand(
              key: ValueKey(c.id),
              city: c,
              angle:
                  DialTime.angle(
                    DialTime.minuteOfDay(
                      _utcMinute,
                      c.utcMinutes.toDouble(),
                      offset,
                    ),
                  ) *
                  _introFor(cities.indexOf(c)),
              outerRadius: outer,
              light: light(c),
              visible: _focused == null || _focused == c.id,
              onTap: () => _tapHand(c),
            ),
          Container(
            width: 7,
            height: 7,
            decoration: const BoxDecoration(
              color: WorldDialColors.text,
              shape: BoxShape.circle,
            ),
          ),
        ],
      ),
    );
  }

  /// Each hand sweeps clockwise from midnight to its time, slightly staggered.
  double _introFor(int i) {
    const s = WorldDialMotion.introStagger;
    final n = WorldCities.others.length + 1;
    final interval = Interval(
      i * s,
      1 - (n - 1 - i) * s * 0.4,
      curve: WorldDialMotion.introCurve,
    );
    return interval.transform(_intro.value);
  }
}

class _Dot extends StatelessWidget {
  const _Dot({required this.on});
  final bool on;

  @override
  Widget build(BuildContext context) => Container(
    width: 6,
    height: 6,
    decoration: BoxDecoration(
      color: on ? WorldDialColors.text : WorldDialColors.textFaint,
      shape: BoxShape.circle,
    ),
  );
}
