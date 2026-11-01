import 'package:flutter/widgets.dart';

import '../../core/showcase/showcase_driver.dart';

/// Widgets the showcase script targets. Put these keys on them in the screen.
abstract final class DreamJournalKeys {
  static const book = ValueKey('dream-journal/book');
  static const expanded = ValueKey('dream-journal/expanded');
  static const sheet = ValueKey('dream-journal/sheet');
  static const today = ValueKey('dream-journal/today');
  static const record = ValueKey('dream-journal/record');
  static const type = ValueKey('dream-journal/type');
}

/// Scripted demo for screen recordings: the gallery's play button, or
/// /d/dream-journal?autoplay=1&loop=1. Opens the book, turns back a night,
/// lifts the page out, lets it drop back and shuts the book.
Future<void> showcase(ShowcaseDriver d) async {
  await d.wait(1200);
  await d.tap(DreamJournalKeys.book);
  await d.wait(1800);
  await d.drag(DreamJournalKeys.book, const Offset(0, 230), from: const Alignment(0, -0.3), ms: 700);
  await d.wait(1300);
  await d.tap(DreamJournalKeys.book, at: const Alignment(0, -0.3));
  await d.wait(1200);
  await d.drag(DreamJournalKeys.expanded, const Offset(0, 280), from: const Alignment(0, -0.4), ms: 650);
  await d.wait(1000);
  await d.swipe(DreamJournalKeys.sheet, const Offset(0, 90));
  await d.wait(1500);
}
