import 'package:flutter/widgets.dart';

import '../../core/showcase/showcase_driver.dart';

/// Widgets the showcase script targets. Put these keys on them in the screen.
abstract final class BookmarkWarpKeys {
  static const heroCard = ValueKey('bookmark-warp/hero-card');
  static const bookmark = ValueKey('bookmark-warp/bookmark');
}

/// Scripted demo for screen recordings: the gallery's play button, or
/// /d/bookmark-warp?autoplay=1&loop=1. Logo zoom, save the first image,
/// watch the collage warp into the bookmark, end on the settled bookmark.
Future<void> showcase(ShowcaseDriver d) async {
  await d.wait(1150);
  // Tap the bookmark badge in the hero card's bottom-right corner.
  if (d.exists(BookmarkWarpKeys.heroCard)) {
    await d.tap(BookmarkWarpKeys.heroCard, at: const Alignment(0.79, 0.81));
  }
  await d.wait(6900);
}
