import 'package:flutter/widgets.dart';

/// One stop on the orbit. Photos: NASA on Unsplash, see credit.md.
@immutable
class Planet {
  const Planet(this.name, this.color, this.blurb, {this.visorScale = 1, this.visorLift = 0, this.hasMoon = false});

  final String name;

  /// Dot color on the orbit and the glow tint behind the helmet.
  final Color color;

  /// Two short lines under the name on the detail screen.
  final String blurb;

  /// Saturn's photo is framed to its rings, so its body needs a bigger
  /// scale and a lift to sit in the visor like the others.
  final double visorScale;
  final double visorLift;

  /// Shows the Moon above the planet on the detail screen (Earth only).
  final bool hasMoon;

  String get asset => planetAsset(name);
}

String planetAsset(String name) => 'assets/designs/astro-planets/planets/${name.toLowerCase()}.webp';

/// Outer to inner, so Mars sits between Jupiter (brown) and Earth (blue)
/// exactly as in the reference.
const planets = [
  Planet(
    'Neptune',
    Color(0xFF5B6CF0),
    'The eighth and farthest known planet from the Sun,\nwhipped by the fastest winds in the Solar System.',
  ),
  Planet(
    'Uranus',
    Color(0xFF8FD3CF),
    'An ice giant that spins on its side,\nwith seasons lasting more than twenty years.',
  ),
  Planet(
    'Saturn',
    Color(0xFFE2C48A),
    'The sixth planet from the Sun, crowned by\nthe brightest ring system in the Solar System.',
    visorScale: 2.2,
    visorLift: 0.2,
  ),
  Planet(
    'Jupiter',
    Color(0xFFD79066),
    'The largest planet in the Solar System,\na gas giant with a storm wider than Earth.',
  ),
  Planet(
    'Mars',
    Color(0xFFFC853F),
    'Is the fourth planet from the Sun, a dusty,\ncold desert world with a very thin atmosphere.',
  ),
  Planet(
    'Earth',
    Color(0xFF46ACFF),
    'Is the third planet from the Sun and the only object in\nthe Universe known to harbor life...',
    hasMoon: true,
  ),
  Planet(
    'Venus',
    Color(0xFFC9A46A),
    'The second planet from the Sun, wrapped in\nclouds of sulfuric acid and scorching heat.',
  ),
  Planet(
    'Mercury',
    Color(0xFF9A9A9A),
    'The smallest planet and the closest to the Sun,\na cratered world without a real atmosphere.',
  ),
];

const startPlanet = 4;

const moonBlurb =
    'Is an astronomical body that orbits planet Earth, being\nEarth\'s only permanent natural satellite...';
