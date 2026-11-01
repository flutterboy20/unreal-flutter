import 'dart:math' as math;

import 'package:flutter/foundation.dart';

import '../motion.dart';
import '../theme.dart';

/// Damped spring stepped by hand from the screen's ticker.
class PortalSpring {
  PortalSpring(this.stiffness, double dampingRatio, [this.x = 0])
    : _c = 2 * dampingRatio * math.sqrt(stiffness),
      target = x;

  final double stiffness;
  final double _c;
  double x;
  double v = 0;
  double target;

  void step(double dt) {
    // Sub-step so a dropped frame can't blow the spring up.
    var left = dt;
    while (left > 0) {
      final h = left > 1 / 120 ? 1 / 120 : left;
      v += (stiffness * (target - x) - _c * v) * h;
      x += v * h;
      left -= h;
    }
  }
}

/// One ball bouncing on the floor (y = -1) of the box. Its height follows a
/// gravity arc, slow at the top and fast at the floor, and it squashes on
/// landing and stretches a little as it flies.
class PortalBall {
  PortalBall({
    required this.x,
    required this.z,
    required this.radius,
    required this.lift,
    required this.period,
    this.phase = 0,
  });

  final double x;
  final double z;
  final double radius;

  /// Apex height above the resting position.
  final double lift;

  /// Seconds per bounce.
  final double period;

  /// Progress through the current bounce, 0 at the floor, 0.5 at the apex.
  double phase;

  /// Entrance scale, 0..1.
  final grow = PortalSpring(GyroPortalMotion.ballGrowStiffness, GyroPortalMotion.ballGrowDamping);

  /// Extra lift from a tap, as a fraction of [lift].
  final kick = PortalSpring(GyroPortalMotion.kickStiffness, GyroPortalMotion.kickDamping);

  double y = -1;
  double r = 0;
  double squash = 1;

  /// Seconds since the last landing, for the floor ripple.
  double sinceLanding = 10;

  /// Advances the bounce; true on the frame the ball lands.
  bool step(double dt, double open) {
    grow.step(dt);
    kick.step(dt);
    phase += dt / period;
    sinceLanding += dt;
    final landed = phase >= 1;
    if (landed) {
      phase -= 1;
      sinceLanding = 0;
    }

    final p = phase;
    final arc = 1 - (2 * p - 1) * (2 * p - 1);
    // Speed is 1 at the floor and 0 at the apex; contact is the moment of impact.
    final speed = (2 * p - 1).abs();
    final contact = math.exp(-math.pow(math.min(p, 1 - p) / GyroPortalMotion.contactWidth, 2));
    squash = 1 + GyroPortalMotion.stretch * speed * speed - GyroPortalMotion.squash * contact;
    r = radius * math.max(0.0, grow.x) * open;
    // A tap can kick it high, but never through the ceiling.
    y = math.min(-1 + r * squash + lift * (1 + kick.x) * arc * open, 0.94 - r * squash);
    return landed;
  }
}

/// Everything the scene shader, rim and labels read each frame.
class PortalRig extends ChangeNotifier {
  double eyeX = 0;
  double eyeY = 0;
  double depth = 0.02;
  double time = 0;
  double glow = 0;

  /// Rim trace-in, 0..1.
  double trace = 0;

  /// Front ball (lilac, near the window) and back ball (blue, deep in the
  /// box), bouncing out of step so one rises while the other falls.
  final balls = [
    PortalBall(x: -0.2, z: -0.62, radius: 0.24, lift: 0.9, period: GyroPortalMotion.bouncePeriod, phase: 0.5),
    PortalBall(x: 0.19, z: -1.22, radius: 0.28, lift: 1.0, period: GyroPortalMotion.bouncePeriod, phase: 0.02),
  ];

  /// Ball centre xyz, radius, then squash, per ball, in shader order.
  final ballData = Float64List(10);

  /// Floor ripple per ball: x, z, seconds since landing, strength.
  final rings = Float64List(8);

  void tick() {
    for (var i = 0; i < balls.length; i++) {
      final b = balls[i];
      ballData.setAll(i * 5, [b.x, b.y, b.z * depth / GyroPortalSpace.depth, b.r, b.squash]);
      rings.setAll(i * 4, [b.x, b.z * depth / GyroPortalSpace.depth, b.sinceLanding, b.r > 0.01 ? 1 : 0]);
    }
    notifyListeners();
  }

  /// Where a point [depthBehind] units behind the window lands on it, as an
  /// offset in box units, and how much it shrinks.
  (double dx, double dy, double scale) parallax(double depthBehind) {
    const f = GyroPortalSpace.eyeDistance;
    final k = depthBehind / (f + depthBehind);
    return (eyeX * k, eyeY * k, f / (f + depthBehind));
  }
}
