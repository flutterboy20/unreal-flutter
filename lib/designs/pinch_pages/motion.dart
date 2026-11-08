import 'package:flutter/animation.dart';

/// Timings measured from the reference. See designs/pinch-pages/reference/spec.md.
///
/// Everything hangs off one progress value: 0 = the full page, 1 = the stack.
abstract final class PinchPagesMotion {
  /// Pinch scale that takes the page all the way into the stack.
  static const pinchSpan = 0.5;

  /// Spread scale that takes a stack card all the way back to a page.
  static const spreadSpan = 0.9;

  /// The page whitens and blurs first…
  static const wash = Interval(0.08, 0.6);

  /// …then its light gradient gives way to the dark card.
  static const darken = Interval(0.32, 0.82);

  /// Corners round early, so it reads as a card as soon as it shrinks.
  static const corners = Interval(0.0, 0.3, curve: Curves.easeOut);

  /// Neighbour cards fade in as they slide into view.
  static const neighbours = Interval(0.12, 0.62);

  /// Collapse into the stack: soft, with the small settle seen at ~800 ms.
  static final toDeck = SpringDescription.withDampingRatio(
    mass: 1,
    stiffness: 210,
    ratio: 0.78,
  );

  /// Expand to a page: fast (~180 ms in the reference), no bounce.
  static final toPage = SpringDescription.withDampingRatio(
    mass: 1,
    stiffness: 420,
    ratio: 0.95,
  );

  /// Staggered entrance of the page's cards.
  static const intro = Duration(milliseconds: 1300);

  /// Gradient blobs drifting on the page.
  static const drift = Duration(seconds: 9);

  /// Press on a stack card: mini cards fan out.
  static const fan = Duration(milliseconds: 320);
}
