import 'package:flutter/animation.dart';

/// Timings measured from the reference. See designs/postcard-rack/reference/spec.md.
abstract final class PostcardRackMotion {
  /// Radians the rack turns per pixel dragged: the front follows the finger.
  static const spinPerPixel = 1 / 122;

  /// Radians an open card turns per pixel dragged.
  static const flipPerPixel = 0.0115;

  /// Natural frequency (1/s) and damping of the rack settling on a side.
  /// A coasting rack aims for `yaw + velocity / settle`, which makes the
  /// spring slow down like friction instead of pulling.
  static const settle = 3.5;
  static const settleDamping = 0.93;

  /// Same for a card turning over.
  static const flip = 11.5;
  static const flipDamping = 0.84;

  // Taking a card out: lift clear of the basket, hang, fly to the front.
  static const lift = 0.25;
  static const hang = 0.32;
  static const fly = 0.44;

  // Putting it back: fly, hover over the basket, drop.
  static const hover = 0.26;
  static const drop = 0.19;

  static const liftCurve = Curves.easeOutCubic;
  static const flyCurve = Curves.easeInOutCubic;
  static const dropCurve = Curves.easeInQuad;

  /// Writing the note, then the postmark coming down.
  static const write = 1.75;
  static const stampDelay = 0.14;
  static const stamp = 0.17;

  static const enter = Duration(milliseconds: 900);
  static const label = Duration(milliseconds: 220);
}
