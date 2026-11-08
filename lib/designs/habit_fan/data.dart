import 'package:flutter/widgets.dart';

import 'theme.dart';

enum Habit {
  walk('Take a walk', HabitFanColors.ringPink, HabitFanColors.pink),
  gym('Go to the Gym', Color(0xFFF2F2F2), HabitFanColors.lime),
  advent('Advent of Code', HabitFanColors.lime, HabitFanColors.lime);

  const Habit(this.label, this.ring, this.icon);
  final String label;

  /// Ring segment color in the focused view.
  final Color ring;

  /// Glyph color on the fan and in the chip.
  final Color icon;
}

/// 2026 as Monday-first week columns: week 0 starts Mon 29 Dec 2025.
abstract final class HabitCalendar {
  static final start = DateTime.utc(2025, 12, 29);
  static const weeks = 53;
  static const months = [
    'JAN', 'FEB', 'MAR', 'APR', 'MAY', 'JUN', //
    'JUL', 'AUG', 'SEP', 'OCT', 'NOV', 'DEC',
  ];

  /// The recording's "today": Thu 1 Oct 2026.
  static final todayIndex = indexOf(DateTime.utc(2026, 10, 1));

  static int indexOf(DateTime date) => date.difference(start).inDays;
  static DateTime dateOf(int index) => start.add(Duration(days: index));

  /// Column position of a date: week + weekday fraction.
  static double weekPosition(DateTime date) {
    final i = indexOf(date);
    return i ~/ 7 + (i % 7) / 7;
  }

  /// Where a month's pill sits: around the 16th, like the reference.
  static double pillPosition(int month) =>
      weekPosition(DateTime.utc(2026, month, 16));
}

/// Which habits were done on which day, plus where each glyph sits on the
/// day circle (radians, 0 = right, clockwise).
class HabitLog extends ChangeNotifier {
  HabitLog() {
    void seed(int m, int d, Map<Habit, double> glyphs) {
      final i = HabitCalendar.indexOf(DateTime.utc(2026, m, d));
      _done[i] = glyphs.keys.toSet();
      _angles[i] = {for (final e in glyphs.entries) e.key: e.value * _deg};
    }

    // Read off the reference frames.
    seed(9, 21, {Habit.walk: 130});
    seed(9, 22, {Habit.walk: 90});
    seed(9, 26, {Habit.walk: 220, Habit.advent: 140});
    seed(9, 27, {Habit.advent: -35, Habit.walk: 70});
    seed(9, 28, {Habit.walk: 230, Habit.advent: 130});
    seed(9, 29, {Habit.advent: -30, Habit.walk: 50});
    seed(9, 30, {Habit.advent: 220, Habit.walk: -40, Habit.gym: 90});
  }

  static const _deg = 3.141592653589793 / 180;
  static const _defaultAngles = {
    Habit.walk: -45 * _deg,
    Habit.gym: 90 * _deg,
    Habit.advent: 215 * _deg,
  };

  final _done = <int, Set<Habit>>{};
  final _angles = <int, Map<Habit, double>>{};

  Set<Habit> doneOn(int index) => _done[index] ?? const {};
  bool isDone(int index, Habit h) => doneOn(index).contains(h);

  double glyphAngle(int index, Habit h) =>
      _angles[index]?[h] ?? _defaultAngles[h]!;

  bool weekHasHabits(int week) {
    for (var d = 0; d < 7; d++) {
      if (doneOn(week * 7 + d).isNotEmpty) return true;
    }
    return false;
  }

  void toggle(int index, Habit h) {
    final set = {...doneOn(index)};
    set.contains(h) ? set.remove(h) : set.add(h);
    _done[index] = set;
    notifyListeners();
  }

  /// Ring color on the fan: one habit takes its tint, more turn peach.
  Color? ringColor(int index) {
    final done = doneOn(index);
    if (done.isEmpty) return null;
    if (done.length > 1) return HabitFanColors.ringPeach;
    return done.first == Habit.walk
        ? HabitFanColors.ringPink
        : HabitFanColors.lime.withValues(alpha: 0.8);
  }
}
