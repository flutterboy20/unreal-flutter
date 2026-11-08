import 'dart:math' as math;

import 'package:flutter/animation.dart';
import 'package:flutter/rendering.dart';

import '../data.dart';
import '../fan_geometry.dart';
import '../theme.dart';
import 'habit_glyph.dart';

/// Lays out text once per (text, color, alpha step) and reuses it.
class FanTextCache {
  final _cache = <String, TextPainter>{};

  void clear() {
    for (final p in _cache.values) {
      p.dispose();
    }
    _cache.clear();
  }

  TextPainter get(String text, TextStyle style, Color color, double alpha) {
    final step = (alpha.clamp(0.0, 1.0) * 24).round();
    final key = '$text|${color.toARGB32()}|$step|${style.fontSize}';
    return _cache[key] ??= TextPainter(
      text: TextSpan(
        text: text,
        style: style.copyWith(color: color.withValues(alpha: step / 24)),
      ),
      textDirection: TextDirection.ltr,
    )..layout();
  }
}

/// Animated inputs for the focused day.
class FocusRing {
  const FocusRing({
    required this.index,
    required this.weights,
    required this.draw,
  });

  final int index;

  /// Animated 0–1 weight per habit (done = 1).
  final Map<Habit, double> weights;

  /// Ring draw-on progress.
  final double draw;
}

/// Paints the whole fan in world space, through the zoom camera.
class FanPainter extends CustomPainter {
  FanPainter({
    required this.geometry,
    required this.log,
    required this.text,
    required this.enter,
    required this.focus,
    required this.highlightMonth,
    required this.fadingMonth,
    required this.highlight,
    super.repaint,
  });

  final FanGeometry geometry;
  final HabitLog log;
  final FanTextCache text;
  final double enter;
  final FocusRing? focus;
  final int? highlightMonth;
  final int? fadingMonth;
  final double highlight;

  static const _visible = 1.75;
  static final _paint = Paint()..isAntiAlias = true;
  static final _line = Paint()
    ..style = PaintingStyle.stroke
    ..isAntiAlias = true;

  static double _iv(double t, double a, double b, [Curve c = Curves.linear]) =>
      c.transform(((t - a) / (b - a)).clamp(0.0, 1.0));

  late final double _dim = 1 - (1 - HabitFanColors.dimAlpha) * geometry.focusT;
  late final double _px = 1 / geometry.scale;

  /// Column angle including the deal-in.
  double _angle(int week) {
    final target = geometry.columnAngle(week.toDouble());
    if (enter >= 1) return target;
    final lag = ((week - geometry.dial).abs() * 0.006).clamp(0.0, 0.12);
    return target * _iv(enter, 0.04 + lag, 0.62 + lag, Curves.easeOutCubic);
  }

  double _dayPop(int week, int row) {
    if (enter >= 1) return 1;
    final lag = ((week - geometry.dial).abs() * 0.005).clamp(0.0, 0.1);
    final a = 0.18 + row * 0.045 + lag;
    return _iv(enter, a, a + 0.32, Curves.easeOutBack);
  }

  @override
  void paint(Canvas canvas, Size size) {
    canvas.save();
    geometry.applyCamera(canvas);

    final angles = <int, double>{};
    var lo = double.infinity, hi = -double.infinity;
    for (var w = 0; w < HabitCalendar.weeks; w++) {
      final a = _angle(w);
      if (a.abs() > _visible) continue;
      angles[w] = a;
      lo = math.min(lo, a);
      hi = math.max(hi, a);
    }

    _paintArcs(canvas, lo, hi);
    for (final e in angles.entries) {
      _paintColumn(canvas, e.key, e.value);
    }
    _paintPills(canvas);
    _paintYear(canvas);
    if (focus != null) _paintFocused(canvas, focus!);

    canvas.restore();
  }

  void _paintArcs(Canvas canvas, double lo, double hi) {
    if (lo > hi) return;
    final pivot = geometry.pivot;
    final reveal = _iv(enter, 0.3, 0.8);
    if (reveal == 0) return;
    _line
      ..strokeWidth = 1
      ..color = HabitFanColors.arc.withValues(alpha: reveal * _dim);
    for (var row = 0; row < 7; row++) {
      final r = geometry.rowRadius(row);
      canvas.drawArc(
        Rect.fromCircle(center: pivot, radius: r),
        -math.pi / 2 + lo,
        hi - lo,
        false,
        _line,
      );
    }
  }

  void _paintColumn(Canvas canvas, int week, double angle) {
    final first = week * 7;
    final today = HabitCalendar.todayIndex;
    final allFuture = first > today;
    final colAlpha = (allFuture ? HabitFanColors.futureAlpha : 1.0) * _dim;
    final appear = _iv(enter, 0.0, 0.25);
    final r0 = geometry.rowRadius(0), r6 = geometry.rowRadius(6);
    const R = HabitFanSpace.dayRadius;

    canvas
      ..save()
      ..translate(geometry.pivot.dx, geometry.pivot.dy)
      ..rotate(angle);

    // Outline.
    const w = HabitFanSpace.columnWidth;
    _line
      ..strokeWidth = 0.9
      ..color = (log.weekHasHabits(week)
              ? HabitFanColors.weekPink
              : HabitFanColors.outline)
          .withValues(alpha: colAlpha * appear * 0.9);
    canvas.drawRRect(
      RRect.fromLTRBR(
        -w / 2,
        -(r6 + R + 9),
        w / 2,
        -(r0 - R - 9),
        const Radius.circular(HabitFanSpace.columnRadius),
      ),
      _line,
    );

    // Spine.
    _line
      ..strokeWidth = 1
      ..color = HabitFanColors.spine.withValues(alpha: colAlpha * appear);
    canvas.drawLine(Offset(0, -r0), Offset(0, -r6), _line);

    for (var row = 0; row < 7; row++) {
      final index = first + row;
      if (focus?.index == index) continue;
      final pop = _dayPop(week, row);
      if (pop <= 0) continue;
      final future = index > today;
      final alpha = (future ? HabitFanColors.futureAlpha : 1.0) * _dim;
      _paintDay(canvas, index, Offset(0, -geometry.rowRadius(row)), pop, alpha);
    }
    canvas.restore();
  }

  Color _fill(int index) {
    final month = HabitCalendar.dateOf(index).month;
    if (month == highlightMonth) {
      return Color.lerp(HabitFanColors.day, HabitFanColors.olive, highlight)!;
    }
    if (month == fadingMonth) {
      return Color.lerp(HabitFanColors.olive, HabitFanColors.day, highlight)!;
    }
    return HabitFanColors.day;
  }

  void _paintDay(
    Canvas canvas,
    int index,
    Offset c,
    double pop,
    double alpha, {
    double glyphAlpha = 1,
  }) {
    const R = HabitFanSpace.dayRadius;
    final r = R * pop;
    canvas.drawCircle(c, r, _paint..color = _fill(index).withValues(alpha: alpha));

    final isToday = index == HabitCalendar.todayIndex;
    final ring = isToday ? HabitFanColors.textSoft : log.ringColor(index);
    if (ring != null) {
      _line
        ..strokeWidth = isToday ? 1.5 : 1.2
        ..color = ring.withValues(alpha: alpha * (isToday ? 1 : 0.85));
      canvas.drawCircle(c, r + 0.4, _line);
    }

    final label = text.get(
      '${HabitCalendar.dateOf(index).day}',
      HabitFanText.day,
      isToday ? HabitFanColors.lime : HabitFanColors.text,
      alpha,
    );
    canvas
      ..save()
      ..translate(c.dx, c.dy)
      ..scale(pop);
    label.paint(canvas, Offset(-label.width / 2, -label.height / 2 + 0.6));
    canvas.restore();

    if (glyphAlpha <= 0) return;
    for (final h in log.doneOn(index)) {
      final a = log.glyphAngle(index, h);
      final at = c + Offset(math.cos(a), math.sin(a)) * (r * 0.98);
      HabitGlyphs.paint(
        canvas,
        h,
        at,
        _glyphSize(h),
        h.icon.withValues(alpha: alpha * glyphAlpha),
      );
    }
  }

  void _paintPills(Canvas canvas) {
    final reveal = _iv(enter, 0.45, 0.85, Curves.easeOutCubic);
    if (reveal == 0) return;
    const size = HabitFanSpace.pillSize;
    for (var m = 1; m <= 12; m++) {
      final a = geometry.columnAngle(HabitCalendar.pillPosition(m));
      if (a.abs() > _visible) continue;
      final started = m <= HabitCalendar.dateOf(HabitCalendar.todayIndex).month;
      // Polish: a pill bumps as it crosses the top of the dial.
      final bump = 1 + 0.16 * (1 - (a.abs() / 0.07)).clamp(0.0, 1.0);
      final c = geometry.polar(a, HabitFanSpace.pillRadius + (1 - reveal) * 16);
      canvas
        ..save()
        ..translate(c.dx, c.dy)
        ..rotate(a)
        ..scale(bump * (0.6 + 0.4 * reveal));
      final rect = Rect.fromCenter(
        center: Offset.zero,
        width: size.width,
        height: size.height,
      );
      canvas.drawRRect(
        RRect.fromRectAndRadius(rect, Radius.circular(size.height / 2)),
        _paint
          ..color = (started ? HabitFanColors.lime : HabitFanColors.pillIdle)
              .withValues(alpha: reveal * _dim),
      );
      final t = text.get(
        HabitCalendar.months[m - 1],
        HabitFanText.pill,
        started ? HabitFanColors.limeInk : HabitFanColors.pillIdleText,
        reveal * _dim,
      );
      t.paint(canvas, Offset(-t.width / 2 + 0.6, -t.height / 2));
      canvas.restore();
    }
  }

  void _paintYear(Canvas canvas) {
    final reveal = _iv(enter, 0.5, 0.9, Curves.easeOutCubic);
    if (reveal == 0) return;
    final t = text.get('2026', HabitFanText.year, HabitFanColors.text, reveal * _dim);
    final c = geometry.pivot - Offset(0, HabitFanSpace.yearRadius - (1 - reveal) * 10);
    t.paint(canvas, c - Offset(t.width / 2, t.height / 2));
  }

  void _paintFocused(Canvas canvas, FocusRing f) {
    final c = geometry.dayWorld(f.index);
    final week = f.index ~/ 7;
    final angle = _angle(week);
    const R = HabitFanSpace.dayRadius;
    final t = geometry.focusT;

    canvas
      ..save()
      ..translate(c.dx, c.dy)
      ..rotate(angle * (1 - t));

    final future = f.index > HabitCalendar.todayIndex;
    final base = future ? lerpAlpha(HabitFanColors.futureAlpha, t) : 1.0;

    // Day without its fan ring; the segmented ring replaces it.
    canvas.drawCircle(
      Offset.zero,
      R,
      _paint..color = _fill(f.index).withValues(alpha: base),
    );
    final isToday = f.index == HabitCalendar.todayIndex;
    final label = text.get(
      '${HabitCalendar.dateOf(f.index).day}',
      HabitFanText.day,
      isToday ? HabitFanColors.lime : HabitFanColors.text,
      base,
    );
    label.paint(canvas, Offset(-label.width / 2, -label.height / 2 + 0.6));

    // Glyphs hand over to the chips.
    for (final h in log.doneOn(f.index)) {
      final a = log.glyphAngle(f.index, h);
      HabitGlyphs.paint(
        canvas,
        h,
        Offset(math.cos(a), math.sin(a)) * (R * 0.98),
        _glyphSize(h),
        h.icon.withValues(alpha: (1 - t * 1.6).clamp(0.0, 1.0)),
      );
    }

    _paintRing(canvas, f, isToday, R);
    canvas.restore();
  }

  static double lerpAlpha(double from, double t) => from + (1 - from) * t;

  static double _glyphSize(Habit h) => switch (h) {
    Habit.walk => 14,
    Habit.advent => 12.5,
    Habit.gym => 15,
  };

  void _paintRing(Canvas canvas, FocusRing f, bool isToday, double R) {
    final t = geometry.focusT;
    // Screen-space width: hairline on the fan, bold when zoomed.
    final width = (1.3 + 3.3 * t) * _px;
    final rect = Rect.fromCircle(center: Offset.zero, radius: R + width / 2);
    _line
      ..strokeWidth = width
      ..strokeCap = StrokeCap.round;

    final total = f.weights.values.fold<double>(0, (a, b) => a + b);
    if (total < 0.001) {
      if (isToday) {
        _line.color = HabitFanColors.textSoft;
        canvas.drawArc(rect, -math.pi / 2, 2 * math.pi * f.draw, false, _line);
      }
      _line.strokeCap = StrokeCap.butt;
      return;
    }

    final segments = f.weights.entries.where((e) => e.value > 0.001).toList();
    final gap = segments.length > 1 ? 0.16 * math.min(1, segments.length - 1) : 0.0;
    final usable = 2 * math.pi - gap * segments.length;
    var start = -math.pi / 2 + gap / 2;
    var drawn = 0.0;
    final limit = (2 * math.pi) * f.draw;
    for (final e in segments) {
      final sweep = usable * e.value / total;
      final visible = math.min(sweep, limit - drawn);
      if (visible > 0) {
        _line.color = e.key.ring;
        canvas.drawArc(rect, start, visible, false, _line);
      }
      drawn += sweep + gap;
      start += sweep + gap;
    }
    _line.strokeCap = StrokeCap.butt;
  }

  @override
  bool shouldRepaint(FanPainter old) => true;
}
