import 'package:flutter/widgets.dart';

import '../../core/showcase/showcase_driver.dart';

/// Widgets the showcase script targets.
abstract final class DigitOrbKeys {
  static const stage = ValueKey('digit-orb/stage');
  static const backspace = ValueKey('digit-orb/backspace');
  static const contact = ValueKey('digit-orb/contact');
  static ValueKey<String> box(int i) => ValueKey('digit-orb/box-$i');
  static ValueKey<String> digit(String d) => ValueKey('digit-orb/key-$d');
}

/// Scripted demo for screen recordings: the gallery's play button, or
/// /d/digit-orb?autoplay=1&loop=1. Entrance → the reference burst plays →
/// spin the sphere by hand → open the keypad and type the last digit →
/// success flare with the check.
Future<void> showcase(ShowcaseDriver d) async {
  // Entrance, then the full reference burst (≈3.1–5.6 s after mount).
  await d.wait(4900);
  // Grab the sphere and fling it (also resets the idle timer).
  await d.swipe(DigitOrbKeys.stage, const Offset(-150, 18), ms: 260);
  await d.wait(350);
  // Opening the keypad pauses the auto cycle.
  await d.tap(DigitOrbKeys.box(4));
  await d.wait(700);
  await d.tap(DigitOrbKeys.digit('9'));
  await d.wait(2900);
}
