import 'dart:math' as math;

import 'package:flutter/foundation.dart';

/// Live values the character painter reads every frame. The screen's ticker
/// writes them and calls [tick]; nothing above the painter rebuilds.
class LookRig extends ChangeNotifier {
  /// Head turn, -1 (looking to screen left) .. 1 (screen right).
  double turn = 0;

  /// Nod, -1 (up) .. 1 (down).
  double pitch = 0;

  /// 1 open, 0 shut.
  double eyeOpen = 1;
  double sleep = 0;

  /// Wake-up pop, 1 right after waking, decays to 0.
  double pop = 0;

  /// Vertical cap offset in frame points; negative is up.
  double capLift = 0;

  /// Entrance: stroke trace and fill fade, 0..1.
  double trace = 0;
  double fill = 0;

  /// Seconds the snore loop has run.
  double snore = 0;

  void tick() => notifyListeners();
}

/// A damped spring stepped by the ticker.
class RigSpring {
  RigSpring(this.stiffness, this.damping, [this.x = 0]) : target = x;

  final double stiffness;
  final double damping;
  double x;
  double v = 0;
  double target;

  void step(double dt) {
    final c = 2 * damping * math.sqrt(stiffness);
    // Sub-step so a dropped frame can't blow the spring up.
    var left = dt;
    while (left > 0) {
      final h = left > 1 / 120 ? 1 / 120 : left;
      v += (stiffness * (target - x) - c * v) * h;
      x += v * h;
      left -= h;
    }
  }
}
