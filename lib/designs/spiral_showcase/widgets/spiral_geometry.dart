import 'dart:math' as math;

import 'package:flutter/animation.dart';
import 'package:flutter/foundation.dart';

/// Everything the stage needs to place the cards on one frame.
@immutable
class SpiralState {
  const SpiralState({
    required this.unfurl,
    required this.dive,
    required this.focus,
    required this.focused,
    required this.spin,
    required this.breathe,
    required this.sheen,
    required this.unit,
    required this.count,
  });

  /// 0 = stacked deck behind the hero card, 1 = coiled spiral. Linear.
  final double unfurl;

  /// 0 = spiral, 1 = camera dived into it. Already eased.
  final double dive;

  /// 0..1 progress of [focused] flying to the front. Already eased.
  final double focus;
  final int? focused;

  /// Extra spiral rotation from drags, flings and drift, in radians.
  final double spin;

  /// -1..1 breathing phase of the waiting hero card.
  final double breathe;

  /// 0..1 progress of the sheen pass that runs once the spiral settles.
  final double sheen;

  /// Screen width ÷ the 393 px the radii were measured at.
  final double unit;
  final int count;
}

@immutable
class CardPose {
  const CardPose({
    required this.offset,
    required this.scale,
    required this.rotation,
    required this.tiltX,
    required this.flipY,
    required this.shade,
    required this.sheen,
  });

  /// From the stage center, in logical px.
  final Offset offset;
  final double scale;
  final double rotation;
  final double tiltX;
  final double flipY;

  /// 0..1 black overlay.
  final double shade;

  /// 0..1 position of the sheen band across this card; 0 or 1 = no band.
  final double sheen;
}

/// One parametric spiral every card rides along. Card i rests at path
/// position s = i; while unfurling, the cards spread along the path from the
/// hero outward as the whole arm whips a full turn around the center.
abstract final class SpiralGeometry {
  /// How far the arm swings while it unfurls. Lands the hero up and to the
  /// right of the coil's center, as in the design.
  static const sweep = 1.85 * math.pi;

  /// The tower first rises straight up.
  static const _start = -math.pi / 2;

  /// Resting tilt of each card once the spiral settles, read off the
  /// design frame (the yellow poster really does land upside down).
  static const _holdTilt = [
    0.07, 0.5, 0.2, 0.15, 2.69, -0.05, 0.4, 0.4, 0.35, -0.65, //
    -0.05, 0.42, 0.26, -0.2, 0.3, -0.25, 0.18, -0.3, 0.12, -0.25,
  ];

  /// Measured from the settled design frame: the hero sits just off the
  /// center, one tight turn of cards rings it, and the second turn jumps out
  /// to the screen edges.
  static double radius(double s) =>
      49 +
      51 * math.min(s, 1) +
      12 * (s - 1).clamp(0, 10) +
      50 * (s - 10.5).clamp(0, 2.5) +
      6 * math.max(s - 13, 0);

  /// Angle along the path: cards bunch up on the lower right of the first
  /// turn and open out after it.
  static double angle(double s) =>
      0.68 * math.min(s, 1) + 0.47 * (s - 1).clamp(0, 5) + 0.68 * math.max(s - 6, 0);

  static double restScale(double s) => 0.67 + 0.006 * s;

  static CardPose pose(int i, SpiralState st) {
    final u = st.unfurl;
    final spread = Curves.easeInOutCubic.transform(_iv(u, 0.05, 0.85));
    final swing = Curves.easeInOutSine.transform(_iv(u, 0, 0.8));
    final tower = math.sin(math.pi * _iv(u, 0, 0.45));
    final flight = math.sin(math.pi * _iv(u, 0.12, 0.92));
    final settle = Curves.easeInOutCubic.transform(_iv(u, 0.7, 1));
    final depth = i / (st.count - 1);

    // Positions are relative to the hero, so the hero never leaves the
    // center and the deck collapses exactly behind it.
    final s = i * spread;
    final phi = st.spin + _start - sweep * swing;
    final grow = (1 + 0.55 * flight) * st.unit;
    Offset at(double s) {
      final theta = phi + angle(s);
      return Offset(math.cos(theta), math.sin(theta)) * radius(s) * grow;
    }

    var offset = at(s) - at(0) + Offset(i * 1.6, -i * 5.0) * tower * st.unit;

    // Deck cards sit a little smaller than the hero so none peek out while
    // it breathes.
    final deckScale = i == 0 ? 1.0 : 0.96 - i * 0.004;
    var scale = _lerp(deckScale, restScale(i.toDouble()), spread) * (1 + 0.22 * flight * depth);
    if (i == 0) scale *= 1 + 0.018 * st.breathe * (1 - spread);

    // Cards turn with the arm (top pointing outward), then each one settles
    // to its own small tilt. The live angle doesn't depend on spin, so the
    // whole-turn target below stays fixed through the animation.
    final live = -sweep * swing + angle(s);
    final hold = _holdTilt[i % _holdTilt.length];
    final target = hold + 2 * math.pi * ((-sweep + angle(i.toDouble()) - hold) / (2 * math.pi)).roundToDouble();
    var rotation = _lerp(live, target, settle);

    // Dive: the camera pushes in, cards grow faster than they spread and the
    // whole coil twists a little.
    final d = st.dive;
    if (d > 0) {
      offset = _rotate(offset, 0.3 * d * (1 - depth)) * (1 + 1.15 * d);
      scale *= 1 + d * (1.76 + 0.035 * i);
    }

    var flipY = 0.0;
    var shade = 0.0;
    final f = st.focus;
    if (st.focused != null && f > 0) {
      if (i == st.focused) {
        offset = Offset.lerp(offset, Offset.zero, f)!;
        scale = _lerp(scale, 1.55, f);
        rotation = _lerp(rotation, (rotation / (2 * math.pi)).roundToDouble() * 2 * math.pi, f);
        flipY = 2 * math.pi * f;
      } else {
        shade = 0.62 * f;
        scale *= 1 - 0.06 * f;
      }
    }

    return CardPose(
      offset: offset,
      scale: scale,
      rotation: rotation,
      tiltX: 0.85 * tower,
      flipY: flipY,
      shade: shade,
      sheen: _iv(st.sheen, depth * 0.45, depth * 0.45 + 0.55),
    );
  }

  static double _iv(double t, double a, double b) => ((t - a) / (b - a)).clamp(0.0, 1.0);

  static double _lerp(double a, double b, double t) => a + (b - a) * t;

  static Offset _rotate(Offset o, double a) {
    final c = math.cos(a), s = math.sin(a);
    return Offset(o.dx * c - o.dy * s, o.dx * s + o.dy * c);
  }
}
