import 'dart:math' as math;

import 'package:flutter/widgets.dart';

import '../../core/showcase/showcase_driver.dart';

/// Widgets the showcase script targets.
abstract final class LamplightKeys {
  static const lampSwitch = ValueKey('lamplight/lamp-switch');
  static const capsule = ValueKey('lamplight/capsule');
  static const paper = ValueKey('lamplight/paper');
  static const box = ValueKey('lamplight/box');
  static const newPage = ValueKey('lamplight/new-page');

  static Key key(String id) => ValueKey('lamplight/key/$id');
}

/// Types [text] in the uneven rhythm of a person at a typewriter, '<' erases.
/// Upper case comes from the automatic shift.
Future<void> _type(ShowcaseDriver d, String text) async {
  final rhythm = math.Random(text.length);
  for (final c in text.split('')) {
    final id = switch (c) {
      ' ' => 'space',
      '<' => 'backspace',
      _ => c.toLowerCase(),
    };
    await d.quickTap(LamplightKeys.key(id), holdMs: 52, gapMs: 50 + rhythm.nextInt(60));
  }
  d.pointer.value = null;
}

/// Scripted demo for screen recordings: the gallery's play button, or
/// /d/lamplight?autoplay=1&loop=1.
/// Type past the end of a line, light the lamp and sweep it in one hold, type
/// on by its light, fix a typo, file the page, look through the box, back to daylight.
Future<void> showcase(ShowcaseDriver d) async {
  await d.wait(450);
  await _type(d, 'This is sooooooo cool');
  await d.wait(450);
  await d.drag(LamplightKeys.capsule, const Offset(175, 0), holdMs: 1050, ms: 850);
  await d.wait(650);
  await _type(d, ' at nite');
  await d.wait(260);
  await _type(d, '<<');
  await d.wait(160);
  await _type(d, 'ght');
  await d.wait(450);
  await d.drag(LamplightKeys.paper, const Offset(0, -190), ms: 520, from: const Alignment(0.45, -0.3));
  await d.wait(800);
  await d.tap(LamplightKeys.box);
  await d.wait(620);
  await d.drag(LamplightKeys.capsule, const Offset(150, 0), ms: 900);
  await d.wait(350);
  await d.tap(LamplightKeys.lampSwitch);
  await d.wait(1100);
}
