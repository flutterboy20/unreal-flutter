import 'package:flutter/widgets.dart';

import '../../core/showcase/showcase_driver.dart';

/// Widgets the showcase script targets.
abstract final class PostcardRackKeys {
  static const rack = ValueKey('postcard-rack/rack');
  static const putBack = ValueKey('postcard-rack/put-back');

  /// Resting places of the six cards on the front side, top to bottom.
  static ValueKey<String> slot(int i) => ValueKey('postcard-rack/slot-$i');
}

/// Scripted demo for screen recordings: spin the rack, stop it, take a card
/// out, turn it over to watch the note being written, and put it back.
Future<void> showcase(ShowcaseDriver d) async {
  await d.wait(2300);
  await d.swipe(PostcardRackKeys.rack, const Offset(-190, 0), ms: 190);
  await d.wait(1250);
  await d.swipe(PostcardRackKeys.rack, const Offset(-170, 0), ms: 200);
  await d.wait(1350);
  // Zanzibar.
  await d.tap(PostcardRackKeys.slot(2));
  await d.wait(1650);
  await d.drag(PostcardRackKeys.rack, const Offset(-185, 0), ms: 620, curve: Curves.easeInOutCubic);
  await d.wait(3000);
  await d.drag(PostcardRackKeys.rack, const Offset(185, 0), ms: 560, curve: Curves.easeInOutCubic);
  await d.wait(650);
  await d.tap(PostcardRackKeys.putBack);
  await d.wait(1500);
}
