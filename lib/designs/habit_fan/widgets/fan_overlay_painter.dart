import 'dart:math' as math;

import 'package:flutter/rendering.dart';

import '../data.dart';
import '../theme.dart';
import 'habit_glyph.dart';

/// One habit-toggle burst: glyphs fly out from [origin] (screen space).
class Burst {
  Burst(this.origin, this.habit, this.startMs, int seed)
    : _rand = math.Random(seed);

  final Offset origin;
  final Habit habit;
  final int startMs;
  final math.Random _rand;

  late final particles = List.generate(9, (i) {
    final a = -math.pi / 2 + (i / 9 - 0.5) * math.pi * 1.6 + _rand.nextDouble() * 0.3;
    return (
      angle: a,
      speed: 60 + _rand.nextDouble() * 70,
      spin: (_rand.nextDouble() - 0.5) * 3,
      size: 7 + _rand.nextDouble() * 6,
    );
  });
}

/// Today's breathing halo and habit bursts, above the fan.
class FanOverlayPainter extends CustomPainter {
  FanOverlayPainter({
    required this.today,
    required this.todayRadius,
    required this.haloAlpha,
    required this.breath,
    required this.bursts,
    required this.nowMs,
    required this.burstMs,
    super.repaint,
  });

  /// Today's centre and radius on screen.
  final Offset today;
  final double todayRadius;
  final double haloAlpha;

  /// 0–1 breathing phase.
  final double breath;
  final List<Burst> bursts;
  final int nowMs;
  final int burstMs;

  static final _halo = Paint()
    ..style = PaintingStyle.stroke
    ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 5);

  @override
  void paint(Canvas canvas, Size size) {
    if (haloAlpha > 0.01) {
      final b = 0.5 - 0.5 * math.cos(breath * 2 * math.pi);
      _halo
        ..strokeWidth = 3 + 3 * b
        ..color = HabitFanColors.lime.withValues(alpha: haloAlpha * (0.16 + 0.22 * b));
      canvas.drawCircle(today, todayRadius + 3 + 3 * b, _halo);
    }

    for (final burst in bursts) {
      final t = ((nowMs - burst.startMs) / burstMs).clamp(0.0, 1.0);
      if (t >= 1) continue;
      final ease = 1 - math.pow(1 - t, 3).toDouble();
      for (final p in burst.particles) {
        final d = Offset(math.cos(p.angle), math.sin(p.angle)) * (p.speed * ease);
        final fall = Offset(0, 40 * t * t);
        final alpha = (1 - t) * (t < 0.1 ? t / 0.1 : 1);
        HabitGlyphs.paint(
          canvas,
          burst.habit,
          burst.origin + d + fall,
          p.size * (1 - 0.4 * t),
          burst.habit.icon.withValues(alpha: alpha),
          rotation: p.spin * t,
        );
      }
    }
  }

  @override
  bool shouldRepaint(FanOverlayPainter old) => true;
}
