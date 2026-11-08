import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../../core/widgets/pressable.dart';
import '../data.dart';
import '../theme.dart';
import 'habit_glyph.dart';

/// Pill naming a habit. The glyph sits on the side facing the day circle,
/// like the reference. [done] animates 0–1.
class HabitChip extends StatelessWidget {
  const HabitChip({
    super.key,
    required this.habit,
    required this.done,
    required this.iconFirst,
    required this.onTap,
  });

  final Habit habit;
  final double done;
  final bool iconFirst;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final v = done.clamp(0.0, 1.0);
    final textColor = Color.lerp(HabitFanColors.chipDim, HabitFanColors.text, v)!;
    final iconColor = Color.lerp(HabitFanColors.chipDim, habit.icon, v)!;
    // Polish: the glyph bounces whenever the habit flips.
    final bounce = 1 + 0.55 * math.sin(math.pi * v);
    final icon = Transform.scale(
      scale: bounce,
      child: HabitGlyph(habit, color: iconColor, size: 14),
    );
    final label = Flexible(
      child: Text(
        habit.label,
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
        style: HabitFanText.chip.copyWith(color: textColor),
      ),
    );
    return Pressable(
      onTap: onTap,
      scale: 0.92,
      child: Container(
        height: 34,
        padding: const EdgeInsets.symmetric(horizontal: 13),
        decoration: BoxDecoration(
          color: HabitFanColors.chip,
          borderRadius: BorderRadius.circular(17),
          border: Border.all(
            color: Color.lerp(
              const Color(0x14FFFFFF),
              habit.icon.withValues(alpha: 0.28),
              v,
            )!,
          ),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: iconFirst
              ? [icon, const SizedBox(width: 8), label]
              : [label, const SizedBox(width: 8), icon],
        ),
      ),
    );
  }
}

/// Places a chip so the side facing the circle touches [anchor], pointing
/// along [angle] (radians, 0 = right, clockwise), and keeps it on screen.
class OrbitChipDelegate extends SingleChildLayoutDelegate {
  OrbitChipDelegate({required this.anchor, required this.angle});

  final Offset anchor;
  final double angle;

  static const _margin = 10.0;
  static const _overlap = 10.0;

  @override
  BoxConstraints getConstraintsForChild(BoxConstraints constraints) {
    final c = math.cos(angle);
    final w = constraints.maxWidth;
    final room = c > 0.35
        ? w - anchor.dx - _margin + _overlap
        : c < -0.35
        ? anchor.dx - _margin + _overlap
        : w - 2 * _margin;
    return BoxConstraints(maxWidth: room.clamp(64.0, 190.0));
  }

  @override
  Offset getPositionForChild(Size size, Size childSize) {
    final dir = Offset(math.cos(angle), math.sin(angle));
    final touch = anchor - dir * _overlap;
    // The child's point at Alignment(-cos, -sin) lands on the anchor.
    final pin = Offset(
      childSize.width * (1 - dir.dx) / 2,
      childSize.height * (1 - dir.dy) / 2,
    );
    final p = touch - pin;
    return Offset(
      p.dx.clamp(_margin, math.max(_margin, size.width - childSize.width - _margin)),
      p.dy,
    );
  }

  @override
  bool shouldRelayout(OrbitChipDelegate old) =>
      old.anchor != anchor || old.angle != angle;
}
