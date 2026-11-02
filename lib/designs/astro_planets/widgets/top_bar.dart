import 'dart:math' as math;

import 'package:flutter/widgets.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../../core/widgets/pressable.dart';
import '../theme.dart';

/// Search · XORE wordmark · 2×2 dots menu.
class TopBar extends StatelessWidget {
  const TopBar({super.key, required this.logo});

  /// 0 → 1: the wordmark resolves out of scattered pixels.
  final Animation<double> logo;

  @override
  Widget build(BuildContext context) {
    return FadeTransition(
      opacity: logo,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: AstroPlanetsSpace.sideInset - 8),
        child: Row(
          children: [
            Pressable(
              scale: 0.85,
              onTap: () {},
              child: const Padding(
                padding: EdgeInsets.all(8),
                child: Icon(LucideIcons.search, size: 15, color: AstroPlanetsColors.icon),
              ),
            ),
            Expanded(
              child: Center(child: _Wordmark(progress: logo)),
            ),
            Pressable(
              scale: 0.85,
              onTap: () {},
              child: const Padding(padding: EdgeInsets.all(10), child: _Dots()),
            ),
          ],
        ),
      ),
    );
  }
}

class _Wordmark extends StatelessWidget {
  const _Wordmark({required this.progress});

  final Animation<double> progress;

  @override
  Widget build(BuildContext context) {
    return RepaintBoundary(
      child: CustomPaint(size: const Size(84, 22), painter: _WordmarkPainter(progress, AstroPlanetsText.logo)),
    );
  }
}

/// Draws the word, then erases it with background-colored specks that
/// disappear as [progress] grows, so the letters "condense" into place.
class _WordmarkPainter extends CustomPainter {
  _WordmarkPainter(this.progress, TextStyle style)
    : _text = TextPainter(
        text: TextSpan(text: 'XORE', style: style),
        textDirection: TextDirection.ltr,
      )..layout(),
      super(repaint: progress);

  final Animation<double> progress;
  final TextPainter _text;

  static final List<(Offset, double)> _specks = () {
    final r = math.Random(7);
    return List.generate(320, (_) => (Offset(r.nextDouble(), r.nextDouble()), r.nextDouble()));
  }();

  @override
  void paint(Canvas canvas, Size size) {
    final origin = Offset((size.width - _text.width) / 2, (size.height - _text.height) / 2);
    _text.paint(canvas, origin);
    final t = progress.value;
    if (t >= 1) return;
    final paint = Paint()..color = AstroPlanetsColors.background;
    final box = origin & Size(_text.width, _text.height);
    for (final (pos, threshold) in _specks) {
      if (threshold < t) continue;
      final radius = 0.9 + 1.4 * (threshold - t);
      canvas.drawCircle(Offset(box.left + pos.dx * box.width, box.top + pos.dy * box.height), radius, paint);
    }
  }

  @override
  bool shouldRepaint(_WordmarkPainter old) => old.progress != progress;
}

class _Dots extends StatelessWidget {
  const _Dots();

  @override
  Widget build(BuildContext context) {
    const dot = DecoratedBox(
      decoration: BoxDecoration(color: AstroPlanetsColors.icon, shape: BoxShape.circle),
      child: SizedBox.square(dimension: 3),
    );
    return const SizedBox.square(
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
