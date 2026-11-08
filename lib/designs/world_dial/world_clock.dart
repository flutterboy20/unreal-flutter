import 'dart:math' as math;

import 'package:flutter/foundation.dart';

/// A city on the dial. Offsets are fixed minutes from UTC (November values;
/// daylight saving is not modelled).
@immutable
class City {
  const City(this.id, this.name, this.utcMinutes, {this.isLocal = false});
  final String id;
  final String name;
  final int utcMinutes;
  final bool isLocal;
}

abstract final class WorldCities {
  static const others = <City>[
    City('new-york', 'New York', -300),
    City('los-angeles', 'Los Angeles', -480),
    City('london', 'London', 0),
    City('shanghai', 'Shanghai', 480),
    City('tokyo', 'Tokyo', 540),
    City('sydney', 'Sydney', 660),
  ];

  static City local(int utcMinutes) =>
      City('local', 'Local', utcMinutes, isLocal: true);
}

/// Time math for the dial. [utcMinute] is minutes since UTC midnight of the
/// base instant; everything else is derived from it.
abstract final class DialTime {
  static const day = 1440.0;

  /// Minutes since midnight (0..1440) in a zone, with the scrub offset.
  static double minuteOfDay(double utcMinute, double zone, double offset) {
    final m = (utcMinute + zone + offset) % day;
    return m < 0 ? m + day : m;
  }

  /// Clockwise angle from 12 at the top on a 24h dial.
  static double angle(double minuteOfDay) => minuteOfDay / day * 2 * math.pi;

  /// Whole days the scrub moved a zone's calendar date.
  static int dayShift(double utcMinute, double zone, double offset) =>
      ((utcMinute + zone + offset) / day).floor() -
      ((utcMinute + zone) / day).floor();

  static String clock(double minuteOfDay) {
    final total = minuteOfDay.floor() % 1440;
    final h24 = total ~/ 60;
    final h = h24 % 12 == 0 ? 12 : h24 % 12;
    final m = total % 60;
    return '$h:${m.toString().padLeft(2, '0')}';
  }

  static String dayLabel(int shift) => switch (shift) {
    0 => 'Today',
    1 => 'Tomorrow',
    -1 => 'Yesterday',
    > 1 => 'In $shift days',
    _ => '${-shift} days ago',
  };

  /// "+10h 33m" / "−2h 05m".
  static String offsetLabel(double offset) {
    final total = offset.round();
    final sign = total < 0 ? '−' : '+';
    final a = total.abs();
    final h = a ~/ 60;
    final m = a % 60;
    return '$sign${h}h ${m.toString().padLeft(2, '0')}m';
  }

  /// "+5h", "−3h 30m", "Same time" relative to [from].
  static String zoneDiff(int zone, int from) {
    final d = zone - from;
    if (d == 0) return 'Same time';
    final sign = d < 0 ? '−' : '+';
    final a = d.abs();
    final h = a ~/ 60;
    final m = a % 60;
    return m == 0 ? '$sign${h}h' : '$sign${h}h ${m}m';
  }
}
