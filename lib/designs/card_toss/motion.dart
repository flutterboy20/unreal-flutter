/// Timings from the reference's source and video, see
/// designs/card-toss/reference/spec.md. Springs are (frequency in 1/s, damping).
abstract final class CardTossMotion {
  /// Each card behind the front one: smaller, and a little higher.
  static const slotScale = 0.05;
  static const slotPeek = 13.0;

  /// Dragging this far up, or flicking this fast, throws the card.
  static const throwDistance = 100.0;
  static const throwSpeed = 650.0;

  /// Lean of a card held by one of its corners: .01 turn.
  static const grabAngle = 0.0628;
  static const grab = (26.0, 1.0);

  /// Dropped back in place, reference 200 ms.
  static const settle = (20.0, 0.8);

  /// The others moving one place forward, reference 300 ms ease-out-back.
  static const advance = (17.0, 0.62);

  /// In the air. The reference takes .5 s; a little longer so the back of the
  /// card can be seen, and longer still for a hard flick, which goes higher.
  static const flight = 0.62;
  static const flightExtra = 0.16;
  static const apex = 390.0;
  static const apexExtra = 150.0;

  /// When the card is at its highest, and slips behind the others.
  static const rise = 0.47;

  /// Flick speeds mapped to the power of a throw, 0..1.
  static const softFlick = 700.0;
  static const hardFlick = 3000.0;

  /// From this power on a card spins three times instead of once.
  static const tripleSpin = 0.85;

  static const flip = (10.5, 0.72);
  static const press = (24.0, 0.42);

  static const flood = 0.78;
  static const ripple = 1.3;
  static const pull = (11.0, 0.9);

  static const deal = 0.07;
  static const dealRise = (11.0, 0.72);

  /// A glint running across the front card now and then.
  static const glintEvery = 4.6;
  static const glintLength = 1.15;
}
