import 'package:flutter/widgets.dart';

import '../../core/showcase/showcase_driver.dart';

/// Widgets the showcase script targets. Put these keys on them in the screen.
abstract final class AstroPlanetsKeys {
  static const prev = ValueKey('astro-planets/prev');
  static const next = ValueKey('astro-planets/next');
  static const picker = ValueKey('astro-planets/picker');
}

/// Scripted demo for screen recordings: the gallery's play button, or
/// /d/astro-planets?autoplay=1&loop=1.
/// Entrance on Mars → arrow to Earth → arrow to Venus → one long drag back
/// out past Mars and Jupiter → hold on Saturn's rings in the visor.
Future<void> showcase(ShowcaseDriver d) async {
  await d.wait(2200);
  await d.tap(AstroPlanetsKeys.next);
  await d.wait(1300);
  await d.tap(AstroPlanetsKeys.next);
  await d.wait(1400);
  await d.drag(AstroPlanetsKeys.picker, const Offset(360, 0), ms: 1900, from: const Alignment(-0.92, 0.72));
  await d.wait(2400);
}
