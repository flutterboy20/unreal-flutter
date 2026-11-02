import 'package:flutter/widgets.dart';

import '../../core/showcase/showcase_driver.dart';

/// Widgets the showcase script targets. Put these keys on them in the screen.
abstract final class AstroPlanetsKeys {
  static const prev = ValueKey('astro-planets/prev');
  static const next = ValueKey('astro-planets/next');
  static const picker = ValueKey('astro-planets/picker');
  static const label = ValueKey('astro-planets/label');
  static const moon = ValueKey('astro-planets/moon');
  static const readMore = ValueKey('astro-planets/read-more');
  static const strip = ValueKey('astro-planets/strip');
  static const back = ValueKey('astro-planets/back');
  static const logo = ValueKey('astro-planets/logo');
}

/// Scripted demo for screen recordings: the gallery's play button, or
/// /d/astro-planets?autoplay=1&loop=1. Follows the reference GIF:
/// intro → drag the orbit from Mars to Earth → tap EARTH and zoom through
/// the visor → tap MOON → Read more → swipe the photos → back home, where
/// the intro plays again and lands on Mars.
Future<void> showcase(ShowcaseDriver d) async {
  await d.wait(2900);
  final arc = d.rectOf(AstroPlanetsKeys.label);
  await d.dragAt(arc.center.translate(34, -64), const Offset(-108, 6), ms: 520);
  await d.wait(900);
  await d.tap(AstroPlanetsKeys.label);
  await d.wait(1900);
  await d.tap(AstroPlanetsKeys.moon);
  await d.wait(1500);
  await d.tap(AstroPlanetsKeys.readMore);
  await d.wait(1300);
  await d.swipe(AstroPlanetsKeys.strip, const Offset(-150, 0));
  await d.wait(900);
  await d.tap(AstroPlanetsKeys.back);
  await d.wait(700);
  await d.tap(AstroPlanetsKeys.logo);
  await d.wait(3300);
}
