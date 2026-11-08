import 'package:flutter/widgets.dart';

import 'theme.dart';
import 'widgets/affirmation_card.dart';
import 'widgets/date_card.dart';
import 'widgets/note_card.dart';
import 'widgets/photo_card.dart';
import 'widgets/quiz_card.dart';
import 'widgets/recipe_card.dart';
import 'widgets/stat_card.dart';

/// One element of a page collage, with where it sits on the full page and
/// where it sits as a mini on the stack card. The morph interpolates between
/// the two, so the page literally folds into its own card.
@immutable
class Piece {
  const Piece({
    required this.size,
    required this.page,
    required this.deck,
    required this.child,
    this.pageRot = 0,
    this.deckRot = 0,
    this.pageScale = 1,
    this.deckScale = 1,
    this.pageOpacity = 1,
    this.deckOpacity = 1,
    this.fade = const Interval(0, 1),
  });

  /// Layout size in the 393-wide reference frame.
  final Size size;

  /// Center on the full page (393×852 frame).
  final Offset page;

  /// Center on the stack card (card-local, same units).
  final Offset deck;

  final double pageRot;
  final double deckRot;
  final double pageScale;
  final double deckScale;
  final double pageOpacity;
  final double deckOpacity;

  /// Part of the morph over which opacity moves from page to deck value.
  final Curve fade;

  final Widget child;
}

/// Background of a light page: a soft base plus three drifting color blobs.
@immutable
class PagePalette {
  const PagePalette({
    required this.top,
    required this.bottom,
    required this.blobA,
    required this.blobB,
    required this.halo,
  });

  final Color top;
  final Color bottom;

  /// Large blob on the right.
  final Color blobA;

  /// Warm blob low on the left.
  final Color blobB;

  /// Tint behind the white hero title.
  final Color halo;
}

@immutable
class PageSpec {
  const PageSpec({
    required this.id,
    required this.heroTitle,
    required this.heroSize,
    required this.caption,
    required this.deckTitle,
    required this.deckTitleColor,
    required this.deckRect,
    required this.deckTitleY,
    required this.palette,
    required this.pieces,
    this.deckTitleSize = 23,
    this.deckTitleWeight = FontWeight.w700,
    this.deckColor = PinchPagesColors.deckCard,
    this.glow,
  });

  final String id;
  final String heroTitle;
  final double heroSize;
  final String caption;
  final String deckTitle;
  final Color deckTitleColor;
  final double deckTitleSize;
  final FontWeight deckTitleWeight;

  /// Where the card sits in the stack, in the 393×852 frame.
  final Rect deckRect;

  /// Title center from the card's top.
  final double deckTitleY;

  final Color deckColor;

  /// Radial glow in the middle of the stack card. Null for flat pills.
  final Color? glow;

  final PagePalette palette;
  final List<Piece> pieces;
}

const _w = 373.0;
const _x = PinchPagesSpace.deckInset;

/// The five pages from the reference, top to bottom in the stack.
final List<PageSpec> pinchPages = [
  PageSpec(
    id: 'rogue',
    heroTitle: 'Twisted Blades\nRogue Build',
    heroSize: 50,
    caption: 'THU · 11:48 PM',
    deckTitle: 'Twisted Blades Rogue Build',
    deckTitleColor: PinchPagesColors.deckTitle,
    deckRect: const Rect.fromLTWH(_x, -21, _w, 109),
    deckTitleY: 60,
    deckColor: const Color(0xFF3D363B),
    palette: const PagePalette(
      top: Color(0xFFEDEBF6),
      bottom: Color(0xFFF1F0F7),
      blobA: Color(0xFF9E9CE4),
      blobB: Color(0xFFA9C3EA),
      halo: Color(0xFFB4B0E6),
    ),
    pieces: const [
      Piece(
        size: Size(220, 236),
        page: Offset(138, 446),
        pageRot: -0.05,
        deck: Offset(120, 190),
        deckScale: 0.4,
        deckOpacity: 0,
        fade: Interval(0.1, 0.5),
        child: StatCard(
          heading: 'Rogue · Lv 42',
          rows: [
            ('Agility', '18'),
            ('Dexterity', '17'),
            ('Stealth', '+9'),
            ('Crit chance', '31%'),
            ('Backstab', '×3'),
          ],
        ),
      ),
      Piece(
        size: Size(172, 128),
        page: Offset(280, 604),
        pageRot: 0.07,
        deck: Offset(270, 190),
        deckScale: 0.4,
        deckOpacity: 0,
        fade: Interval(0.1, 0.5),
        child: AffirmationCard(
          text: 'Twin daggers.\nPoison on the\nleft, bleed on\nthe right.',
          tag: 'Loadout',
        ),
      ),
    ],
  ),
  PageSpec(
    id: 'quiz',
    heroTitle: 'Personality\nQuiz',
    heroSize: 62,
    caption: 'WED · 9:12 PM',
    deckTitle: 'Personality Quiz',
    deckTitleColor: const Color(0xFFEADDE9),
    deckRect: const Rect.fromLTWH(_x, 95, _w, 193),
    deckTitleY: 60,
    glow: const Color(0xFF7D6A8E),
    palette: const PagePalette(
      top: Color(0xFFF3ECF7),
      bottom: Color(0xFFF5F0F7),
      blobA: Color(0xFFC59DE6),
      blobB: Color(0xFFEFA8C9),
      halo: Color(0xFFCDA9E6),
    ),
    pieces: const [
      Piece(
        size: Size(250, 196),
        page: Offset(116, 424),
        pageRot: -0.12,
        pageScale: 0.9,
        deck: Offset(112, 190),
        deckScale: 0.5,
        child: QuizCard(
          number: 2,
          question: 'Which word best describes your ideal Sunday?',
          answer: 'Slow, sunny, and a little unplanned.',
        ),
      ),
      Piece(
        size: Size(250, 196),
        page: Offset(280, 436),
        pageRot: 0.12,
        pageScale: 0.9,
        deck: Offset(272, 190),
        deckScale: 0.5,
        child: QuizCard(
          number: 4,
          question: 'You walk into a party. Where do you go first?',
          answer: 'Straight to the dog.',
        ),
      ),
      Piece(
        size: Size(262, 206),
        page: Offset(196, 520),
        pageRot: -0.02,
        deck: Offset(192, 176),
        deckScale: 0.66,
        child: QuizCard(
          number: 3,
          question: 'In quantum mechanics, what does the wave function\'s square modulus represent?',
          answer: 'The probability density of the particle.',
        ),
      ),
    ],
  ),
  PageSpec(
    id: 'morning',
    heroTitle: 'Good\nMorning',
    heroSize: 80,
    caption: 'FRI · 7:42 AM',
    deckTitle: 'Good\nMorning',
    deckTitleColor: const Color(0xFFDDBFC9),
    deckTitleSize: 28,
    deckTitleWeight: FontWeight.w500,
    deckRect: const Rect.fromLTWH(_x, 294, _w, 246),
    deckTitleY: 80,
    glow: const Color(0xFF9C6A7D),
    palette: const PagePalette(
      top: Color(0xFFF8E7E6),
      bottom: Color(0xFFF8EFEC),
      blobA: Color(0xFFE48BC3),
      blobB: Color(0xFFF6AE8C),
      halo: Color(0xFFE9B3C8),
    ),
    pieces: const [
      Piece(
        size: Size(168, 171),
        page: Offset(112, 348),
        pageRot: -0.05,
        deck: Offset(110, 210),
        deckScale: 0.46,
        deckRot: -0.06,
        child: AffirmationCard(
          text: 'I thrive in new environments and welcome the adventures of learning.',
        ),
      ),
      Piece(
        size: Size(170, 172),
        page: Offset(144, 607),
        pageRot: 0.025,
        deck: Offset(160, 184),
        deckScale: 0.46,
        deckRot: -0.04,
        child: DateCard(day: 'Friday', date: 'Oct 27'),
      ),
      Piece(
        size: Size(173, 207),
        page: Offset(271, 426),
        pageRot: 0.035,
        deck: Offset(252, 212),
        deckScale: 0.7,
        deckRot: 0.11,
        child: PhotoCard(
          asset: 'assets/designs/pinch-pages/greenhouse.jpg',
          alignment: Alignment(0.05, -0.55),
        ),
      ),
    ],
  ),
  PageSpec(
    id: 'presents',
    heroTitle: 'Brainstorming\nPresents',
    heroSize: 46,
    caption: 'TUE · 6:30 PM',
    deckTitle: 'Brainstorming Presents',
    deckTitleColor: PinchPagesColors.deckTitle,
    deckRect: const Rect.fromLTWH(_x + 3, 545, _w - 6, 100),
    deckTitleY: 50,
    deckColor: PinchPagesColors.deckPill,
    palette: const PagePalette(
      top: Color(0xFFEFF4EE),
      bottom: Color(0xFFF2F5EF),
      blobA: Color(0xFFA6D4B6),
      blobB: Color(0xFFEFD98A),
      halo: Color(0xFFB4D9C0),
    ),
    pieces: const [
      Piece(
        size: Size(156, 150),
        page: Offset(116, 392),
        pageRot: -0.08,
        deck: Offset(80, 170),
        deckScale: 0.4,
        deckOpacity: 0,
        fade: Interval(0.1, 0.5),
        child: NoteCard(
          text: 'A pottery class for two',
          color: Color(0xFFFFF2B8),
        ),
      ),
      Piece(
        size: Size(156, 150),
        page: Offset(278, 420),
        pageRot: 0.07,
        deck: Offset(180, 170),
        deckScale: 0.4,
        deckOpacity: 0,
        fade: Interval(0.1, 0.5),
        child: NoteCard(
          text: 'Film camera + three rolls',
          color: Color(0xFFFFDCE2),
        ),
      ),
      Piece(
        size: Size(156, 150),
        page: Offset(138, 580),
        pageRot: 0.04,
        deck: Offset(290, 170),
        deckScale: 0.4,
        deckOpacity: 0,
        fade: Interval(0.1, 0.5),
        child: NoteCard(
          text: 'Book of handwritten letters',
          color: Color(0xFFD9F0E1),
        ),
      ),
      Piece(
        size: Size(156, 150),
        page: Offset(290, 606),
        pageRot: -0.06,
        deck: Offset(330, 170),
        deckScale: 0.4,
        deckOpacity: 0,
        fade: Interval(0.1, 0.5),
        child: NoteCard(
          text: 'Concert tickets?',
          color: Color(0xFFE6DDF7),
          tag: 'Maybe',
        ),
      ),
    ],
  ),
  PageSpec(
    id: 'brunch',
    heroTitle: 'Brunch\nRecipe Ideas',
    heroSize: 54,
    caption: 'SAT · 10:05 AM',
    deckTitle: 'Brunch Recipe Ideas',
    deckTitleColor: const Color(0xFFF2A8A2),
    deckRect: const Rect.fromLTWH(_x, 653, _w, 195),
    deckTitleY: 56,
    glow: const Color(0xFF8C5C5A),
    palette: const PagePalette(
      top: Color(0xFFFBEEE6),
      bottom: Color(0xFFFAF0EA),
      blobA: Color(0xFFF2A16A),
      blobB: Color(0xFFEE8D86),
      halo: Color(0xFFF2AE8C),
    ),
    pieces: const [
      Piece(
        size: Size(180, 140),
        page: Offset(118, 604),
        pageRot: -0.07,
        deck: Offset(116, 176),
        deckScale: 0.46,
        deckRot: -0.05,
        child: RecipeCard(name: 'Shakshuka', meta: '25 min · serves 2'),
      ),
      Piece(
        size: Size(300, 224),
        page: Offset(212, 430),
        pageRot: 0.04,
        deck: Offset(230, 160),
        deckScale: 0.5,
        deckRot: 0.03,
        child: PhotoCard(
          asset: 'assets/designs/pinch-pages/brunch.jpg',
          cacheWidth: 700,
        ),
      ),
    ],
  ),
];

/// Index of the page the screen opens on.
const pinchStartPage = 2;
