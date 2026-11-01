import 'package:flutter/material.dart';
import 'package:flutter/physics.dart';
import 'package:flutter/services.dart';
import 'package:flutter_animate/flutter_animate.dart';

import 'layout.dart';
import 'motion.dart';
import 'showcase.dart';
import 'theme.dart';
import 'tracks.dart';
import 'widgets/ambient_glow.dart';
import 'widgets/cover_disc.dart';
import 'widgets/disc_scene.dart';
import 'widgets/now_playing_bar.dart';
import 'widgets/top_bar.dart';

/// Music discovery player: a 3D coin stack of the queue that bursts into a
/// constellation of related albums.
class VinylConstellationScreen extends StatefulWidget {
  const VinylConstellationScreen({super.key});

  @override
  State<VinylConstellationScreen> createState() => _VinylConstellationScreenState();
}

class _VinylConstellationScreenState extends State<VinylConstellationScreen>
    with TickerProviderStateMixin {
  static const _start = 9;

  late final _position = AnimationController.unbounded(vsync: this, value: _start.toDouble())
    ..addListener(_onScroll);
  late final _enter = AnimationController(vsync: this, duration: VinylConstellationMotion.enter);
  late final _morph = AnimationController(vsync: this, duration: VinylConstellationMotion.morph);
  late final AnimationController _refocus = AnimationController(vsync: this, duration: VinylConstellationMotion.refocus, value: 1)
    ..addListener(() => _model.seek(_refocus.value));
  late final _drift = AnimationController(vsync: this, duration: VinylConstellationMotion.drift)..repeat();
  final _model = ConstellationModel();
  int _now = _start;
  bool _graph = false;
  bool _precached = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_precached) return;
    _precached = true;
    // Unfurl only once the covers are decoded, so no coin shows up blank.
    Future.wait([
      for (var i = 0; i < tracks.length; i++) precacheImage(coverImage(i), context),
    ]).whenComplete(() {
      if (mounted) _enter.forward();
    });
  }

  @override
  void dispose() {
    _position.dispose();
    _enter.dispose();
    _morph.dispose();
    _refocus.dispose();
    _drift.dispose();
    super.dispose();
  }

  void _onScroll() {
    if (_graph) return;
    final focus = wrapTrack(_position.value.round());
    if (focus != _now) {
      HapticFeedback.selectionClick();
      setState(() => _now = focus);
    }
  }

  bool get _morphing => _morph.isAnimating;

  // Stack

  void _snapTo(double target, [double velocity = 0]) {
    _position.animateWith(SpringSimulation(VinylConstellationMotion.snap, _position.value, target, velocity));
  }

  void _dragUpdate(DragUpdateDetails d) {
    _position.value -= d.delta.dy / VinylConstellationSpace.dragPerItem;
  }

  void _dragEnd(DragEndDetails d) {
    final v = -d.velocity.pixelsPerSecond.dy / VinylConstellationSpace.dragPerItem;
    final reach = (v * 0.3).clamp(-8.0, 8.0);
    _snapTo((_position.value + reach).roundToDouble(), v);
  }

  /// Nearest stack index that shows [track].
  int _indexOf(int track) {
    final r = _position.value.round();
    final n = tracks.length;
    final delta = ((track - wrapTrack(r)) + n + n ~/ 2) % n - n ~/ 2;
    return r + delta;
  }

  // Constellation

  void _openGraph() {
    if (_graph || _morphing) return;
    _position.stop();
    final focus = wrapTrack(_position.value.round());
    _position.value = _position.value.roundToDouble();
    _model.reset(focus);
    HapticFeedback.mediumImpact();
    setState(() {
      _graph = true;
      _now = focus;
    });
    _morph.forward();
  }

  void _closeGraph() {
    if (!_graph || _morphing) return;
    _refocus.value = 1;
    final center = _model.center;
    HapticFeedback.mediumImpact();
    setState(() {
      _graph = false;
      _now = center;
    });
    _position.value = _indexOf(center).toDouble();
    _morph.reverse();
  }

  void _focus(int track) {
    if (track == _model.center) return;
    HapticFeedback.lightImpact();
    _model.focus(track);
    _refocus.forward(from: 0);
    setState(() => _now = track);
  }

  void _history() {
    if (_model.trail.isNotEmpty) _focus(_model.trail.last);
  }

  void _skip() {
    if (_morphing) return;
    if (_graph) {
      if (_model.satellites.isNotEmpty) _focus(_model.satellites.first);
    } else {
      _snapTo(_position.value.roundToDouble() + 1);
    }
  }

  void _tapDisc(DiscSpec s) {
    if (_morphing) return;
    if (_graph) {
      _focus(s.track);
    } else {
      _snapTo(_indexOf(s.track).toDouble());
    }
  }

  @override
  Widget build(BuildContext context) {
    final glow = glowOf(_now);
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle.light,
      child: Scaffold(
        backgroundColor: VinylConstellationColors.background,
        body: Stack(
          children: [
            Positioned.fill(
              child: RepaintBoundary(
                child: AmbientGlow(
                  color: glow,
                  focusY: DiscScene.anchorY * 2 - 1,
                  strength: _graph ? 0.5 : 0.3,
                ),
              ),
            ),
            Positioned.fill(
              child: GestureDetector(
                key: VinylConstellationKeys.stack,
                behavior: HitTestBehavior.opaque,
                onVerticalDragStart: _graph ? null : (_) => _position.stop(),
                onVerticalDragUpdate: _graph ? null : _dragUpdate,
                onVerticalDragEnd: _graph ? null : _dragEnd,
                child: RepaintBoundary(
                  child: DiscScene(
                    position: _position,
                    enter: _enter,
                    morph: _morph,
                    refocus: _refocus,
                    drift: _drift,
                    model: _model,
                    glow: glow,
                    onTap: _tapDisc,
                  ),
                ),
              ),
            ),
            SafeArea(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(
                  VinylConstellationSpace.s,
                  VinylConstellationSpace.s,
                  VinylConstellationSpace.s,
                  VinylConstellationSpace.l,
                ),
                child: Column(
                  children: [
                    TopBar(
                      graph: _graph,
                      canGoBack: _model.trail.isNotEmpty,
                      onGraph: _openGraph,
                      onStack: _closeGraph,
                      onHistory: _history,
                    ),
                    const Spacer(),
                    NowPlayingBar(track: _now, graph: _graph, onSkip: _skip),
                  ],
                ),
              ),
            )
                .animate(delay: 500.ms)
                .fadeIn(duration: 600.ms, curve: Curves.easeOut)
                .slideY(begin: 0.04, curve: Curves.easeOutCubic),
          ],
        ),
      ),
    );
  }
}
