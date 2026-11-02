import 'dart:math' as math;

import 'package:flutter/widgets.dart';

import '../planets.dart';
import '../theme.dart';

/// Helmet photo with the selected planet rising inside the black visor.
///
/// [orbit] is the fractional planet index: between two planets the current
/// one sinks out of the visor toward its orbit side while the next rises in.
class HelmetHero extends StatelessWidget {
  const HelmetHero({
    super.key,
    required this.orbit,
    required this.enter,
    required this.planetIn,
    required this.float,
    required this.glint,
  });

  static const helmetAsset = 'assets/designs/astro-planets/helmet.png';
  static const aspect = 1035 / 971;
  static const width = AstroPlanetsSpace.helmetWidth;
  static const height = width * aspect;

  /// Visor opening in the helmet photo, as fractions of its size.
  static const _visorTop = 0.345, _visorBottom = 0.776, _visorLeft = 0.112, _visorRight = 0.888;
  static const planetSize = (_visorRight - _visorLeft) * width * 0.84;

  final Animation<double> orbit;
  final Animation<double> enter;
  final Animation<double> planetIn;
  final Animation<double> float;
  final Animation<double> glint;

  static ImageProvider planetImage(Planet p, double dpr) =>
      ResizeImage(AssetImage(p.asset), width: (planetSize * p.visorScale * dpr).round());

  static ImageProvider helmetImage(double dpr) =>
      ResizeImage(const AssetImage(helmetAsset), width: (width * dpr).round());

  @override
  Widget build(BuildContext context) {
    final dpr = MediaQuery.devicePixelRatioOf(context);
    final helmet = Image(image: helmetImage(dpr), width: width, height: height, gaplessPlayback: true);
    return SizedBox(
      width: width,
      height: height,
      child: AnimatedBuilder(
        animation: Listenable.merge([orbit, enter, float]),
        child: helmet,
        builder: (context, helmet) {
          final v = orbit.value;
          final e = enter.value;
          // Lean into the direction of travel, then recover on arrival.
          final sway = math.sin(2 * math.pi * (v - v.floorToDouble())) * 0.045;
          return Opacity(
            opacity: e.clamp(0.0, 1.0),
            child: Transform.translate(
              offset: Offset(0, 28 * (1 - e) + 4 * math.sin(2 * math.pi * float.value)),
              child: Transform.rotate(
                angle: sway,
                child: Stack(
                  clipBehavior: Clip.none,
                  children: [
                    Positioned.fill(child: _Glow(color: _tint(v))),
                    helmet!,
                    Positioned.fill(
                      child: ClipPath(
                        clipper: const _VisorClipper(),
                        child: Stack(
                          children: [
                            ..._planets(v, dpr),
                            const Positioned.fill(child: _VisorShade()),
                            Positioned.fill(child: _Glint(progress: glint)),
                          ],
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          );
        },
      ),
    );
  }

  List<Widget> _planets(double v, double dpr) {
    final rise = Curves.easeOutCubic.transform(planetIn.value);
    final visorCx = (_visorLeft + _visorRight) / 2 * width;
    final restTop = (_visorTop + (_visorBottom - _visorTop) * 0.41) * height;
    final out = <Widget>[];
    for (var i = v.floor(); i <= v.ceil(); i++) {
      if (i < 0 || i >= planets.length) continue;
      final d = i - v;
      if (d.abs() >= 1) continue;
      final a = d.abs();
      final planet = planets[i];
      out.add(
        Positioned(
          left: visorCx - planetSize / 2 + d * 70,
          top: restTop - planet.visorLift * planetSize + a * 110 + (1 - rise) * 120,
          width: planetSize,
          height: planetSize,
          child: Opacity(
            opacity: (1 - a * 0.8).clamp(0.0, 1.0),
            child: Transform.rotate(
              angle: d * 0.35,
              child: Transform.scale(
                scale: (1 - a * 0.18) * planet.visorScale,
                child: Image(image: planetImage(planet, dpr), gaplessPlayback: true),
              ),
            ),
          ),
        ),
      );
    }
    return out;
  }

  static Color _tint(double v) {
    final i = v.floor().clamp(0, planets.length - 1);
    final j = v.ceil().clamp(0, planets.length - 1);
    return Color.lerp(planets[i].color, planets[j].color, v - v.floorToDouble())!;
  }
}

class _VisorClipper extends CustomClipper<Path> {
  const _VisorClipper();

  @override
  Path getClip(Size s) {
    Offset p(double x, double y) => Offset(x * s.width, y * s.height);
    final a = p(0.135, HelmetHero._visorTop);
    final path = Path()
      ..moveTo(a.dx, a.dy)
      ..lineTo(0.865 * s.width, a.dy)
      ..quadraticBezierTo(0.886 * s.width, a.dy, 0.886 * s.width, 0.40 * s.height)
      ..lineTo(0.886 * s.width, 0.58 * s.height)
      ..cubicTo(0.88 * s.width, 0.70 * s.height, 0.70 * s.width, 0.776 * s.height, 0.5 * s.width, 0.776 * s.height)
      ..cubicTo(0.30 * s.width, 0.776 * s.height, 0.12 * s.width, 0.70 * s.height, 0.114 * s.width, 0.58 * s.height)
      ..lineTo(0.114 * s.width, 0.40 * s.height)
      ..quadraticBezierTo(0.114 * s.width, a.dy, a.dx, a.dy)
      ..close();
    return path;
  }

  @override
  bool shouldReclip(_VisorClipper oldClipper) => false;
}

/// Depth inside the visor: the planet falls into shadow toward the chin.
class _VisorShade extends StatelessWidget {
  const _VisorShade();

  @override
  Widget build(BuildContext context) {
    return const DecoratedBox(
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [Color(0x00050000), Color(0x00050000), Color(0x99050000), Color(0xF2050000)],
          stops: [0, 0.6, 0.7, 0.78],
        ),
      ),
    );
  }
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
              colors: const [Color(0x00FFFFFF), Color(0x30FFFFFF), Color(0x00FFFFFF)],
            ),
          ),
        );
      },
    );
  }
}

/// Planet-tinted halo behind the helmet.
class _Glow extends StatelessWidget {
  const _Glow({required this.color});

  final Color color;

  @override
  Widget build(BuildContext context) {
    return Transform.scale(
      scale: 1.45,
      child: DecoratedBox(
        decoration: BoxDecoration(
          gradient: RadialGradient(
            center: const Alignment(0, 0.15),
            radius: 0.5,
            colors: [color.withValues(alpha: 0.22), color.withValues(alpha: 0)],
          ),
        ),
      ),
    );
  }
}
