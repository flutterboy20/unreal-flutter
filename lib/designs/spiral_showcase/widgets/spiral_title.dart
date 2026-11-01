import 'package:flutter/widgets.dart';
import 'package:flutter_animate/flutter_animate.dart';

import '../motion.dart';
import '../theme.dart';

/// "Showcase 16 — The Spiral", letters rising in one after another.
class SpiralTitle extends StatelessWidget {
  const SpiralTitle({super.key});

  static const text = 'Showcase 16 — The Spiral';

  @override
  Widget build(BuildContext context) {
    final style = SpiralShowcaseText.title;
    return FittedBox(
      fit: BoxFit.scaleDown,
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          for (var i = 0; i < text.length; i++)
            ClipRect(
              child: Text(text[i], style: style)
                  .animate(delay: SpiralShowcaseMotion.titleStagger * i)
                  .slideY(
                    begin: 1.1,
                    duration: SpiralShowcaseMotion.titleLetter,
                    curve: Curves.easeOutCubic,
                  ),
            ),
        ],
      ),
    );
  }
}
