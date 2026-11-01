import 'dart:ui' show ImageFilter;

import 'package:flutter/widgets.dart';

import '../motion.dart';
import '../theme.dart';

/// "Here, your dreams come to life" blurs away as the book opens and
/// "Browse your dreams" settles in its place.
class TitleSwap extends StatelessWidget {
  const TitleSwap({super.key, required this.open});

  final double open;

  @override
  Widget build(BuildContext context) {
    final out = DreamJournalMotion.titleOut.transform(open);
    final into = DreamJournalMotion.titleIn.transform(open);
    return Stack(
      alignment: Alignment.topCenter,
      children: [
        _line('Here, your dreams\ncome to life', 1 - out, -10 * out),
        _line('Browse your dreams', into, 10 * (1 - into)),
      ],
    );
  }

  Widget _line(String text, double opacity, double dy) {
    if (opacity <= 0) return const SizedBox.shrink();
    Widget child = Text(text, textAlign: TextAlign.center, style: DreamJournalText.title);
    final blur = (1 - opacity) * 6;
    if (blur > 0.1) {
      child = ImageFiltered(imageFilter: ImageFilter.blur(sigmaX: blur, sigmaY: blur), child: child);
    }
    return Transform.translate(
      offset: Offset(0, dy),
      child: Opacity(opacity: opacity, child: child),
    );
  }
}
