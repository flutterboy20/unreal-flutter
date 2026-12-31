import 'dart:math' as math;
import 'dart:ui';

import 'package:flutter/widgets.dart' show Matrix4;

/// A point in the room: x right, y down, z towards the viewer. The origin is
/// the rack's pole at eye level.
typedef V3 = ({double x, double y, double z});

/// The rack's measurements, solved from the corner posts in the reference.
abstract final class RackSize {
  /// Pole to each side.
  static const half = 94.0;

  /// How far the baskets stick out.
  static const depth = 34.0;
  static const basketHeight = 30.0;

  /// Bottoms of the three baskets, from eye level down.
  static const tiers = [-34.0, 132.0, 298.0];
  static const floor = 389.0;
  static const top = -420.0;

  /// The rack rests a little off square, so the next side peeks in.
  static const restYaw = 0.208;

  static const cardWidth = 80.0;
  static const lean = 0.2;
}

/// Cards are painted at this size and scaled from there.
const cardSize = Size(250, 354);

/// Where a card is and how it is turned. [center] is the middle of the card.
class CardPose {
  const CardPose({
    required this.center,
    required this.yaw,
    this.lean = 0,
    this.roll = 0,
    required this.scale,
  });

  final V3 center;
  final double yaw;
  final double lean;
  final double roll;
  final double scale;

  /// Turns the short way round, so a card showing its back flips on the way.
  CardPose lerpTo(CardPose to, double t, {double arc = 0, double sway = 0}) {
    final bump = math.sin(math.pi * t);
    double mix(double a, double b) => a + (b - a) * t;
    return CardPose(
      center: (
        x: mix(center.x, to.center.x),
        y: mix(center.y, to.center.y) - arc * bump,
        z: mix(center.z, to.center.z),
      ),
      yaw: yaw + wrapAngle(to.yaw - yaw) * t,
      lean: mix(lean, to.lean),
      roll: mix(roll, to.roll) + sway * bump,
      scale: mix(scale, to.scale),
    );
  }
}

/// The nearest equal angle to zero.
double wrapAngle(double a) => a - (a / (2 * math.pi)).roundToDouble() * 2 * math.pi;

V3 turn(V3 p, double yaw) {
  final c = math.cos(yaw), s = math.sin(yaw);
  return (x: p.x * c + p.z * s, y: p.y, z: p.z * c - p.x * s);
}

/// A long lens at eye level: verticals stay vertical, as in the reference.
class RackCamera {
  /// [clear] is how far down the header reaches. The top row stays below it.
  factory RackCamera(Size size, {double clear = 0}) {
    final scale = math.min(size.width / 393, (size.height - 50) / 760).clamp(0.6, 1.25);
    final eye = Offset(size.width * 0.507, math.max(size.height * 0.441, clear + 155 * scale));
    return RackCamera._(size, scale, eye);
  }

  RackCamera._(this.size, this.scale, this.eye);

  static const distance = 1560.0;

  /// How close an open card is held to the lens.
  static const openDepth = 700.0;
  static const openZoom = distance / (distance - openDepth);

  final Size size;
  final double scale;
  final Offset eye;

  double zoomAt(double z) => distance / (distance - z);

  Offset project(V3 p) {
    final m = zoomAt(p.z) * scale;
    return Offset(eye.dx + p.x * m, eye.dy + p.y * m);
  }

  /// Takes card coordinates (0..250, 0..354) to the screen.
  Matrix4 cardMatrix(CardPose pose) {
    final view = Matrix4.identity()
      ..setEntry(0, 0, scale)
      ..setEntry(1, 1, scale)
      ..setEntry(0, 2, -eye.dx / distance)
      ..setEntry(1, 2, -eye.dy / distance)
      ..setEntry(3, 2, -1 / distance)
      ..setEntry(0, 3, eye.dx)
      ..setEntry(1, 3, eye.dy);
    final k = pose.scale;
    return view
      ..multiply(Matrix4.translationValues(pose.center.x, pose.center.y, pose.center.z))
      ..multiply(Matrix4.rotationY(pose.yaw))
      ..multiply(Matrix4.rotationX(pose.lean))
      ..multiply(Matrix4.rotationZ(pose.roll))
      ..multiply(Matrix4.diagonal3Values(k, k, k))
      ..multiply(Matrix4.translationValues(-cardSize.width / 2, -cardSize.height / 2, 0));
  }

  /// The card's corners on screen, clockwise from the top left.
  List<Offset> cardCorners(CardPose pose) {
    final s = cardMatrix(pose).storage;
    Offset at(double x, double y) {
      final w = s[3] * x + s[7] * y + s[15];
      return Offset(
        (s[0] * x + s[4] * y + s[12]) / w,
        (s[1] * x + s[5] * y + s[13]) / w, //
      );
    }

    final w = cardSize.width, h = cardSize.height;
    return [at(0, 0), at(w, 0), at(w, h), at(0, h)];
  }

  /// Held up to the viewer, a little above the middle of the screen.
  CardPose openPose({double yaw = 0, double lean = 0, double roll = 0, double dy = 0, double grow = 1}) {
    final centerY = size.height * 0.481 + dy;
    final fit = math.min(1.0, size.width * 0.72 / (cardSize.width * scale));
    return CardPose(
      center: (
        x: (size.width / 2 - eye.dx) / (openZoom * scale),
        y: (centerY - eye.dy) / (openZoom * scale),
        z: openDepth,
      ),
      yaw: yaw,
      lean: lean,
      roll: roll,
      scale: grow * fit / openZoom,
    );
  }
}

bool quadContains(List<Offset> quad, Offset p) {
  bool? side;
  for (var i = 0; i < quad.length; i++) {
    final a = quad[i], b = quad[(i + 1) % quad.length];
    final cross = (b.dx - a.dx) * (p.dy - a.dy) - (b.dy - a.dy) * (p.dx - a.dx);
    if (cross == 0) continue;
    side ??= cross > 0;
    if (side != cross > 0) return false;
  }
  return side != null;
}
