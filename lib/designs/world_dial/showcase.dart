import 'package:flutter/widgets.dart';

import '../../core/showcase/showcase_driver.dart';

/// Widgets the showcase script targets.
abstract final class WorldDialKeys {
  static const citySegment = ValueKey('world-dial/city-segment');
  static const ruler = ValueKey('world-dial/ruler');
  static const reset = ValueKey('world-dial/reset');
  static const add = ValueKey('world-dial/add');
  static const showAll = ValueKey('world-dial/show-all');
  static ValueKey<String> city(String id) => ValueKey('world-dial/city/$id');
}

/// Scripted demo: hands sweep in, scrub through the night into morning,
/// spring back, then pick Tokyo from the city list and return to all cities.
Future<void> showcase(ShowcaseDriver d) async {
  await d.wait(1500);
  // Scrub forward through the night: sunset → stars → dawn.
  await d.drag(
    WorldDialKeys.ruler,
    const Offset(-150, 0),
    ms: 1500,
    from: const Alignment(0.6, 0),
  );
  await d.wait(200);
  await d.drag(
    WorldDialKeys.ruler,
    const Offset(-130, 0),
    ms: 1300,
    from: const Alignment(0.6, 0),
  );
  await d.wait(900);
  await d.tap(WorldDialKeys.reset);
  await d.wait(1300);
  // Own feature: focus a single city.
  await d.tap(WorldDialKeys.citySegment);
  await d.wait(900);
  await d.tap(WorldDialKeys.city('tokyo'));
  await d.wait(1700);
  await d.tap(WorldDialKeys.showAll);
  await d.wait(1200);
}
