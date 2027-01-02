import 'dart:math' as math;
import 'dart:ui';

import 'package:flutter/foundation.dart';
import 'package:flutter/scheduler.dart';
import 'package:flutter/services.dart';

import '../motion.dart';
import '../sounds.dart';
import '../theme.dart';
import 'spring.dart';
import 'wallet.dart';

const _turn = math.pi * 2;

/// Where a card is right now, in card pixels around the front card's place.
class CardPose {
  const CardPose({
    this.offset = Offset.zero,
    this.scale = 1,
    this.spin = 0,
    this.tumble = 0,
    this.yaw = 0,
    this.height = 0,
  });

  final Offset offset;
  final double scale;

  /// Around the viewing axis, the horizontal axis and the vertical axis.
  final double spin;
  final double tumble;
  final double yaw;

  /// How far above the stack it is, 0..1. Sets its shadow.
  final double height;
}

class _Flight {
  _Flight({
    required this.from,
    required this.angle,
    required this.leanX,
    required this.leanY,
    required this.yaw,
    required this.apex,
    required this.length,
    required this.turns,
    required this.flips,
  });

  final Offset from;
  final double angle;
  final double leanX;
  final double leanY;
  final double yaw;
  final double apex;
  final double length;

  /// Signed full turns: clockwise when held on the left, like the reference.
  final int turns;
  final int flips;
  double time = 0;

  double get progress => (time / length).clamp(0.0, 1.0);
  bool get behind => progress >= CardTossMotion.rise + 0.02;
}

class DeckCard {
  DeckCard(this.index, int place)
    : card = wallet[index],
      slot = Spring(place.toDouble(), CardTossMotion.advance);

  final int index;
  final BankCard card;

  /// Place in the stack, 0 in front.
  final Spring slot;

  /// Distance below its place while the cards are dealt.
  final Spring deal = Spring(0, CardTossMotion.dealRise);
  double dealDelay = 0;

  // Held by a finger, or on the way back from it.
  final Spring x = Spring(0, CardTossMotion.settle);
  final Spring y = Spring(0, CardTossMotion.settle);
  final Spring angle = Spring(0, CardTossMotion.grab);
  final Spring leanX = Spring(0, CardTossMotion.settle);
  final Spring leanY = Spring(0, CardTossMotion.settle);
  Offset pivot = Offset.zero;

  /// Half turns around the vertical axis: odd shows the back.
  final Spring flip = Spring(0, CardTossMotion.flip);
  _Flight? _flight;

  bool get flying => _flight != null;

  /// Thrown, and still in front of the others.
  bool get above => _flight != null && !_flight!.behind;
}

/// A color spreading over the screen.
class Flood {
  Flood(this.silk);

  final SilkColors silk;
  double time = 0;

  double get amount {
    final t = (time / CardTossMotion.flood).clamp(0.0, 1.0);
    return t * (1.6 - 0.6 * t); // quick out of the stack, never quite stopping
  }
}

/// The stack of cards and everything that moves with it.
class Deck extends ChangeNotifier {
  Deck(TickerProvider vsync, {required this.sounds, required this.reduceMotion}) {
    _ticker = vsync.createTicker(_tick)..start();
  }

  final CardTossSounds sounds;
  final bool reduceMotion;
  late final Ticker _ticker;
  Duration _last = Duration.zero;

  /// Front to back.
  final List<DeckCard> order = [for (var i = 0; i < wallet.length; i++) DeckCard(i, i)];

  /// Thrown cards in front of the stack, oldest first.
  final List<DeckCard> _air = [];
  Iterable<DeckCard> get air => _air.where((c) => c.above);

  late final ValueNotifier<BankCard> front = ValueNotifier(order.first.card);

  SilkColors silk = wallet.first.silk;
  final List<Flood> floods = [];

  /// The stack giving way under a landing card.
  final Spring press = Spring(0, CardTossMotion.press);
  final Spring pull = Spring(0, CardTossMotion.pull);
  double ripple = 1;
  double time = 0;
  double _glint = 0;
  bool _held = false;
  bool _armed = false;

  /// 0..1 while a glint crosses the front card, else null.
  double? get glint {
    if (reduceMotion || _held) return null;
    final t = (_glint - CardTossMotion.glintEvery) / CardTossMotion.glintLength;
    return t < 0 ? null : t;
  }

  /// Cards come up from below the screen, the back one first.
  void dealIn() {
    for (final (i, c) in order.reversed.indexed) {
      c.deal
        ..value = reduceMotion ? 0 : 420
        ..target = reduceMotion ? 0 : 420;
      c.dealDelay = 0.12 + i * CardTossMotion.deal;
    }
  }

  // --- Touch. Positions are card pixels from the center of the front card.

  void grab(Offset at) {
    final c = order.first;
    if (c.flying) return;
    _held = true;
    _armed = false;
    final right = at.dx > 0;
    c.pivot = Offset(
      (right ? 0.5 : -0.5) * CardTossSpace.card.width,
      (at.dy > 0 ? 0.5 : -0.5) * CardTossSpace.card.height,
    );
    c.angle.target = CardTossMotion.grabAngle * (right ? -1 : 1);
    c.x.jump(c.x.value);
    c.y.jump(c.y.value);
    HapticFeedback.selectionClick();
  }

  void move(Offset delta) {
    if (!_held) return;
    final c = order.first;
    // Down is heavier than up: the card has nowhere to go there.
    final heavy = c.y.value > 0 ? 0.55 : 1.0;
    c.y.jump(c.y.value + delta.dy * heavy);
    c.x.jump(c.x.value + delta.dx * 0.35);
    c.leanX.target = (c.y.value / 900).clamp(-0.3, 0.2);
    c.leanY.target = (c.x.value / 220).clamp(-0.35, 0.35);
    pull.target = (-c.y.value / 220).clamp(0.0, 1.0);
    final armed = -c.y.value > CardTossMotion.throwDistance;
    if (armed != _armed) {
      _armed = armed;
      if (armed) HapticFeedback.selectionClick();
    }
  }

  void release(Offset velocity) {
    if (!_held) return;
    _held = false;
    final c = order.first, up = -velocity.dy;
    pull.target = 0;
    final far = -c.y.value > CardTossMotion.throwDistance && up > -200;
    final fast = up > CardTossMotion.throwSpeed && c.y.value < 0;
    if (far || fast) {
      _throw(c, up);
    } else {
      for (final s in [c.x, c.y, c.angle, c.leanX, c.leanY]) {
        s.target = 0;
      }
      c.y.velocity = velocity.dy.clamp(-900.0, 900.0);
    }
  }

  void tap() {
    final c = order.first;
    if (c.flying) return;
    c.flip.target = c.flip.target == 0 ? 1 : 0;
    sounds.play(TossSound.flip, volume: 0.8);
    HapticFeedback.lightImpact();
  }

  /// Without a finger, for screen readers.
  void next() {
    if (order.first.flying) return;
    grab(const Offset(-120, 60));
    release(const Offset(0, -1400));
  }

  void _throw(DeckCard c, double speed) {
    final power = ((speed - CardTossMotion.softFlick) / (CardTossMotion.hardFlick - CardTossMotion.softFlick)).clamp(0.0, 1.0);
    // The held card turns around its corner; in the air, around its middle.
    final from = Offset(c.x.value, c.y.value) + _swing(c);
    final spins = reduceMotion ? 0 : (power >= CardTossMotion.tripleSpin ? 3 : 1);
    c._flight = _Flight(
      from: from,
      angle: c.angle.value,
      leanX: c.leanX.value,
      leanY: c.leanY.value,
      yaw: c.flip.value * math.pi,
      apex: math.max(CardTossMotion.apex + CardTossMotion.apexExtra * power, -from.dy + 120),
      length: CardTossMotion.flight + CardTossMotion.flightExtra * power,
      turns: c.angle.target < 0 ? -spins : spins,
      flips: reduceMotion ? 0 : 1,
    );
    for (final s in [c.x, c.y, c.angle, c.leanX, c.leanY, c.flip]) {
      s.jump(0);
    }
    c.deal.jump(0);
    c.dealDelay = 0;
    order
      ..removeAt(0)
      ..add(c);
    _air.add(c);
    for (final (i, o) in order.indexed) {
      o.slot.target = i.toDouble();
    }
    c.slot.jump(order.length - 1);

    _glint = 0;
    front.value = order.first.card;
    if (floods.length == 2) silk = floods.removeAt(0).silk;
    floods.add(Flood(front.value.silk));
    sounds.play(TossSound.toss, volume: 0.65 + 0.35 * power);
    HapticFeedback.lightImpact();
  }

  void _land(DeckCard c) {
    c._flight = null;
    _air.remove(c);
    press.velocity += 26;
    ripple = 0;
    sounds.play(TossSound.land, volume: 0.9);
    HapticFeedback.mediumImpact();
  }

  void _tick(Duration now) {
    final dt = math.min((now - _last).inMicroseconds / 1e6, 1 / 24);
    _last = now;
    if (!reduceMotion) time += dt;
    _glint += dt;
    if (_glint > CardTossMotion.glintEvery + CardTossMotion.glintLength) _glint = 0;
    press.step(dt);
    pull.step(dt);
    ripple = math.min(1, ripple + dt / CardTossMotion.ripple);

    for (final c in order.toList()) {
      if (c.dealDelay > 0) {
        c.dealDelay -= dt;
        if (c.dealDelay <= 0) c.deal.target = 0;
      }
      for (final s in [c.slot, c.deal, c.x, c.y, c.angle, c.leanX, c.leanY, c.flip]) {
        s.step(dt);
      }
      final f = c._flight;
      if (f != null && (f.time += dt) >= f.length) _land(c);
    }

    for (final f in floods) {
      f.time += dt;
    }
    // A color that covers the screen becomes the screen.
    for (var i = floods.length - 1; i >= 0; i--) {
      if (floods[i].time < CardTossMotion.flood) continue;
      silk = floods[i].silk;
      floods.removeRange(0, i + 1);
      break;
    }
    notifyListeners();
  }

  /// What swinging around the held corner does to the middle of the card.
  static Offset _swing(DeckCard c) {
    final cos = math.cos(c.angle.value), sin = math.sin(c.angle.value), p = c.pivot;
    return p - Offset(p.dx * cos - p.dy * sin, p.dx * sin + p.dy * cos);
  }

  CardPose _rest(DeckCard c) {
    final n = c.slot.value, down = press.value;
    final scale = 1 - CardTossMotion.slotScale * n;
    // Scaling happens around the middle, so add back what the top edge lost.
    final lift = n * (CardTossMotion.slotPeek + CardTossMotion.slotScale * CardTossSpace.card.height / 2);
    return CardPose(
      offset: Offset(0, -lift + c.deal.value + down * (7 + 2.5 * n)),
      scale: scale,
      yaw: c.flip.value * math.pi,
    );
  }

  CardPose poseOf(DeckCard c) {
    final rest = _rest(c), f = c._flight;
    if (f == null) {
      return CardPose(
        offset: rest.offset + Offset(c.x.value, c.y.value) + _swing(c),
        scale: rest.scale,
        spin: c.angle.value,
        tumble: c.leanX.value,
        yaw: rest.yaw + c.leanY.value,
        height: (-c.y.value / 260).clamp(0.0, 1.0),
      );
    }

    final t = f.progress;
    const top = CardTossMotion.rise;
    final double y;
    if (t < top) {
      final u = 1 - t / top;
      y = -f.apex + (f.from.dy + f.apex) * u * u;
    } else {
      final u = (t - top) / (1 - top);
      y = -f.apex + (rest.offset.dy + f.apex) * u * u;
    }
    final fade = math.pow(1 - t, 3).toDouble();
    // Slowest at the top, where the back of the card faces the viewer.
    final turn = t - 0.62 * math.sin(4 * math.pi * t) / (4 * math.pi);
    final arc = math.sin(math.pi * t);
    final side = f.turns == 0 ? 0 : f.turns.sign;
    return CardPose(
      offset: Offset(f.from.dx * fade + side * 16 * arc, y),
      scale: lerpDouble(1, rest.scale, t)! * (1 + 0.05 * arc),
      spin: f.angle * fade + f.turns * _turn * turn,
      tumble: f.leanX * fade + f.flips * _turn * turn,
      yaw: f.leanY * fade + f.yaw * (1 - _smooth(t / 0.45)),
      height: arc,
    );
  }

  @override
  void dispose() {
    _ticker.dispose();
    front.dispose();
    super.dispose();
  }
}

double _smooth(double x) {
  final t = x.clamp(0.0, 1.0);
  return t * t * (3 - 2 * t);
}
