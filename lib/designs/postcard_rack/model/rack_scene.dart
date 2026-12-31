import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/foundation.dart';
import 'package:flutter/scheduler.dart';
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart' show Curves;

import '../motion.dart';
import '../sounds.dart';
import 'card_art.dart';
import 'deck.dart';
import 'postcard.dart';
import 'space.dart';

enum RackPhase {
  browsing,

  // Taking a card out.
  lifting,
  opening,
  open,

  // Putting it back.
  closing,
  dropping,
}

/// Asks a painter for a new frame.
class RepaintSignal extends ChangeNotifier {
  void fire() => notifyListeners();
}

/// Everything that moves: the rack's spin, the cards loose in their baskets,
/// and the card that has been taken out.
class RackScene {
  RackScene(TickerProvider vsync, {required this.sounds, required this.reduceMotion}) {
    _ticker = vsync.createTicker(_tick);
    deck = Deck(
      onPhoto: (card) {
        _develop[card] = 0;
        _wake();
      },
      onLargePhoto: (card) {
        if (card != out || faces == null) return;
        faces!.front.dispose();
        faces!.front = deck.largeFront(card, pixelRatio);
        this.card.fire();
      },
    );
  }

  final PostcardRackSounds sounds;
  final bool reduceMotion;
  late final Deck deck;
  late final Ticker _ticker;
  final _random = math.Random(7);

  RackCamera camera = RackCamera(const Size(393, 852));
  double pixelRatio = 3;

  /// "24 postcards · side 1 of 4", or the open card and its side.
  late final status = ValueNotifier<String>(_rackStatus);
  final phase = ValueNotifier(RackPhase.browsing);

  /// Repaints of the rack and of the card held in front of it. The rack stands
  /// still while a card is being read, so it isn't painted again then.
  final rack = RepaintSignal();
  final card = RepaintSignal();

  // --- Rack ---

  double yaw = RackSize.restYaw;
  double _spin = 0;
  double? _yawTarget = RackSize.restYaw;
  double _settle = PostcardRackMotion.settle;
  bool _held = false;
  double _lastYaw = RackSize.restYaw;
  double _lastSpin = 0;
  double _sinceTick = 1;

  /// How fast the rack is turning, whether by hand or on its own.
  double get speed => _lastSpin;

  final _develop = List<double>.filled(postcards.length, 1);
  final _sway = List<double>.filled(postcards.length, 0);
  final _swaySpeed = List<double>.filled(postcards.length, 0);
  late final _stiffness = [for (final _ in postcards) 17 + _random.nextDouble() * 9];

  /// Nobody puts cards back perfectly straight.
  late final _shift = [for (final _ in postcards) (_random.nextDouble() - 0.5) * 7];
  late final _tilt = [for (final _ in postcards) (_random.nextDouble() - 0.5) * 0.022];

  /// 0 when a front has just got its photo, 1 when it has fully developed.
  double developOf(int card) => _develop[card];

  /// Direction each side faces, turning with the rack.
  double sideYaw(int side) => yaw + side * math.pi / 2;

  int get frontSide {
    final turns = ((RackSize.restYaw - yaw) / (math.pi / 2)).round();
    return turns % sideCount;
  }

  String get _rackStatus => '${postcards.length} postcards · side ${frontSide + 1} of $sideCount';

  /// The rack spins in from most of a turn away.
  void enter() {
    if (reduceMotion) return rack.fire();
    const from = 5.4;
    _settle = 3.1;
    yaw = _lastYaw = RackSize.restYaw + from;
    _spin = -_settle * from;
    _yawTarget = RackSize.restYaw;
    _wake();
  }

  /// A finger lands on the rack. Returns whether that stopped a spinning rack.
  bool grab() {
    final v = _lastSpin.abs();
    _held = true;
    _yawTarget = null;
    _spin = 0;
    if (v > 5) {
      sounds.play(RackSound.rattle, volume: v / 14);
      unawaited(HapticFeedback.mediumImpact());
    }
    _wake();
    return v > 1.2;
  }

  void dragBy(double dx) {
    yaw += dx * PostcardRackMotion.spinPerPixel / camera.scale;
    _wake();
  }

  void release(double velocity) {
    _held = false;
    _settle = PostcardRackMotion.settle;
    _spin = (velocity * PostcardRackMotion.spinPerPixel / camera.scale).clamp(-19.0, 19.0);
    final coast = yaw + _spin / _settle;
    const quarter = math.pi / 2;
    var side = ((coast - RackSize.restYaw) / quarter).round();
    // A short, quick flick still turns the rack by one side.
    final here = (yaw - RackSize.restYaw) / quarter;
    if (_spin.abs() > 2.2 && side == here.round() && (side - here) * _spin.sign < 0) {
      side += _spin.sign.toInt();
    }
    _yawTarget = RackSize.restYaw + side * quarter;
    _wake();
  }

  // --- Cards ---

  /// Where a card sits in its basket. [lift] slides it up and out.
  CardPose slotPose(int card, {double lift = 0}) {
    final side = card ~/ cardsPerSide;
    final row = (card % cardsPerSide) ~/ 2;
    final column = card % 2;
    final a = sideYaw(side);
    // Cards swing upright as the rack gets faster.
    final lean = RackSize.lean - math.min(0.13, _lastSpin * _lastSpin * 0.0011);
    final roll = _tilt[card] + _sway[card];
    const scale = RackSize.cardWidth / 250;
    final reach = cardSize.height * scale / 2 + lift * (RackSize.basketHeight + 6);
    final u = (column == 0 ? -1 : 1) * RackSize.half / 2 + _shift[card];
    final center = (
      x: u + math.sin(roll) * reach,
      y: RackSize.tiers[row] - 1.5 - math.cos(lean) * math.cos(roll) * reach,
      z: RackSize.half + RackSize.depth - 6 - math.sin(lean) * reach,
    );
    return CardPose(center: turn(center, a), yaw: a, lean: lean, roll: roll, scale: scale);
  }

  /// The frontmost card under [p], if any is turned towards the viewer.
  int? cardAt(Offset p) {
    final sides = [for (var s = 0; s < sideCount; s++) s]
      ..sort((a, b) => math.cos(sideYaw(b)).compareTo(math.cos(sideYaw(a))));
    for (final s in sides) {
      if (math.cos(sideYaw(s)) < 0.12) break;
      for (var i = s * cardsPerSide; i < (s + 1) * cardsPerSide; i++) {
        if (quadContains(camera.cardCorners(slotPose(i)), p)) return i;
      }
    }
    return null;
  }

  // --- The card that is out ---

  int? out;
  OpenFaces? faces;
  double _time = 0;
  double _flip = 0;
  double _flipSpeed = 0;
  double? _flipTarget = 0;
  double _pull = 0;
  double _pullSpeed = 0;
  bool _pulling = false;
  Offset _lean = Offset.zero;
  Offset _leanTarget = Offset.zero;
  double _bump = 0;
  CardPose? _from;

  final _sent = <int>{};
  NoteInk? _note;
  double _writing = 0;
  double _stamping = 0;

  /// 0 in the rack, 1 held up to the viewer.
  double get fly => switch (phase.value) {
    RackPhase.opening => PostcardRackMotion.flyCurve.transform(_part(PostcardRackMotion.fly)),
    RackPhase.open => 1,
    RackPhase.closing => 1 - PostcardRackMotion.flyCurve.transform(_part(PostcardRackMotion.fly)),
    _ => 0,
  };

  /// How far the card that is out has been slid up from its basket.
  double get lift => switch (phase.value) {
    RackPhase.lifting => PostcardRackMotion.liftCurve.transform(_part(PostcardRackMotion.lift)),
    RackPhase.dropping =>
      1 - PostcardRackMotion.dropCurve.transform(
        ((_time - PostcardRackMotion.hover) / PostcardRackMotion.drop).clamp(0.0, 1.0),
      ),
    _ => 1,
  };

  /// Whether the card that is out is still drawn between the rack's wires.
  bool get outInRack => phase.value == RackPhase.lifting || phase.value == RackPhase.dropping;

  bool get showsBack => math.cos(_flip) < 0;

  /// Where the finger pushes the card, -1..1 each way.
  Offset get pressure => _lean;

  NoteInk? get note => out == null || _sent.contains(out) ? null : _note;
  double get written => _writing;
  double get stamped => Curves.easeInCubic.transform(_stamping);
  bool get sent => _sent.contains(out);

  CardPose get outPose {
    final slot = slotPose(out!, lift: 1);
    switch (phase.value) {
      case RackPhase.opening:
        return slot.lerpTo(_heldPose, fly, arc: 16, sway: out!.isEven ? -0.05 : 0.05);
      case RackPhase.closing:
        return slot.lerpTo(_from!, fly, arc: 16, sway: out!.isEven ? -0.04 : 0.04);
      default:
        return _heldPose;
    }
  }

  CardPose get _heldPose => camera.openPose(
    yaw: _flip + _lean.dx * 0.13,
    lean: -_lean.dy * 0.1 - _bump * 0.05,
    roll: _pull * 0.00035,
    dy: _pull,
    grow: 1 - _pull.abs() * 0.0007 - _bump * 0.018,
  );

  bool outContains(Offset p) => out != null && quadContains(camera.cardCorners(outPose), p);

  void takeOut(int card) {
    if (phase.value != RackPhase.browsing) return;
    out = card;
    faces?.dispose();
    faces = deck.open(card, pixelRatio);
    _note = NoteInk(postcards[card]);
    _flip = _flipSpeed = _pull = _pullSpeed = _writing = _stamping = _bump = 0;
    _flipTarget = 0;
    _lean = _leanTarget = Offset.zero;
    sounds.play(RackSound.pull);
    unawaited(HapticFeedback.lightImpact());
    _to(RackPhase.lifting);
  }

  void putBack() {
    if (phase.value != RackPhase.open) return;
    _from = _heldPose;
    _leanTarget = Offset.zero;
    sounds
      ..stop(RackSound.write)
      ..play(RackSound.flip, volume: 0.7);
    unawaited(HapticFeedback.selectionClick());
    status.value = _rackStatus;
    _to(RackPhase.closing);
  }

  void turnOver() {
    if (phase.value != RackPhase.open) return;
    _flipTarget = ((_flipTarget ?? _flip) / math.pi).roundToDouble() * math.pi + math.pi;
    _wake();
  }

  void flipBy(double dx) {
    if (phase.value != RackPhase.open) return;
    _flipTarget = null;
    _turnTo(_flip + dx * PostcardRackMotion.flipPerPixel / camera.scale);
    _wake();
  }

  void flipRelease(double velocity) {
    _flipSpeed = (velocity * PostcardRackMotion.flipPerPixel / camera.scale).clamp(-26.0, 26.0);
    _flipTarget = ((_flip + _flipSpeed * 0.13) / math.pi).roundToDouble() * math.pi;
    _wake();
  }

  void pullBy(double dy) {
    if (phase.value != RackPhase.open) return;
    _pulling = true;
    // Down is where the card is going. Up it resists.
    _pull += _pull + dy < 0 ? dy * 0.3 : dy;
    _wake();
  }

  void pullRelease(double velocity) {
    _pulling = false;
    _pullSpeed = velocity;
    if (phase.value == RackPhase.open && _pull + velocity * 0.12 > 110) {
      putBack();
    } else {
      _wake();
    }
  }

  /// Tips the card towards the finger. Null when the finger is gone.
  void press(Offset? p) {
    if (p == null || phase.value != RackPhase.open) {
      _leanTarget = Offset.zero;
    } else {
      final middle = camera.project(_heldPose.center);
      final half = cardSize * camera.scale / 2;
      _leanTarget = Offset(
        ((p.dx - middle.dx) / half.width).clamp(-1.0, 1.0),
        ((p.dy - middle.dy) / half.height).clamp(-1.0, 1.0),
      );
    }
    _wake();
  }

  void _turnTo(double angle) {
    final before = showsBack;
    _flip = angle;
    if (before == showsBack) return;
    sounds.play(RackSound.flip, volume: 0.9);
    unawaited(HapticFeedback.selectionClick());
    if (!showsBack) sounds.stop(RackSound.write);
    _penDown = false;
    _describeOut();
  }

  void _describeOut() {
    final card = postcards[out!];
    status.value = '${card.place}, ${card.country} · the ${showsBack ? 'back' : 'front'}';
  }

  // --- Time ---

  bool _penDown = false;
  bool _rackStale = true;
  Duration _last = Duration.zero;

  double _part(double seconds) => (_time / seconds).clamp(0.0, 1.0);

  void _to(RackPhase next) {
    _time = 0;
    _rackStale = true;
    phase.value = next;
    _wake();
  }

  void _wake() {
    if (_ticker.isActive) return;
    _last = Duration.zero;
    unawaited(_ticker.start());
  }

  void _tick(Duration elapsed) {
    final frame = _last == Duration.zero ? 1 / 60 : (elapsed - _last).inMicroseconds / 1e6;
    _last = elapsed;
    // A dropped frame must not fling the cards about.
    final dt = math.min(frame, 1 / 20);
    const step = 1 / 240;
    final steps = math.max(1, (dt / step).round());
    var moving = false;
    for (var i = 0; i < steps; i++) {
      moving = _stepRack(dt / steps) | moving;
    }
    moving = _stepSway(dt) | moving;
    moving = _stepDevelop(dt) | moving;
    final before = phase.value;
    final busy = _stepOut(dt, steps);
    if (moving || outInRack || before != phase.value) _rackStale = true;
    if (_rackStale) rack.fire();
    _rackStale = false;
    if (out != null || before != phase.value) card.fire();
    if (!moving && !busy) _ticker.stop();
  }

  bool _stepRack(double dt) {
    final target = _yawTarget;
    if (target == null) return true;
    final away = target - yaw;
    if (away.abs() < 0.0004 && _spin.abs() < 0.004) {
      if (yaw != target) {
        yaw = target;
        _spin = 0;
      }
      if (phase.value == RackPhase.browsing) status.value = _rackStatus;
      return false;
    }
    _spin += (away * _settle * _settle - 2 * PostcardRackMotion.settleDamping * _settle * _spin) * dt;
    yaw += _spin * dt;
    // The label changes once the rack is as good as still.
    if (away.abs() < 0.02 && _spin.abs() < 0.12 && phase.value == RackPhase.browsing) {
      status.value = _rackStatus;
    }
    return true;
  }

  bool _stepSway(double dt) {
    final v = (yaw - _lastYaw) / dt;
    // Fingers report in bursts, so what they do is evened out a little.
    final speed = _held ? _lastSpin + (v - _lastSpin) * 0.5 : v;
    final jolt = ((speed - _lastSpin) / dt).clamp(-240.0, 240.0);
    _sinceTick += dt;
    const notch = math.pi / 14;
    if ((yaw / notch).floor() != (_lastYaw / notch).floor() && _sinceTick > 0.04) {
      _sinceTick = 0;
      sounds.play(RackSound.tick, volume: 0.14 + speed.abs() / 24);
      if (_held) unawaited(HapticFeedback.selectionClick());
    }
    _lastYaw = yaw;
    _lastSpin = speed.abs() < 0.002 ? 0 : speed;

    var busy = _held;
    if (reduceMotion) return busy;
    for (var i = 0; i < _sway.length; i++) {
      final k = _stiffness[i];
      _swaySpeed[i] += (-k * k * _sway[i] - 5.5 * _swaySpeed[i] - jolt * 0.34) * dt;
      _sway[i] = (_sway[i] + _swaySpeed[i] * dt).clamp(-0.13, 0.13);
      if (_sway[i].abs() > 0.0008 || _swaySpeed[i].abs() > 0.02) busy = true;
    }
    return busy;
  }

  bool _stepDevelop(double dt) {
    var busy = false;
    for (var i = 0; i < _develop.length; i++) {
      if (_develop[i] >= 1) continue;
      _develop[i] = math.min(1, _develop[i] + dt / 0.55);
      if (_develop[i] >= 1) {
        deck.developed(i);
      } else {
        busy = true;
      }
    }
    return busy;
  }

  bool _stepOut(double dt, int steps) {
    if (phase.value == RackPhase.browsing) return false;
    _time += dt;
    switch (phase.value) {
      case RackPhase.lifting:
        if (_time >= PostcardRackMotion.lift + PostcardRackMotion.hang) _to(RackPhase.opening);
      case RackPhase.opening:
        if (_time >= PostcardRackMotion.fly) {
          _describeOut();
          _to(RackPhase.open);
        }
      case RackPhase.closing:
        if (_time >= PostcardRackMotion.fly) _to(RackPhase.dropping);
      case RackPhase.dropping:
        if (_time >= PostcardRackMotion.hover + PostcardRackMotion.drop) _land();
      case RackPhase.open:
        return _stepHeld(dt, steps);
      case RackPhase.browsing:
        break;
    }
    return true;
  }

  void _land() {
    final card = out!;
    out = null;
    sounds.play(RackSound.drop);
    unawaited(HapticFeedback.mediumImpact());
    // The landing shakes the card, its neighbour and, faintly, the whole side.
    final side = card ~/ cardsPerSide;
    for (var i = side * cardsPerSide; i < (side + 1) * cardsPerSide; i++) {
      final near = i == card ? 1.0 : (i ~/ 2 == card ~/ 2 ? 0.45 : 0.18);
      _swaySpeed[i] += near * (i.isEven ? 1.1 : -1.1);
    }
    _to(RackPhase.browsing);
  }

  bool _stepHeld(double dt, int steps) {
    final h = dt / steps;
    var busy = _pulling || _flipTarget == null;
    for (var i = 0; i < steps; i++) {
      final target = _flipTarget;
      if (target != null) {
        const w = PostcardRackMotion.flip;
        _flipSpeed += ((target - _flip) * w * w - 2 * PostcardRackMotion.flipDamping * w * _flipSpeed) * h;
        _turnTo(_flip + _flipSpeed * h);
      }
      if (!_pulling) {
        _pullSpeed += (-_pull * 260 - _pullSpeed * 26) * h;
        _pull += _pullSpeed * h;
      }
    }
    if ((_flipTarget ?? _flip) != _flip) {
      if ((_flipTarget! - _flip).abs() < 0.0005 && _flipSpeed.abs() < 0.005) {
        _flip = _flipTarget!;
        _flipSpeed = 0;
      } else {
        busy = true;
      }
    }
    if (!_pulling && _pull.abs() < 0.05 && _pullSpeed.abs() < 0.5) {
      _pull = _pullSpeed = 0;
    } else {
      busy = true;
    }
    final follow = 1 - math.exp(-dt * 11);
    _lean += (_leanTarget - _lean) * follow;
    if ((_leanTarget - _lean).distance > 0.002) busy = true;
    if (_bump > 0) {
      _bump = math.max(0, _bump - dt / 0.22);
      busy = true;
    }
    return _stepPen(dt) || busy;
  }

  /// The first time a card is turned over, the note writes itself and the
  /// postmark comes down.
  bool _stepPen(double dt) {
    if (sent || !showsBack) return false;
    if (reduceMotion) {
      _sent.add(out!);
      return true;
    }
    final square = (math.cos(_flip) + 1).abs() < 0.12;
    if (_writing < 1) {
      if (!square) return true;
      if (!_penDown) {
        _penDown = true;
        sounds.play(RackSound.write);
      }
      _writing = math.min(1, _writing + dt / PostcardRackMotion.write);
      _time = 0;
      return true;
    }
    if (_time < PostcardRackMotion.stampDelay) return true;
    _stamping = math.min(1, _stamping + dt / PostcardRackMotion.stamp);
    if (_stamping >= 1) {
      _sent.add(out!);
      _bump = 1;
      sounds.play(RackSound.stamp);
      unawaited(HapticFeedback.heavyImpact());
    }
    return true;
  }

  void dispose() {
    _ticker.dispose();
    deck.dispose();
    faces?.dispose();
    status.dispose();
    phase.dispose();
    rack.dispose();
    card.dispose();
  }
}
