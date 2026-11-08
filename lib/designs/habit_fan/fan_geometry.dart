import 'dart:math' as math;
import 'dart:ui';

import 'data.dart';
import 'theme.dart';

/// Where everything on the fan sits for a given screen size and dial
/// position, plus the zoom camera. "World" is the fan at scale 1.
class FanGeometry {
  FanGeometry({
    required this.size,
    required this.dial,
    this.focusWorld,
    this.focusT = 0,
  });

  final Size size;

  /// Week column at the top of the dial (fractional while turning).
  final double dial;

  /// Centre of the focused day in world space.
  final Offset? focusWorld;

  /// 0 = whole fan, 1 = zoomed into the focused day.
  final double focusT;

  static const step = HabitFanSpace.stepDeg * math.pi / 180;

  /// Pivot sits below the screen; the fan's visual middle lands mid-screen.
  Offset get pivot => Offset(size.width / 2, size.height / 2 + 347);

  /// Where the focused day lands on screen when zoomed.
  Offset get focusTarget => Offset(size.width / 2, size.height * 0.53);

  double columnAngle(double week) => (week - dial) * step;

  double rowRadius(int weekday) =>
      HabitFanSpace.r0 + weekday * HabitFanSpace.dr;

  Offset polar(double angle, double radius) =>
      pivot + Offset(math.sin(angle), -math.cos(angle)) * radius;

  Offset dayWorld(int index) =>
      polar(columnAngle((index ~/ 7).toDouble()), rowRadius(index % 7));

  // Camera ------------------------------------------------------------------

  double get scale => lerpDouble(1, HabitFanSpace.zoom, focusT)!;

  Offset _anchor() => focusWorld == null
      ? Offset.zero
      : Offset.lerp(focusWorld, focusTarget, focusT)!;

  Offset toScreen(Offset world) {
    final f = focusWorld;
    if (f == null || focusT == 0) return world;
    return (world - f) * scale + _anchor();
  }

  Offset toWorld(Offset screen) {
    final f = focusWorld;
    if (f == null || focusT == 0) return screen;
    return (screen - _anchor()) / scale + f;
  }

  /// Applies the camera to [canvas], so painting happens in world space.
  void applyCamera(Canvas canvas) {
    final f = focusWorld;
    if (f == null || focusT == 0) return;
    final a = _anchor();
    canvas
      ..translate(a.dx, a.dy)
      ..scale(scale)
      ..translate(-f.dx, -f.dy);
  }

  // Hit testing (world space) -----------------------------------------------

  /// Day index under [world], or null.
  int? dayAt(Offset world) {
    final v = world - pivot;
    final r = v.distance;
    final row = ((r - HabitFanSpace.r0) / HabitFanSpace.dr).round();
    if (row < 0 || row > 6) return null;
    final angle = math.atan2(v.dx, -v.dy);
    final week = (angle / step + dial).round();
    if (week < 0 || week >= HabitCalendar.weeks) return null;
    final index = week * 7 + row;
    final hit = HabitFanSpace.dayRadius + 6;
    return (dayWorld(index) - world).distance <= hit ? index : null;
  }

  /// Month (1–12) whose pill is under [world], or null.
  int? pillAt(Offset world) {
    for (var m = 1; m <= 12; m++) {
      final a = columnAngle(HabitCalendar.pillPosition(m));
      if (a.abs() > math.pi / 2) continue;
      final c = polar(a, HabitFanSpace.pillRadius);
      if ((c - world).distance < 26) return m;
    }
    return null;
  }
}
