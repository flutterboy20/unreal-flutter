import 'package:flutter/widgets.dart';

import '../../core/design_entry.dart';
import 'habit_fan_screen.dart';
import 'showcase.dart';

/// Recreated from: user screen recording
final entry = DesignEntry(
  slug: 'habit-fan',
  title: 'Habit Fan',
  accent: const Color(0xFFAEF248),
  thumbnail: 'assets/designs/habit-fan/thumb.jpg',
  builder: (_) => const HabitFanScreen(),
  showcase: showcase,
);
