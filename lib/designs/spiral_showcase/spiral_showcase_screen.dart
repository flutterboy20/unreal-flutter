import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/scheduler.dart';
import 'package:flutter/services.dart';

import 'motion.dart';
import 'showcase.dart';
import 'theme.dart';
import 'widgets/card_faces.dart';
import 'widgets/corner_labels.dart';
import 'widgets/spiral_card.dart';
import 'widgets/spiral_geometry.dart';
import 'widgets/spiral_title.dart';

/// A deck of cards hiding behind one portrait. It unfurls into a whipping
/// arm that coils into a 3D spiral. Drag to spin it, tap a card to pull it
/// forward, long-press to dive the camera in, tap the hero to wind it back.
class SpiralShowcaseScreen extends StatefulWidget {
  const SpiralShowcaseScreen({super.key});

  @override
  State<SpiralShowcaseScreen> createState() => _SpiralShowcaseScreenState();
}

class _SpiralShowcaseScreenState extends State<SpiralShowcaseScreen> with TickerProviderStateMixin {
  late final _unfurl = AnimationController(
    vsync: this,
    duration: SpiralShowcaseMotion.unfurl,
    reverseDuration: SpiralShowcaseMotion.collapse,
  )..addStatusListener(_onUnfurlStatus);
  late final _dive = AnimationController(
    vsync: this,
    duration: SpiralShowcaseMotion.dive,
    reverseDuration: SpiralShowcaseMotion.diveBack,
  );
  late final _focus = AnimationController(vsync: this, duration: SpiralShowcaseMotion.focus)
    ..addStatusListener((s) {
      if (s == AnimationStatus.dismissed) _focused = null;
    });
  late final _sheen = AnimationController(vsync: this, duration: SpiralShowcaseMotion.sheen);
  late final _diveCurve = CurvedAnimation(parent: _dive, curve: SpiralShowcaseMotion.diveCurve);
  late final _focusCurve = CurvedAnimation(
    parent: _focus,
    curve: SpiralShowcaseMotion.focusCurve,
    reverseCurve: Curves.easeInOutCubic,
  );

  // Spin and breathing run off one ticker; the notifier repaints the stage.
  late final Ticker _ticker = createTicker(_onTick);
  final _clock = ValueNotifier<double>(0);
  Duration _last = Duration.zero;
  double _spin = 0;
  double _omega = 0;
  bool _dragging = false;
  bool _reducedMotion = false;

  int? _focused;
  Timer? _autoOpen;
  Offset _stageCenter = Offset.zero;

  late final List<Widget> _faces = [
    for (var i = 0; i < SpiralFaces.count; i++) SpiralFaces.build(i),
  ];
  /// The title steps back while the spiral is open.
  late final _titleOpacity = Tween(begin: 1.0, end: 0.8).animate(
    CurvedAnimation(parent: _unfurl, curve: const Interval(0.5, 1, curve: Curves.easeOut)),
  );
  late final Listenable _frame = Listenable.merge([_unfurl, _dive, _focus, _sheen, _clock]);

  @override
  void initState() {
    super.initState();
    _ticker.start();
    _autoOpen = Timer(SpiralShowcaseMotion.hold, _open);
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _reducedMotion = MediaQuery.disableAnimationsOf(context);
    for (final path in SpiralFaces.assetPaths) {
      precacheImage(AssetImage(path), context, onError: (_, _) {});
    }
  }

  @override
  void dispose() {
    _autoOpen?.cancel();
    _ticker.dispose();
    _clock.dispose();
    _diveCurve.dispose();
    _focusCurve.dispose();
    _unfurl.dispose();
    _dive.dispose();
    _focus.dispose();
    _sheen.dispose();
    super.dispose();
  }

  void _onTick(Duration elapsed) {
    final dt = (elapsed - _last).inMicroseconds / 1e6;
    _last = elapsed;
    if (!_dragging) {
      _omega *= math.exp(-SpiralShowcaseMotion.spinFriction * dt);
      final idle = _unfurl.isCompleted && _dive.isDismissed && _focus.isDismissed;
      _spin += _omega * dt;
      if (idle && !_reducedMotion) _spin += SpiralShowcaseMotion.drift * dt;
    }
    _clock.value = elapsed.inMicroseconds / 1e6;
  }

  void _onUnfurlStatus(AnimationStatus status) {
    if (status == AnimationStatus.completed) _sheen.forward(from: 0);
  }

  void _open() {
    _autoOpen?.cancel();
    if (_unfurl.isForwardOrCompleted) return;
    HapticFeedback.lightImpact();
    _unfurl.forward();
  }

  void _close() {
    HapticFeedback.lightImpact();
    _omega = 0;
    _sheen.value = 0;
    _unfurl.reverse();
  }

  /// A tap while a card is pulled forward or the camera is dived in only
  /// undoes that. Returns whether it did.
  bool _undoOverlay() {
    if (_focused != null && _focus.isForwardOrCompleted) {
      HapticFeedback.selectionClick();
      _focus.reverse();
      return true;
    }
    if (_dive.isForwardOrCompleted) {
      HapticFeedback.lightImpact();
      _dive.reverse();
      return true;
    }
    return false;
  }

  void _onTapCard(int i) {
    if (_undoOverlay()) return;
    if (!_unfurl.isForwardOrCompleted) return _open();
    if (!_unfurl.isCompleted) return;
    if (i == 0) return _close();
    HapticFeedback.selectionClick();
    setState(() => _focused = i);
    _focus.forward(from: 0);
  }

  void _onTapEmpty() {
    if (_undoOverlay()) return;
    if (!_unfurl.isForwardOrCompleted) _open();
  }

  void _onLongPress() {
    if (!_unfurl.isCompleted || !_dive.isDismissed || !_focus.isDismissed) return;
    HapticFeedback.mediumImpact();
    _omega = 0;
    _dive.forward();
  }

  void _onPanStart(DragStartDetails d) {
    if (!_unfurl.isCompleted) return;
    _dragging = true;
    _omega = 0;
  }

  void _onPanUpdate(DragUpdateDetails d) {
    if (!_dragging) return;
    final now = d.localPosition - _stageCenter;
    final before = now - d.delta;
    if (now.distance < 8 || before.distance < 8) return;
    var delta = now.direction - before.direction;
    if (delta > math.pi) delta -= 2 * math.pi;
    if (delta < -math.pi) delta += 2 * math.pi;
    _spin += delta;
  }

  void _onPanEnd(DragEndDetails d) {
    if (!_dragging) return;
    _dragging = false;
    final r = d.localPosition - _stageCenter;
    final v = d.velocity.pixelsPerSecond;
    final r2 = math.max(r.distanceSquared, 60.0 * 60.0);
    _omega = ((r.dx * v.dy - r.dy * v.dx) / r2).clamp(-7.0, 7.0);
  }

  @override
  Widget build(BuildContext context) {
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle.light,
      child: Scaffold(
        backgroundColor: SpiralShowcaseColors.background,
        body: LayoutBuilder(
          builder: (context, box) {
            final size = box.biggest;
            _stageCenter = size.center(Offset.zero);
            return GestureDetector(
              key: SpiralShowcaseKeys.stage,
              behavior: HitTestBehavior.opaque,
              onTap: _onTapEmpty,
              onLongPress: _onLongPress,
              onPanStart: _onPanStart,
              onPanUpdate: _onPanUpdate,
              onPanEnd: _onPanEnd,
              onPanCancel: () => _dragging = false,
              child: Stack(
                fit: StackFit.expand,
                children: [
                  FadeTransition(
                    opacity: _titleOpacity,
                    child: const Center(
                      child: Padding(
                        padding: EdgeInsets.symmetric(horizontal: 22),
                        child: SpiralTitle(),
                      ),
                    ),
                  ),
                  AnimatedBuilder(
                    animation: _frame,
                    builder: (context, _) => _stage(size),
                  ),
                  IgnorePointer(
                    child: ListenableBuilder(
                      listenable: _dive,
                      builder: (context, _) => CornerLabels(diving: _dive.isForwardOrCompleted),
                    ),
                  ),
                ],
              ),
            );
          },
        ),
      ),
    );
  }

  Widget _stage(Size size) {
    final unit = (size.width / SpiralShowcaseSpace.referenceWidth).clamp(0.85, 1.3);
    final st = SpiralState(
      unfurl: _unfurl.value,
      dive: _diveCurve.value,
      focus: _focusCurve.value,
      focused: _focused,
      spin: _spin,
      breathe: _reducedMotion ? 0 : math.sin(2 * math.pi * _clock.value / SpiralShowcaseMotion.breathe),
      sheen: _sheen.value,
      unit: unit,
      count: SpiralFaces.count,
    );
    final w = SpiralShowcaseSpace.cardWidth * unit;
    final h = SpiralShowcaseSpace.cardHeight * unit;
    final c = size.center(Offset.zero);

    // A closed deck is just the hero; the rest stay unbuilt until it opens.
    final shown = _unfurl.isDismissed ? 1 : SpiralFaces.count;
    final order = [for (var i = shown - 1; i >= 0; i--) i];
    final focused = _focused;
    if (focused != null) {
      order
        ..remove(focused)
        ..add(focused);
    }

    return Stack(
      clipBehavior: Clip.none,
      children: [
        for (final i in order)
          Positioned(
            left: c.dx - w / 2,
            top: c.dy - h / 2,
            width: w,
            height: h,
            child: _card(i, SpiralGeometry.pose(i, st)),
          ),
      ],
    );
  }

  Widget _card(int i, CardPose p) {
    final m = Matrix4.identity()
      ..translateByDouble(p.offset.dx, p.offset.dy, 0, 1)
      ..setEntry(3, 2, 0.0011)
      ..rotateZ(p.rotation)
      ..rotateX(p.tiltX)
      ..rotateY(p.flipY)
      ..scaleByDouble(p.scale, p.scale, 1, 1);
    return Transform(
      alignment: Alignment.center,
      transform: m,
      child: GestureDetector(
        key: switch (i) {
          0 => SpiralShowcaseKeys.hero,
          SpiralFaces.chair => SpiralShowcaseKeys.chair,
          _ => null,
        },
        onTap: () => _onTapCard(i),
        child: SpiralCard(face: _faces[i], shade: p.shade, sheen: p.sheen),
      ),
    );
  }
}
