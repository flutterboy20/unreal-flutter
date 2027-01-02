/// A damped spring that can be given a new target at any moment.
class Spring {
  Spring(this.value, (double, double) tuning) : target = value, _f = tuning.$1, _d = tuning.$2;

  double value;
  double target;
  double velocity = 0;
  final double _f;
  final double _d;

  bool get still => velocity.abs() < 0.001 && (target - value).abs() < 0.0005;

  void step(double dt) {
    if (still) {
      value = target;
      velocity = 0;
      return;
    }
    const steps = 4;
    final h = dt / steps;
    for (var i = 0; i < steps; i++) {
      velocity += ((target - value) * _f * _f - 2 * _d * _f * velocity) * h;
      value += velocity * h;
    }
  }

  void jump(double to) {
    value = target = to;
    velocity = 0;
  }
}
