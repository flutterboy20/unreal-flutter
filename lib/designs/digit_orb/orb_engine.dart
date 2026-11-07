import 'dart:math' as math;

import 'package:flutter/animation.dart';
import 'package:flutter/foundation.dart';

import 'motion.dart';

/// One digit on the sphere, in unit-sphere coordinates.
class SpherePoint {
  SpherePoint(this.x, this.y, this.z, this.digit, this.size, this.delay, this.pull, this.scatter);

  final double x, y, z;
  final int digit;

  /// Glyph size jitter, ~0.75..1.15.
  final double size;

  /// Entrance delay, seconds.
  final double delay;

  /// How strongly the converge swirl pulls this digit inward, 0.35..1.
  final double pull;

  /// Entrance start radius (outside the sphere).
  final double scatter;
}

/// A burst spark, in px relative to the sphere centre.
class Spark {
  Spark(this.origin, this.velocity, this.born, this.life, this.size);

  final Offset origin;
  final Offset velocity;
  final double born;
  final double life;
  final double size;
}

/// Everything the sphere, orb, sparks and active code box need for one frame.
/// Driven by a raw ticker; listeners repaint every tick.
class OrbEngine extends ChangeNotifier {
  OrbEngine({int count = 470, int seed = 7}) : points = _fibonacci(count, seed);

  final List<SpherePoint> points;
  final List<Spark> sparks = [];
  final _rng = math.Random(11);

  /// Sphere radius in px, set by the painter so sparks start on the rim.
  double radius = 112;

  double time = 0;
  double _last = 0;

  /// Accumulated outward travel of the ambient dust, px; speeds up in bursts.
  double dust = 0;

  double rotY = 0.4;
  double rotX = baseTilt;
  static const baseTilt = 0.22;
  double _spinVelocity = 0;
  bool dragging = false;

  double? _burstAt;
  double _nextBurst = DigitOrbMotion.entrance + DigitOrbMotion.rest + 0.2;
  bool autoCycle = true;
  bool _rimSparks = false;

  double? _successAt;

  bool get bursting => _burstAt != null;
  bool get succeeded => _successAt != null;

  void tick(Duration elapsed) {
    time = elapsed.inMicroseconds / 1e6;
    final dt = (time - _last).clamp(0.0, 0.05);
    _last = time;

    if (!dragging) {
      rotY += (DigitOrbMotion.idleSpin + _spinBoost + _spinVelocity) * dt;
      _spinVelocity *= math.exp(-1.6 * dt);
      rotX += (baseTilt - rotX) * (1 - math.exp(-3 * dt));
    }

    final b = burstTime;
    if (b != null) {
      if (!_rimSparks && b >= DigitOrbMotion.orbToRim) {
        _rimSparks = true;
        _spawn(Offset(radius * 0.97, 0), 18, 60, 240);
      }
      if (b >= DigitOrbMotion.burst) {
        _burstAt = null;
        _nextBurst = time + DigitOrbMotion.rest;
      }
    } else if (autoCycle && !succeeded && time >= _nextBurst) {
      burst();
    }
    sparks.removeWhere((s) => time - s.born > s.life);
    dust += dt * (6 + 150 * energy);
    notifyListeners();
  }

  // ---------------------------------------------------------------- control

  void burst() {
    if (bursting || succeeded) return;
    _burstAt = time;
    _rimSparks = false;
    _spawn(Offset.zero, 12, 30, 140);
  }

  void pauseCycle() => autoCycle = false;

  void resumeCycle() {
    autoCycle = true;
    _nextBurst = math.max(_nextBurst, time + 0.8);
  }

  void success() {
    if (succeeded) return;
    _successAt = time;
    _burstAt = null;
    _spawn(Offset.zero, 26, 80, 320);
  }

  void reset() {
    _successAt = null;
    _nextBurst = time + DigitOrbMotion.rest;
  }

  void dragBy(Offset delta) {
    rotY += delta.dx / radius;
    rotX = (rotX + delta.dy / radius).clamp(-0.9, 0.9);
  }

  void release(double velocityX) {
    _spinVelocity = (velocityX / radius).clamp(-9.0, 9.0);
    // Touching the sphere resets the idle timer before the next burst.
    if (!bursting) _nextBurst = math.max(_nextBurst, time + DigitOrbMotion.rest);
  }

  void _spawn(Offset at, int n, double minV, double maxV) {
    for (var i = 0; i < n; i++) {
      final a = _rng.nextDouble() * math.pi * 2;
      final v = minV + _rng.nextDouble() * (maxV - minV);
      sparks.add(Spark(
        at + Offset(math.cos(a), math.sin(a)) * (_rng.nextDouble() * 10),
        Offset(math.cos(a), math.sin(a)) * v,
        time,
        0.9 + _rng.nextDouble() * 1.1,
        0.8 + math.pow(_rng.nextDouble(), 3) * 4.2,
      ));
    }
  }

  // ------------------------------------------------------------ timelines

  /// Seconds since the current burst began, or null.
  double? get burstTime => _burstAt == null ? null : time - _burstAt!;

  double? get successTime => _successAt == null ? null : time - _successAt!;

  /// 0â†’1 over the entrance.
  double get entrance => (time / DigitOrbMotion.entrance).clamp(0.0, 1.0);

  /// Ring draw-in, 0â†’1.
  double get ring => Curves.easeInOutCubic.transform(((time - 0.1) / 0.9).clamp(0.0, 1.0));

  double get _spinBoost {
    final s = successTime;
    if (s != null) return 5.0 * _bell(s / 1.4);
    final b = burstTime;
    if (b == null) return 0;
    return DigitOrbMotion.burstSpin * _bell(b / 1.6);
  }

  /// Light band: angle of the half-meridian (+Ï€/2 right edge â†’ âˆ’Ï€/2 left edge)
  /// and its strength.
  ({double angle, double strength}) get band {
    final s = successTime;
    double? u;
    if (s != null) {
      u = (s / DigitOrbMotion.successSweep).clamp(0.0, 1.0);
      if (s > DigitOrbMotion.successSweep) return (angle: 0, strength: 0);
    } else {
      final b = burstTime;
      if (b == null) return (angle: 0, strength: 0);
      final raw = (b - DigitOrbMotion.sweepStart) / DigitOrbMotion.sweep;
      if (raw < 0 || raw > 1) return (angle: 0, strength: 0);
      u = raw;
    }
    final e = Curves.easeInOutCubic.transform(u);
    final angle = (math.pi / 2 * 1.08) * (1 - 2 * e);
    final strength = _smooth(0, 0.1, u) * (1 - _smooth(0.82, 1, u));
    return (angle: angle, strength: strength);
  }

  /// Converge swirl strength 0..1.
  double get pull {
    final b = burstTime;
    if (b == null) return 0;
    final u = (b - DigitOrbMotion.convergeStart) / DigitOrbMotion.converge;
    if (u <= 0 || u >= 1) return 0;
    return math.pow(math.sin(math.pi * u), 1.4).toDouble();
  }

  /// Extra outward spread and brightness after success.
  double get bloom {
    final s = successTime;
    if (s == null) return 0;
    return Curves.easeOutCubic.transform((s / 0.6).clamp(0.0, 1.0));
  }

  /// Orb position (px from centre), scale and glow multiplier.
  ({Offset offset, double scale, double glow}) get orb {
    final ignite = Curves.easeOutBack.transform(((time - 1.0) / 0.6).clamp(0.0, 1.0));
    final breathe = 1 + 0.06 * math.sin(time * math.pi * 2 / 2.2);

    final s = successTime;
    if (s != null) {
      final flare = Curves.easeOutBack.transform(((s - 0.15) / 0.55).clamp(0.0, 1.0));
      return (offset: Offset.zero, scale: 1 + 1.75 * flare, glow: 1 + 0.6 * _bell(s / 0.8));
    }

    final b = burstTime;
    if (b == null) return (offset: Offset.zero, scale: ignite * breathe, glow: 1);

    final r = radius * 0.97;
    if (b < DigitOrbMotion.orbToRim) {
      final e = Curves.easeOutCubic.transform(b / DigitOrbMotion.orbToRim);
      return (offset: Offset(r * e, 0), scale: 1 + 0.25 * e, glow: 1 + 0.9 * e);
    }
    if (b < 1.3) {
      final u = (b - DigitOrbMotion.orbToRim) / (1.3 - DigitOrbMotion.orbToRim);
      final a = -u * math.pi * 1.55;
      final fade = 1 - Curves.easeIn.transform(u);
      return (
        offset: Offset(math.cos(a), math.sin(a)) * r,
        scale: 1.25 * (0.3 + 0.7 * fade) * fade.clamp(0.0, 1.0),
        glow: 1.9 - 0.9 * u,
      );
    }
    final reform = Curves.easeOutBack.transform(
      ((b - DigitOrbMotion.reform) / DigitOrbMotion.reformLength).clamp(0.0, 1.0),
    );
    return (offset: Offset.zero, scale: reform * breathe, glow: 1 + 0.5 * (1 - reform));
  }

  /// Check mark draw-in inside the flared orb, 0..1.
  double get check {
    final s = successTime;
    if (s == null) return 0;
    return Curves.easeInOutCubic.transform(((s - 0.55) / 0.4).clamp(0.0, 1.0));
  }

  /// How lit the active code box is: rises with the burst, falls with the reform.
  double get energy {
    if (succeeded) return 1;
    final b = burstTime;
    if (b == null) return 0;
    final rise = _smooth(0, 0.18, b);
    final fall = 1 - _smooth(DigitOrbMotion.reform, DigitOrbMotion.reform + 0.4, b);
    return rise * fall;
  }

  // ---------------------------------------------------------------- helpers

  static double _bell(double u) {
    if (u <= 0 || u >= 1) return 0;
    final s = math.sin(math.pi * u);
    return s * s;
  }

  static double _smooth(double a, double b, double x) {
    final t = ((x - a) / (b - a)).clamp(0.0, 1.0);
    return t * t * (3 - 2 * t);
  }

  static List<SpherePoint> _fibonacci(int n, int seed) {
    final rng = math.Random(seed);
    final golden = math.pi * (3 - math.sqrt(5));
    return List.generate(n, (i) {
      final y = 1 - (i + 0.5) / n * 2;
      final r = math.sqrt(1 - y * y);
      final a = golden * i + rng.nextDouble() * 0.25;
      return SpherePoint(
        math.cos(a) * r,
        y,
        math.sin(a) * r,
        rng.nextInt(10),
        0.75 + rng.nextDouble() * 0.4,
        rng.nextDouble() * 0.55,
        0.35 + rng.nextDouble() * 0.65,
        2.2 + rng.nextDouble() * 2.4,
      );
    });
  }
}
