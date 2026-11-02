import 'package:flutter/material.dart';
import 'package:flutter/physics.dart';
import 'package:flutter/services.dart';

import 'motion.dart';
import 'planets.dart';
import 'showcase.dart';
import 'theme.dart';
import 'widgets/helmet_hero.dart';
import 'widgets/orbit_picker.dart';
import 'widgets/top_bar.dart';
import 'widgets/vertical_title.dart';

/// Planet picker: an astronaut helmet whose visor shows the planet you pick
/// on the orbit arc below. Arrows step, a horizontal drag scrubs the orbit.
class AstroPlanetsScreen extends StatefulWidget {
  const AstroPlanetsScreen({super.key});

  @override
  State<AstroPlanetsScreen> createState() => _AstroPlanetsScreenState();
}

class _AstroPlanetsScreenState extends State<AstroPlanetsScreen> with TickerProviderStateMixin {
  static final _settle = SpringDescription.withDampingRatio(mass: 1, stiffness: 90, ratio: 0.95);

  late final _enter = AnimationController(vsync: this, duration: AstroPlanetsMotion.entrance)..forward();
  late final _orbit = AnimationController.unbounded(vsync: this, value: startPlanet.toDouble())..addListener(_onOrbit);
  late final _float = AnimationController(vsync: this, duration: AstroPlanetsMotion.float);
  late final _moons = AnimationController(vsync: this, duration: AstroPlanetsMotion.moons);
  late final _glint = AnimationController(vsync: this, duration: AstroPlanetsMotion.glint);

  Animation<double> _phase(Interval i) => CurvedAnimation(parent: _enter, curve: i);
  late final _logoIn = _phase(AstroPlanetsMotion.logo);
  late final _helmetIn = _phase(AstroPlanetsMotion.helmet);
  late final _planetIn = _phase(AstroPlanetsMotion.planet);
  late final _arcIn = _phase(AstroPlanetsMotion.arc);
  late final _dotsIn = _phase(AstroPlanetsMotion.dots);
  late final _labelIn = _phase(AstroPlanetsMotion.label);

  int _index = startPlanet;
  int _target = startPlanet;
  bool _precached = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (MediaQuery.disableAnimationsOf(context)) {
      _float.stop();
      _moons.stop();
    } else {
      if (!_float.isAnimating) _float.repeat();
      if (!_moons.isAnimating) _moons.repeat();
    }
    if (!_precached) {
      _precached = true;
      final dpr = MediaQuery.devicePixelRatioOf(context);
      precacheImage(HelmetHero.helmetImage(dpr), context);
      for (final p in planets) {
        precacheImage(HelmetHero.planetImage(p, dpr), context);
      }
    }
  }

  @override
  void dispose() {
    _enter.dispose();
    _orbit.dispose();
    _float.dispose();
    _moons.dispose();
    _glint.dispose();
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
    final from = _orbit.isAnimating ? _target : _orbit.value.round();
    _target = (from + delta).clamp(0, planets.length - 1);
    _orbit.animateTo(_target.toDouble(), duration: AstroPlanetsMotion.step, curve: AstroPlanetsMotion.stepCurve);
  }

  void _dragStart(DragStartDetails _) => _orbit.stop();

  void _dragUpdate(DragUpdateDetails details) {
    var delta = -details.delta.dx / AstroPlanetsMotion.dragPerSlot;
    final v = _orbit.value;
    // Rubber-band past the first and last planet.
    if ((v < 0 && delta < 0) || (v > planets.length - 1 && delta > 0)) delta *= 0.35;
    _orbit.value = v + delta;
  }

  void _dragEnd(DragEndDetails details) {
    final velocity = -details.velocity.pixelsPerSecond.dx / AstroPlanetsMotion.dragPerSlot;
    final projected = _orbit.value + velocity * 0.18;
    _target = projected.round().clamp(0, planets.length - 1);
    _orbit.animateWith(SpringSimulation(_settle, _orbit.value, _target.toDouble(), velocity));
  }

  @override
  Widget build(BuildContext context) {
    final size = MediaQuery.sizeOf(context);
    final scale = size.height / 852;
    final planet = planets[_index];
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle.dark,
      child: Scaffold(
        backgroundColor: AstroPlanetsColors.background,
        body: GestureDetector(
          key: AstroPlanetsKeys.picker,
          behavior: HitTestBehavior.opaque,
          onHorizontalDragStart: _dragStart,
          onHorizontalDragUpdate: _dragUpdate,
          onHorizontalDragEnd: _dragEnd,
          child: Stack(
            children: [
              Positioned(
                left: 0,
                right: 0,
                top: AstroPlanetsSpace.titleTop * scale,
                child: Center(
                  child: RepaintBoundary(
                    child: VerticalTitle(name: planet.name, delay: const Duration(milliseconds: 220)),
                  ),
                ),
              ),
              Positioned(
                left: 0,
                right: 0,
                top: AstroPlanetsSpace.helmetTop * scale,
                child: Center(
                  child: RepaintBoundary(
                    child: HelmetHero(
                      orbit: _orbit,
                      enter: _helmetIn,
                      planetIn: _planetIn,
                      float: _float,
                      glint: _glint,
                    ),
                  ),
                ),
              ),
              Positioned(
                left: 0,
                right: 0,
                bottom: 0,
                child: OrbitPicker(
                  orbit: _orbit,
                  arcIn: _arcIn,
                  dotsIn: _dotsIn,
                  labelIn: _labelIn,
                  moons: _moons,
                  name: planet.name,
                  onPrev: () => _step(-1),
                  onNext: () => _step(1),
                ),
              ),
              Positioned(
                left: 0,
                right: 0,
                top: AstroPlanetsSpace.topBarY - 18,
                height: 36,
                child: TopBar(logo: _logoIn),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
