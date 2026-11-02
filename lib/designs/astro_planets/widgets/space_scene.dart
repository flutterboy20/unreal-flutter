import 'dart:math' as math;

import 'package:flutter/widgets.dart';

import '../../../core/widgets/pressable.dart';
import '../motion.dart';
import '../planets.dart';
import '../showcase.dart';
import '../theme.dart';
import 'article_sheet.dart';
import 'sun_flare.dart';

/// The dark detail screen behind the visor: the planet as a huge horizon,
/// its moon above it (Earth only), a sun flare off the top-right edge and
/// the name, blurb and "Read more" at the bottom.
///
/// [moon] 0 → 1 makes the Moon the horizon and drops the planet away;
/// [article] 0 → 1 slides the white article sheet up and squeezes the
/// focused body into the header.
class SpaceScene extends StatelessWidget {
  const SpaceScene({
    super.key,
    required this.planet,
    required this.textIn,
    required this.moon,
    required this.article,
    required this.flare,
    required this.bob,
    required this.onMoon,
    required this.onReadMore,
  });

  static const moonAsset = 'assets/designs/astro-planets/planets/moon.webp';
  static const rocketAsset = 'assets/designs/astro-planets/rocket.png';

  final Planet planet;
  final Animation<double> textIn;
  final Animation<double> moon;
  final Animation<double> article;
  final Animation<double> flare;
  final Animation<double> bob;
  final VoidCallback onMoon;
  final VoidCallback onReadMore;

  bool get _focusMoon => planet.hasMoon && moon.value > 0.5;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final size = constraints.biggest;
        final sy = size.height / AstroPlanetsSpace.designHeight;
        return DecoratedBox(
          decoration: const BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              colors: [AstroPlanetsColors.spaceTop, AstroPlanetsColors.space],
            ),
          ),
          child: AnimatedBuilder(
            animation: Listenable.merge([textIn, moon, article]),
            builder: (context, _) => _layers(size, sy),
          ),
        );
      },
    );
  }

  Widget _layers(Size size, double sy) {
    final w = size.width;
    final t = textIn.value;
    final m = AstroPlanetsMotion.toMoonCurve.transform(moon.value);
    final a = AstroPlanetsMotion.sheet.transform(article.value);
    final textOut = (1 - a * 1.8).clamp(0.0, 1.0);

    Rect body(double top, double d) => Rect.fromLTWH((w - d) / 2, top, d, d);
    final horizon = body(AstroPlanetsSpace.horizonTop * sy, AstroPlanetsSpace.horizonSize);
    final header = body(AstroPlanetsSpace.headerMoonTop, AstroPlanetsSpace.headerMoonSize);
    final satellite = body(AstroPlanetsSpace.satelliteTop * sy, AstroPlanetsSpace.satelliteSize);

    var planetRect = horizon.shift(Offset(0, (size.height - horizon.top + 60) * m));
    if (!_focusMoon) planetRect = Rect.lerp(planetRect, header, a)!;
    var moonRect = Rect.lerp(satellite, horizon, m)!;
    if (_focusMoon) moonRect = Rect.lerp(moonRect, header, a)!;

    final sheetTop = size.height + (AstroPlanetsSpace.headerHeight - size.height) * a;
    final name = _focusMoon ? 'Moon' : planet.name;

    return Stack(
      clipBehavior: Clip.hardEdge,
      children: [
        Positioned.fill(
          child: SunFlare(pulse: flare, y: AstroPlanetsSpace.flareY * sy),
        ),
        if (m < 1)
          Positioned.fromRect(
            rect: planetRect,
            child: _Body(asset: planet.asset, lit: 0.06, opacity: 1 - m * 0.6),
          ),
        if (planet.hasMoon)
          Positioned.fromRect(
            rect: moonRect,
            child: _Body(asset: moonAsset, lit: 0.3 - 0.24 * m),
          ),
        if (planet.hasMoon && m < 0.4) ..._satelliteTarget(w, sy, t * (1 - m * 2.5)),
        Positioned(
          left: w / 2 - 1.5,
          top: AstroPlanetsSpace.connectorY * sy,
          child: Opacity(opacity: t * textOut, child: const _Connector()),
        ),
        if (planet.hasMoon && m > 0) _rocket(w, sy, AstroPlanetsMotion.rocketIn.transform(moon.value) * textOut),
        Positioned(
          left: 0,
          right: 0,
          top: AstroPlanetsSpace.sceneLabelY * sy + 14 * (1 - t),
          child: Opacity(
            opacity: (t * textOut).clamp(0.0, 1.0),
            child: _Caption(
              planetName: planet.name,
              planetBlurb: planet.blurb,
              moon: planet.hasMoon ? m : 0,
              onReadMore: onReadMore,
            ),
          ),
        ),
        Positioned(
          left: w / 2 - 0.5,
          top: 762 * sy,
          child: Opacity(
            opacity: t * textOut * 0.5,
            child: const SizedBox(width: 1, height: 25, child: ColoredBox(color: AstroPlanetsColors.onSpaceMuted)),
          ),
        ),
        if (a > 0)
          Positioned(
            left: 0,
            right: 0,
            top: sheetTop,
            height: size.height - AstroPlanetsSpace.headerHeight,
            child: ColoredBox(
              color: AstroPlanetsColors.sheet,
              child: ArticleSheet(
                subject: name,
                planet: _focusMoon ? null : planet,
                content: CurvedAnimation(parent: article, curve: AstroPlanetsMotion.articleContent),
              ),
            ),
          ),
      ],
    );
  }

  /// "MOON" with an underline over the small moon: tapping it flies there.
  List<Widget> _satelliteTarget(double w, double sy, double opacity) {
    return [
      Positioned(
        left: 0,
        right: 0,
        top: AstroPlanetsSpace.satelliteLabelY * sy - 14,
        child: Opacity(
          opacity: opacity.clamp(0.0, 1.0),
          child: Center(
            child: Pressable(
              key: AstroPlanetsKeys.moon,
              onTap: onMoon,
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Padding(
                      padding: const EdgeInsets.only(left: 5),
                      child: Text('MOON', style: AstroPlanetsText.satelliteLabel),
                    ),
                    const SizedBox(height: 8),
                    const SizedBox(width: 52, height: 1, child: ColoredBox(color: AstroPlanetsColors.onSpaceMuted)),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    ];
  }

  /// The little spacecraft drifts in from the right edge and bobs near the
  /// moon's horizon (GIF 5.3–7.0 s).
  Widget _rocket(double w, double sy, double k) {
    if (k <= 0) return const SizedBox.shrink();
    return Positioned(
      left: w - 62 + 90 * (1 - k),
      top: 470 * sy - 50 * (1 - k),
      child: Opacity(
        opacity: k.clamp(0.0, 1.0),
        child: AnimatedBuilder(
          animation: bob,
          builder: (context, child) {
            final b = math.sin(2 * math.pi * bob.value);
            return Transform.translate(
              offset: Offset(0, 5 * b),
              child: Transform.rotate(angle: -1.05 + 0.06 * b, child: child),
            );
          },
          child: Transform.flip(flipX: true, child: Image.asset(rocketAsset, width: 36, height: 36, cacheWidth: 120)),
        ),
      ),
    );
  }
}

/// A planet or moon photo lit from above: the lower part sinks into space.
class _Body extends StatelessWidget {
  const _Body({required this.asset, required this.lit, this.opacity = 1});

  final String asset;

  /// Fraction of the disc, from the top, that stays fully sunlit.
  final double lit;
  final double opacity;

  @override
  Widget build(BuildContext context) {
    final start = lit.clamp(0.0, 0.6);
    return Opacity(
      opacity: opacity.clamp(0.0, 1.0),
      child: Stack(
        fit: StackFit.expand,
        children: [
          Image.asset(asset, fit: BoxFit.contain, gaplessPlayback: true),
          DecoratedBox(
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              gradient: LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: [
                  AstroPlanetsColors.space.withValues(alpha: 0),
                  AstroPlanetsColors.space.withValues(alpha: 0.2),
                  AstroPlanetsColors.space.withValues(alpha: 0.88),
                  AstroPlanetsColors.space,
                ],
                stops: [0, start, start + 0.09, start + 0.2],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _Connector extends StatelessWidget {
  const _Connector();

  @override
  Widget build(BuildContext context) {
    const dot = DecoratedBox(
      decoration: BoxDecoration(color: AstroPlanetsColors.onSpace, shape: BoxShape.circle),
      child: SizedBox.square(dimension: 3),
    );
    return const Column(children: [dot, SizedBox(height: 9), dot]);
  }
}

/// Name, blurb and Read more. Crossfades from the planet to the Moon.
class _Caption extends StatelessWidget {
  const _Caption({required this.planetName, required this.planetBlurb, required this.moon, required this.onReadMore});

  final String planetName;
  final String planetBlurb;
  final double moon;
  final VoidCallback onReadMore;

  @override
  Widget build(BuildContext context) {
    Widget swap(Widget a, Widget b) => Stack(
      alignment: Alignment.topCenter,
      children: [
        if (moon < 1) Opacity(opacity: (1 - moon * 2).clamp(0.0, 1.0), child: a),
        if (moon > 0) Opacity(opacity: (moon * 2 - 1).clamp(0.0, 1.0), child: b),
      ],
    );
    Widget label(String text) => Padding(
      padding: const EdgeInsets.only(left: 6.5),
      child: Text(text.toUpperCase(), style: AstroPlanetsText.sceneLabel),
    );
    Widget blurb(String text) => Text(text, textAlign: TextAlign.center, style: AstroPlanetsText.sceneBody);
    return Column(
      children: [
        swap(label(planetName), label('Moon')),
        const SizedBox(height: 14),
        SizedBox(height: 42, child: swap(blurb(planetBlurb), blurb(moonBlurb))),
        const SizedBox(height: 4),
        Pressable(
          key: AstroPlanetsKeys.readMore,
          onTap: onReadMore,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
            child: Text('Read more', style: AstroPlanetsText.readMore),
          ),
        ),
      ],
    );
  }
}
