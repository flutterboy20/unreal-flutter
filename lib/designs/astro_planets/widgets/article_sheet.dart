import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';

import '../planets.dart';
import '../showcase.dart';
import '../theme.dart';

/// The white "Read more" article: tabs, title, intro, a swipeable photo
/// strip and a "Formation" section. Blocks fade in from grey one after
/// another as [content] runs (GIF 7.3–7.7 s).
class ArticleSheet extends StatefulWidget {
  const ArticleSheet({super.key, required this.subject, required this.planet, required this.content});

  /// "Moon" or the planet's name.
  final String subject;

  /// Null when the article is about the Moon.
  final Planet? planet;
  final Animation<double> content;

  @override
  State<ArticleSheet> createState() => _ArticleSheetState();
}

class _ArticleSheetState extends State<ArticleSheet> {
  static const _tabs = ['DISCOVER', 'HISTORY', 'DIAGRAM'];
  static const _tabX = [0.0, 143.0, 281.0];
  static const _moonPhotos = [
    'assets/designs/astro-planets/article/bootprint.jpg',
    'assets/designs/astro-planets/article/rover.jpg',
    'assets/designs/astro-planets/article/earthrise.jpg',
  ];

  late final _pages = PageController(viewportFraction: 0.79, initialPage: 1);
  int _tab = 0;

  @override
  void dispose() {
    _pages.dispose();
    super.dispose();
  }

  String get _intro => widget.planet == null
      ? 'Is an astronomical body that orbits planet Earth, being Earth\'s only permanent natural satellite. '
            'It is the fifth-largest natural satellite in the Solar System, and the largest among planetary '
            'satellites relative to the size of the planet that it orbits.'
      : '${widget.planet!.blurb.replaceAll('\n', ' ')} It is one of the eight planets that travel around the Sun.';

  String get _formation => widget.planet == null
      ? 'The Moon is thought to have formed about 4.51 billion years ago, not long after Earth. The most widely '
            'accepted explanation is that the Moon formed from the debris left over after a giant impact '
            'between Earth and a Mars-sized body called Theia.'
      : '${widget.planet!.name} formed about 4.6 billion years ago, when gravity pulled the swirling gas and '
            'dust of the young Solar System together into a growing world.';

  @override
  Widget build(BuildContext context) {
    const inset = AstroPlanetsSpace.articleInset;
    return AnimatedBuilder(
      animation: widget.content,
      builder: (context, _) {
        final c = widget.content.value;
        Widget block(int i, Widget child, {double dx = 0}) {
          final k = ((c - i * 0.09) / 0.55).clamp(0.0, 1.0);
          return Opacity(
            opacity: 0.15 + 0.85 * k,
            child: Transform.translate(offset: Offset(dx * (1 - k), 10 * (1 - k)), child: child),
          );
        }

        return ListView(
          padding: const EdgeInsets.only(top: 26, bottom: 48),
          physics: const ClampingScrollPhysics(),
          children: [
            block(
              0,
              Padding(
                padding: const EdgeInsets.only(left: inset),
                child: _tabRow(),
              ),
            ),
            const SizedBox(height: 60),
            block(
              1,
              Padding(
                padding: const EdgeInsets.only(left: inset),
                child: Text('The ${widget.subject}', style: AstroPlanetsText.articleTitle),
              ),
            ),
            const SizedBox(height: 33),
            block(
              2,
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: inset),
                child: Text(_intro, style: AstroPlanetsText.articleBody),
              ),
            ),
            const SizedBox(height: 30),
            block(3, SizedBox(height: 125, child: _strip()), dx: 60),
            const SizedBox(height: 50),
            block(
              4,
              Padding(
                padding: const EdgeInsets.only(left: inset),
                child: Text('Formation', style: AstroPlanetsText.articleHeading),
              ),
            ),
            const SizedBox(height: 34),
            block(
              5,
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: inset),
                child: Text(_formation, style: AstroPlanetsText.articleBody),
              ),
            ),
          ],
        );
      },
    );
  }

  Widget _tabRow() {
    final style = AstroPlanetsText.tab;
    double width(String s) => (TextPainter(
      text: TextSpan(text: s, style: style),
      textDirection: TextDirection.ltr,
    )..layout()).width;
    return SizedBox(
      height: 32,
      child: Stack(
        clipBehavior: Clip.none,
        children: [
          for (var i = 0; i < _tabs.length; i++)
            Positioned(
              left: _tabX[i] - 8,
              top: -10,
              child: GestureDetector(
                behavior: HitTestBehavior.opaque,
                onTap: () {
                  HapticFeedback.selectionClick();
                  setState(() => _tab = i);
                },
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(8, 10, 8, 10),
                  child: AnimatedDefaultTextStyle(
                    duration: const Duration(milliseconds: 220),
                    style: style.copyWith(color: i == _tab ? AstroPlanetsColors.ink : AstroPlanetsColors.tabMuted),
                    child: Text(_tabs[i]),
                  ),
                ),
              ),
            ),
          AnimatedPositioned(
            duration: const Duration(milliseconds: 320),
            curve: Curves.easeOutCubic,
            left: _tabX[_tab],
            top: 29,
            width: width(_tabs[_tab]) - (style.letterSpacing ?? 0),
            height: 2,
            child: const ColoredBox(color: AstroPlanetsColors.underline),
          ),
        ],
      ),
    );
  }

  Widget _strip() {
    final dpr = MediaQuery.devicePixelRatioOf(context);
    final photos = widget.planet == null || widget.planet!.hasMoon ? _moonPhotos : <String>[];
    final tiles = <Widget>[
      for (final p in photos) Image.asset(p, fit: BoxFit.cover, cacheWidth: (300 * dpr).round()),
      if (photos.isEmpty) ...[
        const ColoredBox(color: Color(0xFF0C0C0C)),
        ColoredBox(
          color: const Color(0xFF0C0C0C),
          child: Padding(
            padding: const EdgeInsets.all(12),
            child: Image.asset(widget.planet!.asset, cacheWidth: (110 * dpr).round()),
          ),
        ),
        const ColoredBox(color: Color(0xFF0C0C0C)),
      ],
    ];
    return PageView.builder(
      key: AstroPlanetsKeys.strip,
      controller: _pages,
      itemCount: tiles.length,
      itemBuilder: (context, i) => AnimatedBuilder(
        animation: _pages,
        child: tiles[i],
        builder: (context, child) {
          // Slight parallax: the photo drifts against the swipe.
          final page = _pages.hasClients && _pages.position.haveDimensions ? _pages.page ?? 1.0 : 1.0;
          final d = (i - page).clamp(-1.0, 1.0);
          return Padding(
            padding: const EdgeInsets.symmetric(horizontal: 7),
            child: ClipRect(
              child: Transform.scale(
                scale: 1.12,
                child: Transform.translate(offset: Offset(-d * 18, 0), child: child),
              ),
            ),
          );
        },
      ),
    );
  }
}
