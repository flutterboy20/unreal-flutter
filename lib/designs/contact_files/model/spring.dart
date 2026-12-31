import 'dart:math' as math;

/// A damped spring, solved exactly, so it is stable at any frame rate.
class Spring {
  Spring([this.x = 0]);

  double x;
  double v = 0;

  void step(double target, double dt, (double, double) spring) {
    final (w, z) = spring;
    final d = x - target;
    if (z < 1) {
      final damped = w * math.sqrt(1 - z * z);
      final e = math.exp(-z * w * dt), c = math.cos(damped * dt), s = math.sin(damped * dt);
      final b = (v + z * w * d) / damped;
      x = target + e * (d * c + b * s);
      v = e * ((b * damped - z * w * d) * c - (d * damped + z * w * b) * s);
    } else {
      final e = math.exp(-w * dt), b = v + w * d;
      x = target + (d + b * dt) * e;
      v = (b - w * (d + b * dt)) * e;
    }
  }

  void jump(double to) {
    x = to;
    v = 0;
  }

  /// Lands on [target] once it is within [eps] of it and nearly still.
  bool settle(double target, [double eps = 0.001]) {
    if ((x - target).abs() > eps || v.abs() > eps * 12) return false;
    jump(target);
    return true;
  }
}

double mix(double a, double b, double t) => a + (b - a) * t;
