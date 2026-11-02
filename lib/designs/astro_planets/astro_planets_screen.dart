import 'package:flutter/material.dart';
import 'package:flutter/physics.dart';
import 'package:flutter/services.dart';

import 'motion.dart';
import 'planets.dart';
import 'showcase.dart';
import 'theme.dart';
import 'widgets/astronaut_portal.dart';
import 'widgets/orbit_picker.dart';
import 'widgets/space_scene.dart';
import 'widgets/top_bar.dart';
import 'widgets/vertical_title.dart';

/// Planet picker → zoom through the astronaut's visor → planet detail →
/// its moon → a "Read more" article. Tapping the XORE logo goes home: the
/// screen whites out and the intro plays again.
class AstroPlanetsScreen extends StatefulWidget {
  const AstroPlanetsScreen({super.key});

  @override
  State<AstroPlanetsScreen> createState() => _AstroPlanetsScreenState();
}

class _AstroPlanetsScreenState extends State<AstroPlanetsScreen> with TickerProviderStateMixin {
  static final _settle = SpringDescription.withDampingRatio(mass: 1, stiffness: 90, ratio: 0.95);

  late final _intro = AnimationController(vsync: this, duration: AstroPlanetsMotion.intro)..forward();
  late final _orbit = AnimationController.unbounded(vsync: this, value: startPlanet.toDouble())..addListener(_onOrbit);
  late final _zoom = AnimationController(vsync: this, duration: AstroPlanetsMotion.zoom)
    ..addStatusListener((_) => setState(() {}));
  late final _moon = AnimationController(vsync: this, duration: AstroPlanetsMotion.toMoon)
    ..addStatusListener((_) => setState(() {}));
  late final _article = AnimationController(vsync: this, duration: AstroPlanetsMotion.article);
  late final _white = AnimationController(vsync: this, duration: AstroPlanetsMotion.whiteOut);

  late final _float = AnimationController(vsync: this, duration: AstroPlanetsMotion.float);
  late final _moons = AnimationController(vsync: this, duration: AstroPlanetsMotion.moons);
  late final _flare = AnimationController(vsync: this, duration: AstroPlanetsMotion.flarePulse);
  late final _bob = AnimationController(vsync: this, duration: AstroPlanetsMotion.rocketBob);
  late final _glint = AnimationController(vsync: this, duration: AstroPlanetsMotion.glint);

  Animation<double> _on(AnimationController c, Interval i) => CurvedAnimation(parent: c, curve: i);
  late final _noise = _on(_intro, AstroPlanetsMotion.titleNoise);
  late final _logoIn = _on(_intro, AstroPlanetsMotion.logo);
  late final _arcIn = _on(_intro, AstroPlanetsMotion.arc);
  late final _dotsIn = _on(_intro, AstroPlanetsMotion.dots);
  late final _labelIn = _on(_intro, AstroPlanetsMotion.label);
  late final _pickerOut = _on(_zoom, AstroPlanetsMotion.pickerFade);
  late final _sceneText = _on(_zoom, AstroPlanetsMotion.sceneText);
  late final _articleBar = _on(_article, AstroPlanetsMotion.sheet);

  int _index = startPlanet;
  int _target = startPlanet;
  int _run = 0;
  bool _precached = false;

  bool get _onPicker => _zoom.value == 0 && !_zoom.isAnimating;
  bool get _inSpace => _zoom.value == 1;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final ambient = [_float, _moons, _flare, _bob];
    if (MediaQuery.disableAnimationsOf(context)) {
      for (final c in ambient) {
        c.stop();
      }
    } else {
      for (final c in ambient) {
        if (!c.isAnimating) c.repeat();
      }
    }
    if (!_precached) {
      _precached = true;
      final dpr = MediaQuery.devicePixelRatioOf(context);
      final g = VisorGeometry(MediaQuery.sizeOf(context));
      precacheImage(AstronautPortal.photo(dpr), context);
      for (final p in planets) {
        precacheImage(AstronautPortal.planetImage(p, g, dpr), context);
        precacheImage(AssetImage(p.asset), context);
      }
      precacheImage(const AssetImage(SpaceScene.moonAsset), context);
    }
  }

  @override
  void dispose() {
    for (final c in [_intro, _orbit, _zoom, _moon, _article, _white, _float, _moons, _flare, _bob, _glint]) {
      c.dispose();
    }
    super.dispose();
  }

  void _onOrbit() {
    final i = _orbit.value.round().clamp(0, planets.length - 1);
    if (i == _index) return;
    HapticFeedback.selectionClick();
    _glint.forward(from: 0);
    setState(() => _index = i);
  }

  void _step(int delta) {
    if (!_onPicker) return;
    final from = _orbit.isAnimating ? _target : _orbit.value.round();
    _target = (from + delta).clamp(0, planets.length - 1);
    _orbit.animateTo(_target.toDouble(), duration: AstroPlanetsMotion.step, curve: AstroPlanetsMotion.stepCurve);
  }

  void _dragStart(DragStartDetails _) {
    if (_onPicker) _orbit.stop();
  }

  void _dragUpdate(DragUpdateDetails details) {
    if (!_onPicker) return;
    var delta = -details.delta.dx / AstroPlanetsMotion.dragPerSlot;
    final v = _orbit.value;
    // Rubber-band past the first and last planet.
    if ((v < 0 && delta < 0) || (v > planets.length - 1 && delta > 0)) delta *= 0.35;
    _orbit.value = v + delta;
  }

  void _dragEnd(DragEndDetails details) {
    if (!_onPicker) return;
    final velocity = -details.velocity.pixelsPerSecond.dx / AstroPlanetsMotion.dragPerSlot;
    _target = (_orbit.value + velocity * 0.18).round().clamp(0, planets.length - 1);
    _orbit.animateWith(SpringSimulation(_settle, _orbit.value, _target.toDouble(), velocity));
  }

  void _open() {
    if (!_onPicker || _intro.isAnimating) return;
    HapticFeedback.mediumImpact();
    _orbit.animateTo(_index.toDouble(), duration: const Duration(milliseconds: 200));
    _zoom.forward();
  }

  void _toMoon() {
    if (!_inSpace || _moon.isAnimating) return;
    _moon.forward();
  }

  void _readMore() {
    if (!_inSpace || _article.isAnimating) return;
    _article.forward();
  }

  void _back() {
    if (_article.value > 0) {
      _article.reverse();
    } else if (_moon.value > 0) {
      _moon.reverse();
    } else {
      _zoom.reverse();
    }
  }

  /// White out, reset everything to Mars and replay the intro.
  Future<void> _home() async {
    if (_white.isAnimating) return;
    if (_onPicker && !_intro.isAnimating) {
      _restart();
      return;
    }
    await _white.forward();
    if (!mounted) return;
    _restart();
    _white.value = 0;
  }

  void _restart() {
    _zoom.value = 0;
    _moon.value = 0;
    _article.value = 0;
    _orbit.value = startPlanet.toDouble();
    _target = startPlanet;
    setState(() {
      _index = startPlanet;
      _run++;
    });
    _intro.forward(from: 0);
  }

  @override
  Widget build(BuildContext context) {
    final size = MediaQuery.sizeOf(context);
    final sy = size.height / AstroPlanetsSpace.designHeight;
    final geometry = VisorGeometry(size);
    final planet = planets[_index];
    final scene = SpaceScene(
      planet: planet,
      textIn: _sceneText,
      moon: _moon,
      article: _article,
      flare: _flare,
      bob: _bob,
      onMoon: _toMoon,
      onReadMore: _readMore,
    );
    final showPicker = !_inSpace;
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: _inSpace ? SystemUiOverlayStyle.light : SystemUiOverlayStyle.dark,
      child: Scaffold(
        backgroundColor: AstroPlanetsColors.background,
        body: GestureDetector(
          key: AstroPlanetsKeys.picker,
          behavior: HitTestBehavior.opaque,
          onHorizontalDragStart: showPicker ? _dragStart : null,
          onHorizontalDragUpdate: showPicker ? _dragUpdate : null,
          onHorizontalDragEnd: showPicker ? _dragEnd : null,
          child: Stack(
            children: [
              if (showPicker) ...[
                Positioned(
                  left: 0,
                  right: 0,
                  top: AstroPlanetsSpace.titleTop * sy,
                  child: FadeTransition(
                    opacity: ReverseAnimation(_pickerOut),
                    child: RepaintBoundary(
                      child: Center(
                        child: Stack(
                          alignment: Alignment.topCenter,
                          children: [
                            VerticalTitle(key: ValueKey(_run), name: planet.name, delay: AstroPlanetsMotion.titleDelay),
                            TitleNoise(progress: _noise, height: 420),
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
                Positioned.fill(
                  child: RepaintBoundary(
                    child: AstronautPortal(
                      geometry: geometry,
                      orbit: _orbit,
                      intro: _intro,
                      zoom: _zoom,
                      float: _float,
                      glint: _glint,
                      scene: scene,
                    ),
                  ),
                ),
                // Tapping the visor flies in too.
                Positioned.fromRect(
                  rect: geometry.visor,
                  child: GestureDetector(behavior: HitTestBehavior.opaque, onTap: _open),
                ),
                Positioned(
                  left: 0,
                  right: 0,
                  bottom: 0,
                  child: FadeTransition(
                    opacity: ReverseAnimation(_pickerOut),
                    child: IgnorePointer(
                      ignoring: !_onPicker,
                      child: OrbitPicker(
                        orbit: _orbit,
                        arcIn: _arcIn,
                        dotsIn: _dotsIn,
                        labelIn: _labelIn,
                        moons: _moons,
                        name: planet.name,
                        onPrev: () => _step(-1),
                        onNext: () => _step(1),
                        onOpen: _open,
                      ),
                    ),
                  ),
                ),
              ] else
                Positioned.fill(child: scene),
              Positioned(
                left: 0,
                right: 0,
                top: AstroPlanetsSpace.topBarY * sy - 18,
                height: 36,
                child: TopBar(
                  logo: _logoIn,
                  dark: _sceneText,
                  article: _articleBar,
                  subject: planet.hasMoon && _moon.value > 0.5 ? 'Moon' : planet.name,
                  onLogo: _home,
                  onBack: _back,
                ),
              ),
              Positioned.fill(
                child: IgnorePointer(
                  child: FadeTransition(
                    opacity: _white,
                    child: const ColoredBox(color: AstroPlanetsColors.background),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
