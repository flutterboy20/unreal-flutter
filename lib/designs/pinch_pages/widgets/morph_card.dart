import 'dart:math' as math;
import 'dart:ui' show lerpDouble;

import 'package:flutter/widgets.dart';

import '../motion.dart';
import '../pages.dart';
import '../theme.dart';
import 'composer_bar.dart';
import 'deck_surface.dart';
import 'page_backdrop.dart';

/// One page at any point of the pinch: [t] = 0 is the full light page,
/// [t] = 1 is its dark stack card. Every piece moves from its page spot to its
/// mini spot on the card, the hero title cross-fades into the card title, and
/// the light gradient washes out over the dark glow.
///
/// Laid out at the card's current size; [sx]/[sy] map the 393×852 reference
/// frame to screen pixels.
class MorphCard extends StatelessWidget {
  const MorphCard({
    super.key,
    required this.spec,
    required this.t,
    required this.sx,
    required this.sy,
    required this.drift,
    this.intro = 1,
    this.fan = 0,
  });

  final PageSpec spec;
  final double t;
  final double sx;
  final double sy;
  final Animation<double> drift;

  /// 0 → 1 staggered entrance of the page's pieces.
  final double intro;

  /// 0 → 1 press on the stack card: minis fan out.
  final double fan;

  @override
  Widget build(BuildContext context) {
    final tc = t.clamp(0.0, 1.0);
    final darken = PinchPagesMotion.darken.transform(tc);
    final washT = PinchPagesMotion.wash.transform(tc);
    final wash = math.sin(math.pi * washT) * 0.5;
    final radius =
        PinchPagesSpace.deckRadius *
        sx *
        PinchPagesMotion.corners.transform(tc);
    final deckSize = spec.deckRect.size;

    final pieces = _pieces(deckSize);

    return ClipRRect(
      borderRadius: BorderRadius.circular(radius),
      child: Stack(
        fit: StackFit.expand,
        clipBehavior: Clip.none,
        children: [
          DeckSurface(
            color: spec.deckColor,
            glow: spec.glow,
            lift: fan,
            radius: radius,
          ),
          if (darken < 1)
            PageBackdrop(
              palette: spec.palette,
              drift: drift,
              opacity: 1 - darken,
            ),
          for (final (i, p) in pieces.indexed)
            _place(p, i, pieces.length, deckSize, tc),
          if (wash > 0.01)
            IgnorePointer(
              child: ColoredBox(
                color: PinchPagesColors.wash.withValues(alpha: wash),
              ),
            ),
        ],
      ),
    );
  }

  /// Caption, hero title, the page's own pieces, the deck title, composer.
  List<Piece> _pieces(Size deck) {
    const heroCenter = Offset(196.5, 210);
    final deckTitleAt = Offset(deck.width / 2, spec.deckTitleY);
    return [
      Piece(
        size: const Size(300, 20),
        page: const Offset(196.5, 112),
        deck: deckTitleAt - const Offset(0, 30),
        deckScale: 0.5,
        deckOpacity: 0,
        fade: const Interval(0, 0.3),
        child: Text(
          spec.caption,
          textAlign: TextAlign.center,
          style: PinchPagesText.caption,
        ),
      ),
      Piece(
        size: const Size(390, 170),
        page: heroCenter,
        deck: deckTitleAt,
        deckScale: spec.deckTitleSize / spec.heroSize,
        deckOpacity: 0,
        fade: const Interval(0.38, 0.72),
        child: Center(
          child: FittedBox(
            fit: BoxFit.scaleDown,
            child: Text(
              spec.heroTitle,
              textAlign: TextAlign.center,
              style: PinchPagesText.hero(spec.heroSize),
            ),
          ),
        ),
      ),
      ...spec.pieces,
      Piece(
        size: const Size(362, 64),
        page: heroCenter,
        pageScale: 1.7,
        pageOpacity: 0,
        deck: deckTitleAt,
        fade: const Interval(0.48, 0.86),
        child: Center(
          child: Text(
            spec.deckTitle,
            textAlign: TextAlign.center,
            style: PinchPagesText.deckTitle(
              spec.deckTitleColor,
              weight: spec.deckTitleWeight,
              size: spec.deckTitleSize,
            ),
          ),
        ),
      ),
      Piece(
        size: const Size(361, 45),
        page: const Offset(196.5, 776.5),
        deck: Offset(deck.width / 2, deck.height + 70),
        deckScale: 0.6,
        deckOpacity: 0,
        fade: const Interval(0, 0.32),
        child: const ComposerBar(),
      ),
    ];
  }

  Widget _place(Piece p, int index, int count, Size deck, double tc) {
    // Mini spot, pushed outwards from the card center while pressed.
    final fromCenter = p.deck - deck.center(Offset.zero);
    final side = fromCenter.dx.sign == 0 ? 1.0 : fromCenter.dx.sign;
    final fanned = p.deck + Offset(fromCenter.dx * 0.12, -8) * fan;
    final fanRot = side * 0.06 * fan;

    var center = Offset.lerp(
      Offset(p.page.dx * sx, p.page.dy * sy),
      fanned * sx,
      t,
    )!;
    var scale = lerpDouble(p.pageScale, p.deckScale, t)! * sx;
    var rot = lerpDouble(p.pageRot, p.deckRot + fanRot, t)!;
    var opacity = lerpDouble(
      p.pageOpacity,
      p.deckOpacity,
      p.fade.transform(tc),
    )!;

    if (intro < 1) {
      // Staggered rise: caption, title, cards, composer.
      final start = (index / count) * 0.55;
      final local = Interval(start, math.min(1, start + 0.45)).transform(intro);
      final ease = Curves.easeOutBack.transform(local);
      center += Offset(0, (1 - ease) * 46 * sy);
      rot += (1 - ease) * 0.12 * (index.isEven ? -1 : 1);
      scale *= lerpDouble(0.9, 1, ease)!;
      opacity *= Curves.easeOut.transform(local);
    }

    if (opacity <= 0.003) return const SizedBox.shrink();

    final w = p.size.width;
    final h = p.size.height;
    Widget child = SizedBox(width: w, height: h, child: p.child);
    if (opacity < 0.997) child = Opacity(opacity: opacity, child: child);

    return Positioned(
      left: center.dx - w / 2,
      top: center.dy - h / 2,
      width: w,
      height: h,
      child: IgnorePointer(
        child: Transform(
          alignment: Alignment.center,
          transform: Matrix4.identity()
            ..rotateZ(rot)
            ..scaleByDouble(scale, scale, 1, 1),
          child: child,
        ),
      ),
    );
  }
}
