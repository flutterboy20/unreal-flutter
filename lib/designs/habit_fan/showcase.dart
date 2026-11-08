import 'package:flutter/widgets.dart';

import '../../core/showcase/showcase_driver.dart';
import 'data.dart';
import 'habit_fan_screen.dart';

/// Widgets the showcase script targets. Put these keys on them in the screen.
abstract final class HabitFanKeys {
  static const fan = ValueKey('habit-fan/fan');
  static ValueKey<String> chip(Habit h) => ValueKey('habit-fan/chip-${h.name}');
}

/// Scripted demo for screen recordings: the gallery's play button, or
/// /d/habit-fan?autoplay=1&loop=1.
///
/// Fan deals in → turn the dial back to July → tap AUG → tap SEP → zoom into
/// the 26th and log the gym → zoom out → zoom into today and take a walk.
Future<void> showcase(ShowcaseDriver d) async {
  await d.wait(2000);
  Offset at(Offset local) => d.rectOf(HabitFanKeys.fan).topLeft + local;

  final fan = d.rectOf(HabitFanKeys.fan);
  await d.dragAt(
    Offset(fan.width * 0.32, fan.height * 0.36) + fan.topLeft,
    const Offset(190, 40),
    ms: 900,
  );
  await d.wait(700);

  await d.tapAt(at(HabitFanProbe.pill(8)));
  await d.wait(1100);
  await d.tapAt(at(HabitFanProbe.pill(9)));
  await d.wait(1000);

  await d.tapAt(at(HabitFanProbe.day(DateTime.utc(2026, 9, 26))));
  await d.wait(1100);
  await d.tap(HabitFanKeys.chip(Habit.gym));
  await d.wait(1300);
  await d.tapAt(at(Offset(fan.width * 0.5, fan.height * 0.12)));
  await d.wait(800);

  await d.tapAt(at(HabitFanProbe.day(DateTime.utc(2026, 10, 1))));
  await d.wait(1000);
  await d.tap(HabitFanKeys.chip(Habit.walk));
  await d.wait(900);
  await d.tap(HabitFanKeys.chip(Habit.advent));
  await d.wait(1500);
  await d.tapAt(at(Offset(fan.width * 0.5, fan.height * 0.12)));
  await d.wait(1200);
}
