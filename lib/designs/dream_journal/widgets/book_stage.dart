import 'dart:math' as math;
import 'dart:ui' show lerpDouble;

import 'package:flutter/widgets.dart';

import '../entries.dart';
import '../motion.dart';
import '../theme.dart';
import 'cover_front.dart';
import 'leaf.dart';
import 'page_faces.dart';

/// The notebook in 3D. Closed it stands upright, spine on the left. Opening
/// swings the cover round the spine while the whole book turns a quarter, so
/// the spread ends up upright with the crease running across the middle.
///
/// Everything inside is laid out in "book space" (spine vertical, at the
/// centre of a 2W × H box) and turned into place by one matrix. Page content
/// is pre-rotated a quarter clockwise so it reads upright once turned.
class BookStage extends StatelessWidget {
  const BookStage({
    super.key,
    required this.open,
    required this.idle,
    required this.sheen,
    required this.twinkle,
    required this.upper,
    required this.upperReveal,
    this.leaf,
    this.leafTurn = 0,
    this.hideUpper = false,
    this.opacity = 1,
  });

  /// 0 closed, 1 open spread.
  final double open;

  /// Ambient float, 0 to 1 per cycle. Fades out as the book opens.
  final double idle;
  final double sheen;
  final double twinkle;

  /// Entry on the upper page and how much of its text is written.
  final DreamEntry upper;
  final double upperReveal;

  /// Entry on the page being turned, if a page is mid-turn.
  final DreamEntry? leaf;
  final double leafTurn;

  /// The upper page is lifted out into the expanded card.
  final bool hideUpper;
  final double opacity;

  static const _pageInset = 4.0;

  static const _upperRadius = BorderRadius.horizontal(
    left: Radius.circular(2),
    right: Radius.circular(16),
  );
  static const _lowerRadius = BorderRadius.horizontal(
    left: Radius.circular(16),
    right: Radius.circular(2),
  );

  /// Scale that fits both the closed book and the open spread in [stage].
  static double fit(Size stage) {
    const page = DreamJournalSpace.openPage;
    return math.min(
      1.0,
      math.min((stage.height - 10) / (page.width * 2), (stage.width - 20) / page.height),
    );
  }

  /// Where the upper page of the open spread sits, in stage coordinates.
  static Rect upperPageRect(Size stage) {
    const page = DreamJournalSpace.openPage;
    final s = fit(stage);
    final c = stage.center(Offset.zero);
    return Rect.fromLTRB(
      c.dx + (-page.height / 2 + _pageInset) * s,
      c.dy - (page.width - _pageInset) * s,
      c.dx + (page.height / 2 - _pageInset) * s,
      c.dy,
    );
  }

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final stage = constraints.biggest;
        final hinge = DreamJournalMotion.hinge.transform(open);
        final turn = DreamJournalMotion.turn.transform(open);
        final lift = math.sin(math.pi * open);
        final calm = 1 - DreamJournalMotion.lift.transform(open);

        final w = lerpDouble(DreamJournalSpace.closedSize.width, DreamJournalSpace.openPage.width, turn)!;
        final h = lerpDouble(DreamJournalSpace.closedSize.height, DreamJournalSpace.openPage.height, turn)!;
        final s = fit(stage);

        final phase = idle * 2 * math.pi;
        final floatY = math.sin(phase) * 5 * calm;
        final tiltX = lift * 0.42 + math.cos(phase) * 0.05 * calm;
        final tiltY = -lift * 0.22 + math.sin(phase) * 0.07 * calm;

        // Keep the shadow falling down the screen whatever the book's turn.
        final a = math.pi / 2 * turn;
        final shadowOffset = Offset(-18 * math.sin(a), 18 * math.cos(a)) * (1 + lift);

        final matrix = Matrix4.identity()
          ..setEntry(3, 2, 0.0009)
          ..translateByDouble(0, floatY - lift * 8, 0, 1)
          ..rotateX(tiltX)
          ..rotateY(tiltY)
          ..rotateZ(-math.pi / 2 * turn)
          ..scaleByDouble(s * (1 + lift * 0.05), s * (1 + lift * 0.05), 1, 1)
          ..translateByDouble(-w / 2 * (1 - hinge), 0, 0, 1);

        final book = SizedBox(
          width: w * 2,
          height: h,
          child: Stack(
            clipBehavior: Clip.none,
            children: [
              // Back cover, a touch larger than the cover so the book has an edge.
              Positioned(
                left: w,
                top: -2,
                width: w + 3,
                height: h + 4,
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    color: DreamJournalColors.coverEdge,
                    borderRadius: const BorderRadius.horizontal(
                      left: Radius.circular(DreamJournalSpace.spineRadius),
                      right: Radius.circular(DreamJournalSpace.radius + 2),
                    ),
                    boxShadow: [
                      BoxShadow(
                        color: const Color(0x8C000000),
                        blurRadius: 30 + lift * 20,
                        offset: shadowOffset,
                      ),
                    ],
                  ),
                ),
              ),
              if (!hideUpper && hinge > 0.02)
                Positioned(
                  left: w,
                  top: _pageInset,
                  width: w - _pageInset,
                  height: h - _pageInset * 2,
                  // Shadow the turning page casts on the page it uncovers.
                  child: DecoratedBox(
                    position: DecorationPosition.foreground,
                    decoration: BoxDecoration(
                      borderRadius: _upperRadius,
                      color: Color.fromRGBO(0, 0, 0, leaf == null ? 0 : (1 - leafTurn) * 0.3),
                    ),
                    child: _page(UpperPage(entry: upper, reveal: upperReveal), _upperRadius),
                  ),
                ),
              Positioned(
                left: w,
                top: 0,
                width: w,
                height: h,
                child: Leaf(
                  turn: hinge,
                  radius: CoverFront.radius,
                  front: CoverFront(sheen: sheen, twinkle: twinkle),
                  back: _CoverInside(shadowOffset: shadowOffset),
                ),
              ),
              if (leaf != null)
                Positioned(
                  left: w,
                  top: _pageInset,
                  width: w - _pageInset,
                  height: h - _pageInset * 2,
                  child: Leaf(
                    turn: leafTurn,
                    radius: _upperRadius,
                    depth: 0.0005,
                    twist: 0.14,
                    front: _page(UpperPage(entry: leaf!), _upperRadius),
                    back: _page(const LowerPage(), _lowerRadius),
                  ),
                ),
            ],
          ),
        );

        Widget result = Center(
          child: OverflowBox(
            maxWidth: double.infinity,
            maxHeight: double.infinity,
            child: Transform(
              alignment: Alignment.center,
              transform: matrix,
              child: book,
            ),
          ),
        );
        if (opacity < 1) result = Opacity(opacity: opacity, child: result);
        return result;
      },
    );
  }

  static Widget _page(Widget face, BorderRadius radius) =>
      ClipRRect(borderRadius: radius, child: RotatedBox(quarterTurns: 1, child: face));
}

/// Inside of the cover, which becomes the lower page of the spread: cloth rim
/// round a paper flyleaf. Built as it looks lying open on the left.
class _CoverInside extends StatelessWidget {
  const _CoverInside({required this.shadowOffset});

  final Offset shadowOffset;

  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      decoration: BoxDecoration(
        color: DreamJournalColors.coverEdge,
        borderRadius: const BorderRadius.horizontal(
          left: Radius.circular(DreamJournalSpace.radius),
          right: Radius.circular(DreamJournalSpace.spineRadius),
        ),
        boxShadow: [BoxShadow(color: const Color(0x66000000), blurRadius: 26, offset: shadowOffset)],
      ),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(BookStage._pageInset, BookStage._pageInset, 0, BookStage._pageInset),
        child: BookStage._page(const LowerPage(), BookStage._lowerRadius),
      ),
    );
  }
}
