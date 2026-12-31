import 'package:flutter/animation.dart';

/// Timings measured from the reference. See designs/contact-files/reference/spec.md.
///
/// Nearly everything is a spring, given as (frequency in 1/s, damping), so
/// any of it can be caught or turned around half way.
abstract final class ContactFilesMotion {
  // Folder leaving the drawer: 0.47 s to the top, 3 % too far.
  static const lift = (10.0, 0.74);

  /// Sinking to the bottom while the letters fan out.
  static const sink = (8.5, 0.95);
  static const fileBack = (10.0, 0.8);

  /// The other folders dropping away, and coming back up.
  static const clear = (12.0, 1.0);
  static const refill = (9.5, 0.78);

  /// Letters peeking out once the folder is up.
  static const peekDelay = 0.15;
  static const peek = (13.0, 0.62);

  static const fan = (9.6, 0.78);
  static const fanStagger = 0.035;
  static const polaroidDelay = 0.11;
  static const tuckIn = (13.0, 1.0);

  /// Everything following the finger while it is dragged down.
  static const follow = (30.0, 1.0);

  static const flood = (9.0, 1.0);
  static const drain = (15.0, 1.0);
  static const header = (12.0, 0.95);
  static const reorder = (12.0, 0.78);

  // Drawer scrolling.
  static const friction = 2.5;
  static const bounce = (12.0, 1.0);
  static const seek = (8.0, 1.0);

  /// Scroll speed (px/s) that stretches the drawer fully.
  static const stretchSpeed = 1700.0;
  static const stretch = (10.0, 0.55);

  // Reading a letter, in seconds from the tap.
  static const readLength = 1.4;
  static const readMove = Interval(0, 0.31, curve: Curves.easeInOutCubic);
  static const readFlip = Interval(0.04, 0.33, curve: Curves.easeInOutCubic);
  static const readFlap = Interval(0.31, 0.5, curve: Curves.easeInOut);
  static const readRise = Interval(0.43, 0.7, curve: Curves.easeInOutCubic);
  static const readDrop = Interval(0.56, 0.93, curve: Curves.easeInOutCubic);
  static const readSettle = Interval(0.64, 0.95, curve: Curves.easeInOutCubic);
  static const readUnfold = Interval(0.76, 1, curve: Curves.easeOutBack);

  /// From here on the note is clear of its envelope and lies in front of it.
  static const readClear = 0.7;
  static const readBackwards = 1.75;

  /// Handwriting, at most as long as the recording of the pen.
  static const pen = 1.75;
  static const stamp = 0.17;
}
