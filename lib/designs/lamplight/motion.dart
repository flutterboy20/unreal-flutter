import 'package:flutter/animation.dart';

/// Timings measured from the reference at 30 fps. See spec.md.
abstract final class LamplightMotion {
  // Reference
  static const page = Duration(milliseconds: 380);
  static const Curve pageCurve = Curves.easeInOutCubic;
  static const keyboard = Duration(milliseconds: 240);
  static const Curve keyboardCurve = Curves.easeOut;
  static const typingIdle = Duration(milliseconds: 450);
  static const caret = Duration(milliseconds: 400);

  /// Milliseconds: hammer up, hammer held, then the carriage steps on.
  static const strikeUp = 36.0;
  static const strikeHold = 66.0;
  static const strikeEnd = 240.0;

  /// Milliseconds: night falls, then the lamp catches.
  static const nightFall = 330.0;
  static const lampDelay = 470.0;
  static const lampCatch = 620.0;

  // Polish
  static const retype = Duration(milliseconds: 420);
  static const arrow = Duration(milliseconds: 520);
  static const box = Duration(milliseconds: 560);
  static const Curve boxCurve = Cubic(0.5, 0.0, 0.1, 1.0);
  static const file = Duration(milliseconds: 420);
  static const hold = Duration(milliseconds: 380);
  static const undo = Duration(seconds: 4);
}
