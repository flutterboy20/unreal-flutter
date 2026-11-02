import 'dart:math' as math;

import 'package:flutter/widgets.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../../core/widgets/pressable.dart';
import '../showcase.dart';
import '../theme.dart';

/// Search · XORE wordmark · 2×2 dots menu. Turns white over space and,
/// on the article, becomes BACK · spaced subject · dots.
class TopBar extends StatelessWidget {
  const TopBar({
    super.key,
    required this.logo,
    required this.dark,
    required this.article,
    required this.subject,
    required this.onLogo,
    required this.onBack,
  });

  /// 0 → 1: the wordmark resolves out of scattered pixels.
  final Animation<double> logo;

  /// 0 = on the white picker, 1 = over space.
  final Animation<double> dark;

  /// 0 → 1: swaps to the article header.
  final Animation<double> article;
  final String subject;
  final VoidCallback onLogo;
  final VoidCallback onBack;

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: Listenable.merge([dark, article]),
      builder: (context, _) {
        final color = Color.lerp(AstroPlanetsColors.icon, AstroPlanetsColors.onSpace, dark.value)!;
        final a = article.value;
        return FadeTransition(
          opacity: logo,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: AstroPlanetsSpace.sideInset - 8),
            child: Row(
              children: [
                SizedBox(
                  width: 52,
                  child: Stack(
                    alignment: Alignment.centerLeft,
                    children: [
                      if (a < 1)
                        Opacity(
                          opacity: 1 - a,
                          child: Pressable(
                            scale: 0.85,
                            onTap: () {},
                            child: Padding(
                              padding: const EdgeInsets.all(8),
                              child: Icon(LucideIcons.search, size: 15, color: color),
                            ),
                          ),
                        ),
                      if (a > 0)
                        Opacity(
                          opacity: a,
                          child: Pressable(
                            key: AstroPlanetsKeys.back,
                            scale: 0.9,
                            onTap: onBack,
                            child: Padding(
                              padding: const EdgeInsets.fromLTRB(8, 10, 8, 10),
                              child: Text('BACK', style: AstroPlanetsText.back),
                            ),
                          ),
                        ),
                    ],
                  ),
                ),
                Expanded(
                  child: Stack(
                    alignment: Alignment.center,
                    children: [
                      if (a < 1)
                        Opacity(
                          opacity: 1 - a,
                          child: Pressable(
                            key: AstroPlanetsKeys.logo,
                            scale: 0.92,
                            onTap: onLogo,
                            child: Padding(
                              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
                              child: _Wordmark(
                                progress: logo,
                                color: Color.lerp(AstroPlanetsColors.ink, AstroPlanetsColors.onSpace, dark.value)!,
                              ),
                            ),
                          ),
                        ),
                      if (a > 0)
                        Opacity(
                          opacity: a,
                          child: Transform.translate(
                            offset: Offset(0, 6 * (1 - a)),
                            child: Padding(
                              padding: const EdgeInsets.only(left: 7),
                              child: Text(
                                subject.toUpperCase(),
                                style: AstroPlanetsText.label.copyWith(
                                  color: AstroPlanetsColors.onSpace,
                                  letterSpacing: 7,
                                ),
                              ),
                            ),
                          ),
                        ),
                    ],
                  ),
                ),
                SizedBox(
                  width: 52,
                  child: Align(
                    alignment: Alignment.centerRight,
                    child: Pressable(
                      scale: 0.85,
                      onTap: () {},
                      child: Padding(
                        padding: const EdgeInsets.all(10),
                        child: _Dots(color: color),
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}

class _Wordmark extends StatelessWidget {
  const _Wordmark({required this.progress, required this.color});

  final Animation<double> progress;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return RepaintBoundary(
      child: CustomPaint(
        size: const Size(84, 22),
        painter: _WordmarkPainter(progress, AstroPlanetsText.logo.copyWith(color: color), color),
      ),
    );
  }
}

/// Draws the word, then erases it with transparent specks that disappear
/// as [progress] grows, so the letters "condense" into place.
class _WordmarkPainter extends CustomPainter {
  _WordmarkPainter(this.progress, TextStyle style, this.color)
    : _text = TextPainter(
        text: TextSpan(text: 'XORE', style: style),
        textDirection: TextDirection.ltr,
      )..layout(),
      super(repaint: progress);

  final Animation<double> progress;
  final Color color;
  final TextPainter _text;

  static final List<(Offset, double)> _specks = () {
    final r = math.Random(7);
    return List.generate(320, (_) => (Offset(r.nextDouble(), r.nextDouble()), r.nextDouble()));
  }();

  @override
  void paint(Canvas canvas, Size size) {
    final origin = Offset((size.width - _text.width) / 2, (size.height - _text.height) / 2);
    final t = progress.value;
    final box = origin & Size(_text.width, _text.height);
    canvas.saveLayer(box.inflate(4), Paint());
    _text.paint(canvas, origin);
    if (t < 1) {
      final erase = Paint()..blendMode = BlendMode.clear;
      for (final (pos, threshold) in _specks) {
        if (threshold < t) continue;
        canvas.drawCircle(
          Offset(box.left + pos.dx * box.width, box.top + pos.dy * box.height),
          0.9 + 1.4 * (threshold - t),
          erase,
        );
      }
    }
    canvas.restore();
  }

  @override
  bool shouldRepaint(_WordmarkPainter old) => old.progress != progress || old.color != color;
}

class _Dots extends StatelessWidget {
  const _Dots({required this.color});

  final Color color;

  @override
  Widget build(BuildContext context) {
    final dot = DecoratedBox(
      decoration: BoxDecoration(color: color, shape: BoxShape.circle),
      child: const SizedBox.square(dimension: 3),
    );
    return SizedBox.square(
      dimension: 10,
      child: Column(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [dot, dot]),
          Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [dot, dot]),
        ],
      ),
    );
  }
}
