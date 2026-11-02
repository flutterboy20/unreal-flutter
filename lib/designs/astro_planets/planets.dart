import 'package:flutter/widgets.dart';

/// One stop on the orbit. Photos: NASA on Unsplash, see credit.md.
@immutable
class Planet {
  const Planet(this.name, this.color, {this.visorScale = 1, this.visorLift = 0});

  final String name;

  /// Saturn's photo is framed to its rings, so its body needs a bigger
  /// scale and a lift to sit in the visor like the others.
  final double visorScale;
  final double visorLift;

  /// Dot color on the orbit and the glow tint behind the helmet.
  final Color color;

  String get asset => 'assets/designs/astro-planets/planets/${name.toLowerCase()}.png';
}

/// Outer to inner, so Mars sits between Jupiter (brown) and Earth (blue)
/// exactly as in the reference.
const planets = [
  Planet('Neptune', Color(0xFF5B6CF0)),
  Planet('Uranus', Color(0xFF8FD3CF)),
  Planet('Saturn', Color(0xFFE2C48A), visorScale: 2.2, visorLift: 0.2),
  Planet('Jupiter', Color(0xFFD79066)),
  Planet('Mars', Color(0xFFFC853F)),
  Planet('Earth', Color(0xFF46ACFF)),
  Planet('Venus', Color(0xFFC9A46A)),
  Planet('Mercury', Color(0xFF9A9A9A)),
];

const startPlanet = 4;
