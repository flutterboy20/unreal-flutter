import 'dart:math' as math;

import 'package:flutter/widgets.dart';

import '../motion.dart';
import '../planets.dart';
import '../theme.dart';

/// Where the astronaut and its visor sit on a screen of [size].
@immutable
class VisorGeometry {
  factory VisorGeometry(Size size) {
    const w = AstroPlanetsSpace.astronautWidth;
    const h = w * AstroPlanetsSpace.astronautAspect;
    final photo = Rect.fromLTWH(
      (size.width - w) / 2,
      AstroPlanetsSpace.astronautTop * size.height / AstroPlanetsSpace.designHeight,
      w,
      h,
    );
    final center = Offset(photo.left + AstroPlanetsSpace.visorCx * w, photo.top + AstroPlanetsSpace.visorCy * h);
    final radii = Offset(AstroPlanetsSpace.visorRx * w, AstroPlanetsSpace.visorRy * h);
    // Scale at which the visor ellipse swallows every screen corner.
    var cover = 1.0;
    for (final corner in [
      Offset.zero,
      Offset(size.width, 0),
      Offset(0, size.height),
      Offset(size.width, size.height),
    ]) {
      final d = corner - center;
      cover = math.max(cover, math.sqrt(math.pow(d.dx / radii.dx, 2) + math.pow(d.dy / radii.dy, 2)));
    }
    return VisorGeometry._(photo, center, radii, cover * 1.06);
  }

  const VisorGeometry._(this.photo, this.center, this.radii, this.coverScale);

  final Rect photo;
  final Offset center;
  final Offset radii;
  final double coverScale;

  Rect get visor => Rect.fromCenter(center: center, width: radii.dx * 2, height: radii.dy * 2);
}

/// The astronaut photo with the selected planet in its visor. On [zoom] the
/// whole bust scales up around the visor until the black glass fills the
/// screen, while the visor's content turns into [scene] (the detail screen,
/// drawn small inside the glass so the hand-off is seamless).
class AstronautPortal extends StatelessWidget {
  const AstronautPortal({
    super.key,
    required this.geometry,
    required this.orbit,
    required this.intro,
    required this.zoom,
    required this.float,
    required this.glint,
    required this.scene,
  });

  static const photoAsset = 'assets/designs/astro-planets/astronaut.jpg';

  final VisorGeometry geometry;
  final Animation<double> orbit;
  final Animation<double> intro;
  final Animation<double> zoom;
  final Animation<double> float;
  final Animation<double> glint;
  final Widget scene;

  static ImageProvider photo(double dpr) =>
      ResizeImage(const AssetImage(photoAsset), width: (AstroPlanetsSpace.astronautWidth * dpr).round());

  static double planetSize(VisorGeometry g) => g.radii.dx * 2 * 0.86;

  static ImageProvider planetImage(Planet p, VisorGeometry g, double dpr) =>
      ResizeImage(AssetImage(p.asset), width: (planetSize(g) * p.visorScale * dpr).round());

  @override
  Widget build(BuildContext context) {
    final dpr = MediaQuery.devicePixelRatioOf(context);
    final g = geometry;
    final photoWidget = Positioned.fromRect(
      rect: g.photo,
      child: Image(image: photo(dpr), fit: BoxFit.fill, gaplessPlayback: true),
    );
    return IgnorePointer(
      child: AnimatedBuilder(
        animation: Listenable.merge([orbit, intro, zoom, float]),
        builder: (context, _) {
          final z = zoom.value;
          final grow = AstroPlanetsMotion.helmet.transform(intro.value);
          final reveal = AstroPlanetsMotion.visorFill.transform(intro.value);
          final rise = AstroPlanetsMotion.planet.transform(intro.value);
          final scale = (0.35 + 0.65 * grow) * math.pow(g.coverScale, AstroPlanetsMotion.zoomScale.transform(z));
          final lift = 70 * (1 - grow) + 4 * math.sin(2 * math.pi * float.value) * (1 - z);
          final v = orbit.value;
          final sway = math.sin(2 * math.pi * (v - v.floorToDouble())) * 0.02 * (1 - z);
          final sceneIn = AstroPlanetsMotion.visorPlanetFade.transform(z);
          // The scene inside the glass starts at half size (still wider than
          // the visor, so its edges never show) and reaches full size exactly
          // when the visor swallows the screen.
          final net = 0.5 + 0.5 * AstroPlanetsMotion.zoomScale.transform(z);
          final inner = net / scale;
          final m = Matrix4.identity()
            ..translateByDouble(g.center.dx, g.center.dy + lift, 0, 1)
            ..rotateZ(sway)
            ..scaleByDouble(scale.toDouble(), scale.toDouble(), 1, 1)
            ..translateByDouble(-g.center.dx, -g.center.dy, 0, 1);
          return Transform(
            transform: m,
            child: _Reveal(
              progress: reveal,
              top: g.photo.top,
              height: g.photo.height,
              child: Stack(
                children: [
                  photoWidget,
                  Positioned.fill(
                    child: ClipPath(
                      clipper: _EllipseClipper(g.visor),
                      child: Stack(
                        children: [
                          if (sceneIn < 1)
                            Opacity(
                              opacity: 1 - sceneIn,
                              child: Stack(children: [..._planets(g, v, rise, dpr), _shade(g)]),
                            ),
                          if (z > 0)
                            Positioned.fill(
                              child: Opacity(
                                opacity: sceneIn,
                                child: Transform(
                                  transform: Matrix4.identity()
                                    ..translateByDouble(g.center.dx, g.center.dy, 0, 1)
                                    ..scaleByDouble(inner, inner, 1, 1)
                                    ..translateByDouble(-g.center.dx, -g.center.dy, 0, 1),
                                  child: scene,
                                ),
                              ),
                            ),
                          Positioned.fromRect(
                            rect: g.visor,
                            child: _Glint(progress: glint),
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }

  /// Old planet slides out of the glass to one side while the next slides
  /// in from the other, both visible mid-way (GIF 1.0–1.5 s).
  List<Widget> _planets(VisorGeometry g, double v, double rise, double dpr) {
    final size = planetSize(g);
    final out = <Widget>[];
    for (var i = v.floor(); i <= v.ceil(); i++) {
      if (i < 0 || i >= planets.length) continue;
      final d = i - v;
      if (d.abs() >= 1) continue;
      final a = d.abs();
      final planet = planets[i];
      out.add(
        Positioned(
          left: g.center.dx - size / 2 + d * g.radii.dx * 1.9,
          top: g.center.dy - g.radii.dy * 0.06 - planet.visorLift * size + (1 - rise) * g.radii.dy * 1.2,
          width: size,
          height: size,
          child: Transform.rotate(
            angle: d * 0.25,
            child: Transform.scale(
              scale: (1 - a * 0.12) * planet.visorScale,
              child: Image(image: planetImage(planet, g, dpr), gaplessPlayback: true),
            ),
          ),
        ),
      );
    }
    return out;
  }

  /// The planet sinks into shadow toward the bottom of the glass.
  Widget _shade(VisorGeometry g) {
    return Positioned.fromRect(
      rect: g.visor,
      child: const DecoratedBox(
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [Color(0x00000000), Color(0x00000000), Color(0xB0000000), Color(0xF5000000)],
            stops: [0, 0.6, 0.82, 0.97],
          ),
        ),
      ),
    );
  }
}

/// Reveals the bust from the top down during the intro, so the dome appears
/// first and the black visor pours in below it.
class _Reveal extends StatelessWidget {
  const _Reveal({required this.progress, required this.top, required this.height, required this.child});

  final double progress;
  final double top;
  final double height;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    if (progress >= 1) return child;
    return ShaderMask(
      blendMode: BlendMode.dstIn,
      shaderCallback: (bounds) {
        final edge = (top + height * (-0.25 + 1.4 * progress)) / bounds.height;
        final soft = 0.22 * height / bounds.height;
        return LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: const [Color(0xFFFFFFFF), Color(0x00FFFFFF)],
          stops: [edge.clamp(0.0, 1.0), (edge + soft).clamp(0.0, 1.0)],
        ).createShader(bounds);
      },
      child: child,
    );
  }
}

class _EllipseClipper extends CustomClipper<Path> {
  const _EllipseClipper(this.rect);

  final Rect rect;

  @override
  Path getClip(Size size) => Path()..addOval(rect);

  @override
  bool shouldReclip(_EllipseClipper old) => old.rect != rect;
}

/// A soft light band that sweeps across the glass on every planet change.
class _Glint extends StatelessWidget {
  const _Glint({required this.progress});

  final Animation<double> progress;

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: progress,
      builder: (context, _) {
        final t = progress.value;
        if (t <= 0 || t >= 1) return const SizedBox.shrink();
        final x = -1.6 + 3.2 * Curves.easeInOut.transform(t);
        return DecoratedBox(
          decoration: BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment(x - 0.5, -1),
              end: Alignment(x + 0.5, 1),
              colors: const [Color(0x00FFFFFF), Color(0x26FFFFFF), Color(0x00FFFFFF)],
            ),
          ),
        );
      },
    );
  }
}
