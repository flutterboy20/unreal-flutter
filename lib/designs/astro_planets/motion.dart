import 'package:flutter/animation.dart';

import '../../core/motion/motion.dart';

/// Timings measured from the reference GIF (8 fps frames in
/// designs/astro-planets/reference/motion). See spec.md, "v2".
abstract final class AstroPlanetsMotion {
  /// Intro (GIF 8.9–11.0 s): noise → scrambled title → helmet grows with
  /// the visor filling from the top → arc, logo, dots → planet rises.
  static const intro = Duration(milliseconds: 2600);
  static const titleNoise = Interval(0, 0.22, curve: Curves.easeOut);
  static const helmet = Interval(0.14, 0.7, curve: Curves.easeOutCubic);
  static const visorFill = Interval(0.2, 0.72, curve: Curves.easeInOut);
  static const arc = Interval(0.52, 0.8, curve: Curves.easeInOutCubic);
  static const logo = Interval(0.56, 0.86, curve: Curves.easeOut);
  static const dots = Interval(0.66, 0.9, curve: Motion.overshoot);
  static const label = Interval(0.7, 0.95, curve: Motion.decelerate);
  static const planet = Interval(0.72, 1, curve: Curves.easeOutCubic);
  static const titleDelay = Duration(milliseconds: 260);

  /// Moving the orbit by one planet (GIF 1.0–1.5 s).
  static const step = Duration(milliseconds: 600);
  static const Curve stepCurve = Curves.easeInOutCubic;

  /// Title letters swapping on a planet change.
  static const titleSwap = Duration(milliseconds: 820);
  static const titleStagger = 0.06;

  static const labelSwap = Duration(milliseconds: 380);
  static const glint = Duration(milliseconds: 900);

  /// Picker → planet detail: zoom through the visor (GIF 2.4–3.6 s).
  static const zoom = Duration(milliseconds: 1250);
  static const zoomScale = Interval(0, 0.62, curve: Curves.easeInCubic);
  static const pickerFade = Interval(0, 0.28, curve: Curves.easeOut);
  static const visorPlanetFade = Interval(0.12, 0.42, curve: Curves.easeInOut);
  static const sceneText = Interval(0.62, 1, curve: Motion.decelerate);

  /// Planet detail → moon detail (GIF 5.1–5.9 s).
  static const toMoon = Duration(milliseconds: 1000);
  static const Curve toMoonCurve = Curves.easeInOutCubic;
  static const rocketIn = Interval(0.35, 1, curve: Curves.easeOutCubic);

  /// Moon detail → article (GIF 7.0–7.6 s).
  static const article = Duration(milliseconds: 900);
  static const sheet = Interval(0, 0.62, curve: Curves.easeInOutCubic);
  static const articleContent = Interval(0.45, 1, curve: Motion.decelerate);

  /// Back home: fade to white, then the intro (GIF 8.4–8.9 s).
  static const whiteOut = Duration(milliseconds: 450);

  /// Ambient loops.
  static const float = Duration(seconds: 5);
  static const moons = Duration(seconds: 6);
  static const flarePulse = Duration(seconds: 7);
  static const rocketBob = Duration(milliseconds: 3200);

  /// Logical px of horizontal drag that moves the orbit by one planet.
  static const dragPerSlot = 100.0;
}
