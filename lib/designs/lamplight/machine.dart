import 'dart:math' as math;
import 'dart:ui';

import 'package:flutter/animation.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/scheduler.dart';

import 'motion.dart';
import 'theme.dart';

/// A damped spring, stepped by [LampMachine].
class Spring {
  Spring(this.value, {required this.omega, required this.ratio, this.rest = 0.05})
    : target = value;

  double value;
  double target;
  double velocity = 0;

  /// Angular frequency: higher is snappier.
  double omega;
  double ratio;

  /// How close counts as arrived.
  final double rest;

  bool get settled =>
      (value - target).abs() < rest && velocity.abs() < rest * 20;

  void step(double dt) {
    velocity += (omega * omega * (target - value) - 2 * ratio * omega * velocity) * dt;
    value += velocity * dt;
  }

  void jump(double to) {
    value = target = to;
    velocity = 0;
  }

  void settle() => jump(target);
}

/// The physical typewriter: carriage, hammer, paper feed and lamp. One ticker
/// drives all of it and stops when nothing moves. Painters repaint from this.
class LampMachine extends ChangeNotifier {
  LampMachine(TickerProvider vsync) {
    _ticker = vsync.createTicker(_tick);
  }

  late final Ticker _ticker;
  Duration _last = Duration.zero;

  /// Carriage center, x.
  final carriage = Spring(0, omega: _snappy, ratio: 0.82);
  static const _snappy = 46.0;

  /// Line the machine is on, in rows. Overshoots a touch when paper feeds.
  final feed = Spring(0, omega: 58, ratio: 0.62, rest: 0.002);

  /// Beam lean, radians. Lags behind the carriage.
  final tilt = Spring(0, omega: 17, ratio: 0.38, rest: 0.0008);

  /// Paper pulled up by the finger, px, zero or negative.
  final pull = Spring(0, omega: 26, ratio: 0.72);

  /// Paper rolled back to read earlier lines, px, zero or positive.
  final scroll = Spring(0, omega: 26, ratio: 1);

  /// Carriage squash while it is held.
  final press = Spring(0, omega: 34, ratio: 0.6, rest: 0.004);

  /// Which filed page stands at the front of the box, as a fraction.
  final scrub = Spring(0, omega: 19, ratio: 0.86, rest: 0.002);

  /// Closes the hole a removed page leaves behind.
  final gap = Spring(0, omega: 17, ratio: 0.8, rest: 0.002);

  /// Sideways throw of the front page, px.
  final toss = Spring(0, omega: 22, ratio: 0.8);

  /// [bodyDark] for widgets, so they rebuild only while the lamp switches.
  final night = ValueNotifier<double>(0);

  /// Rail center, y. Set by the screen.
  double railY = 0;

  double _strikeT = LamplightMotion.strikeEnd;
  double? _nextX;
  double _bellT = 1000;
  bool dragging = false;
  double _lastX = 0;

  bool _lampOn = false;
  bool get lampOn => _lampOn;
  double _lampT = 10000;
  double _darkFrom = 0, _glowFrom = 0;

  double _dark = 0, _glow = 0;

  /// Night amount, 0..1.
  double get dark => _dark;

  /// Lamp power, 0..1.
  double get glow => _glow;

  /// The machine's own body changes color faster than the room does.
  double get bodyDark => Curves.easeOut.transform((_dark * 1.8).clamp(0.0, 1.0));

  /// How far the hammer is raised: 1 on the paper, 0 at rest, below 0 while
  /// it drops past its rest position.
  double get hammer {
    final t = _strikeT;
    if (t < LamplightMotion.strikeUp) {
      return Curves.easeOut.transform(t / LamplightMotion.strikeUp);
    }
    if (t < LamplightMotion.strikeHold) return 1;
    if (t >= LamplightMotion.strikeEnd) return 0;
    final d = (t - LamplightMotion.strikeHold) / 1000;
    return math.exp(-d * 26) * math.cos(d * 42);
  }

  /// The newest letter shows once the hammer has touched the paper.
  bool get inked => _strikeT >= LamplightMotion.strikeUp;

  /// Red LED flash when the line ends, 0..1.
  double get bell => (1 - _bellT / 420).clamp(0.0, 1.0);

  Offset get lamp => Offset(
    carriage.value,
    railY - LamplightGeo.capsuleSize.height / 2 + 1,
  );

  /// Key pressed: hit the paper at [x], then step on to [next].
  void strike(double x, double next, double row) {
    _tighten();
    carriage.target = x;
    // A hit at the current column lands where the carriage already stands.
    if ((carriage.value - x).abs() < LamplightGeo.cell * 1.5) carriage.value = x;
    feed.target = row;
    scroll.target = 0;
    _strikeT = 0;
    _nextX = next;
    wake();
  }

  /// Move without hitting the paper: space, backspace, new line.
  void step(double x, double row) {
    _tighten();
    _nextX = null;
    carriage.target = x;
    feed.target = row;
    scroll.target = 0;
    wake();
  }

  void _tighten() {
    carriage
      ..omega = _snappy
      ..ratio = 0.82;
  }

  /// Let go of the carriage: it swings back to [x] on a loose spring, and the
  /// light swings with it.
  void release(double x, double velocity) {
    dragging = false;
    _nextX = null;
    carriage
      ..omega = 13
      ..ratio = 0.42
      ..velocity = velocity.clamp(-2600.0, 2600.0)
      ..target = x;
    wake();
  }

  /// Glide without the typewriter snap, for moves between screens.
  void glide(double x) {
    _nextX = null;
    carriage
      ..omega = 15
      ..ratio = 0.95
      ..target = x;
    wake();
  }

  void ringBell() {
    _bellT = 0;
    wake();
  }

  void setLamp(bool on, {bool instant = false}) {
    if (on == _lampOn && !instant) return;
    _lampOn = on;
    _darkFrom = _dark;
    _glowFrom = _glow;
    _lampT = instant ? 10000 : 0;
    _updateLamp();
    wake();
  }

  void _updateLamp() {
    final t = _lampT;
    if (_lampOn) {
      final fall = Curves.easeInOut.transform((t / LamplightMotion.nightFall).clamp(0.0, 1.0));
      _dark = lerpDouble(_darkFrom, 1, fall)!;
      final g = _catch((t - LamplightMotion.lampDelay) / LamplightMotion.lampCatch);
      _glow = lerpDouble(_glowFrom, 1, g)!;
    } else {
      _glow = _glowFrom * (1 - Curves.easeOut.transform((t / 130).clamp(0.0, 1.0)));
      final rise = Curves.easeInOut.transform(((t - 90) / LamplightMotion.nightFall).clamp(0.0, 1.0));
      _dark = _darkFrom * (1 - rise);
    }
    _publishNight();
  }

  void _publishNight() => night.value = bodyDark;

  /// A cold bulb: two stutters, then it swells to full.
  static double _catch(double t) {
    if (t <= 0) return 0;
    if (t >= 1) return 1;
    const keys = [
      (0.0, 0.0), (0.05, 0.5), (0.14, 0.1), (0.22, 0.62), (0.30, 0.3), (1.0, 1.0), //
    ];
    for (var i = 1; i < keys.length; i++) {
      final (t1, v1) = keys[i];
      if (t > t1) continue;
      final (t0, v0) = keys[i - 1];
      final f = (t - t0) / (t1 - t0);
      return v0 + (v1 - v0) * (i == keys.length - 1 ? Curves.easeOutCubic.transform(f) : f);
    }
    return 1;
  }

  /// Light on the paper at [p], 0..1. Mirrors `beam` in lamp.frag.
  double lightAt(Offset p) {
    if (_glow <= 0.001) return 0;
    final l = lamp;
    var dx = p.dx - l.dx, dy = p.dy - l.dy;
    final c = math.cos(tilt.value), s = math.sin(tilt.value);
    (dx, dy) = (c * dx + s * dy, -s * dx + c * dy);
    final up = -dy;
    if (up <= 0) return 0;
    final r = math.sqrt(dx * dx + dy * dy) / (122 * (0.35 + 0.65 * _glow));
    final fall = math.min(1.0, 1.07 / (1 + math.pow(r, 2.35)));
    final a = math.atan2(math.max(dx.abs() - 14, 0), up);
    final e = ((a - 0.98) / 0.29).clamp(0.0, 1.0);
    return fall * (1 - e * e * (3 - 2 * e)) * _glow;
  }

  late final _springs = [carriage, feed, tilt, pull, scroll, press, scrub, gap, toss];

  /// Starts the ticker if something has to move.
  void wake() {
    if (!_ticker.isActive) {
      _last = Duration.zero;
      _lastX = carriage.value;
      _ticker.start();
    }
    notifyListeners();
  }

  void _tick(Duration now) {
    final ms = math.min((now - _last).inMicroseconds / 1000, 64.0);
    _last = now;

    _strikeT = math.min(_strikeT + ms, LamplightMotion.strikeEnd);
    if (_nextX != null && _strikeT >= LamplightMotion.strikeHold) {
      carriage.target = _nextX!;
      _nextX = null;
    }
    _bellT = math.min(_bellT + ms, 1000);
    if (_lampT < 10000) {
      _lampT = math.min(_lampT + ms, 10000);
      _updateLamp();
      if (_lampT > LamplightMotion.lampDelay + LamplightMotion.lampCatch) _lampT = 10000;
    }

    final steps = (ms / 4).ceil();
    final dt = ms / 1000 / math.max(steps, 1);
    for (var i = 0; i < steps; i++) {
      for (final s in _springs) {
        if (dragging && identical(s, carriage)) continue;
        s.step(dt);
      }
    }
    // The beam trails the carriage, however it is being moved.
    final speed = ms > 0 ? (carriage.value - _lastX) / ms * 1000 : 0.0;
    _lastX = carriage.value;
    tilt.target = dragging || !carriage.settled ? (-speed * 0.00026).clamp(-0.3, 0.3) : 0;

    var idle =
        !dragging &&
        _strikeT >= LamplightMotion.strikeEnd &&
        _nextX == null &&
        _bellT >= 420 &&
        _lampT >= 10000;
    for (final s in _springs) {
      if (s.settled) {
        if (!dragging || !identical(s, carriage)) s.settle();
      } else {
        idle = false;
      }
    }
    if (idle) _ticker.stop();
    notifyListeners();
  }

  @override
  void dispose() {
    _ticker.dispose();
    night.dispose();
    super.dispose();
  }
}
