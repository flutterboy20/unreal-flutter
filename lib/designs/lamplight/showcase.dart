import 'package:flutter/widgets.dart';

import '../../core/showcase/showcase_driver.dart';

/// Widgets the showcase script targets.
abstract final class LamplightKeys {
  static const next = ValueKey('lamplight/next');
  static const skip = ValueKey('lamplight/skip');
  static const lampLabel = ValueKey('lamplight/lamp-label');
  static const lampSwitch = ValueKey('lamplight/lamp-switch');
  static const capsule = ValueKey('lamplight/capsule');
  static const paper = ValueKey('lamplight/paper');
  static const box = ValueKey('lamplight/box');
  static const newPage = ValueKey('lamplight/new-page');

  static Key key(String id) => ValueKey('lamplight/key/$id');
}

/// Types [text] at a human pace. Upper case comes from the automatic shift.
Future<void> _type(ShowcaseDriver d, String text) async {
  for (final c in text.split('')) {
    final id = c == ' ' ? 'space' : c.toLowerCase();
    await d.quickTap(LamplightKeys.key(id), holdMs: 46, gapMs: 34);
  }
  d.pointer.value = null;
}

/// Scripted demo for screen recordings: the gallery's play button, or
/// /d/lamplight?autoplay=1&loop=1.
/// Type past the end of a line, light the lamp and sweep it in one hold, file
/// the page, look through the box, back to daylight.
Future<void> showcase(ShowcaseDriver d) async {
  await d.wait(350);
  await _type(d, 'This is sooooooo cool');
  await d.wait(250);
  await d.tap(LamplightKeys.next);
  await d.wait(620);
  await d.drag(LamplightKeys.capsule, const Offset(175, 0), holdMs: 1050, ms: 850);
  await d.wait(700);
  await d.tap(LamplightKeys.next);
  await d.wait(520);
  await d.drag(LamplightKeys.paper, const Offset(0, -190), ms: 520, from: const Alignment(0.45, -0.3));
  await d.wait(900);
  await d.tap(LamplightKeys.box);
  await d.wait(620);
  await d.drag(LamplightKeys.capsule, const Offset(150, 0), ms: 900);
  await d.wait(350);
  await d.tap(LamplightKeys.lampSwitch);
  await d.wait(1100);
}
