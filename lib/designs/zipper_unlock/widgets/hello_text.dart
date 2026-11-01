import 'dart:ui' as ui;

import 'package:flutter/widgets.dart';

import '../motion.dart';
import '../theme.dart';

/// "Hello!" typing in letter by letter: each letter rises, sharpens and
/// fades in, then a sheen sweeps across the word once.
class HelloText extends StatelessWidget {
  const HelloText({super.key, required this.animation});

  final Animation<double> animation;

  static const _word = 'Hello!';

  @override
  Widget build(BuildContext context) {
    final style = ZipperUnlockText.hello;
    return AnimatedBuilder(
      animation: animation,
      builder: (context, _) {
        final t = animation.value;
        final sheen = Curves.easeInOut.transform(((t - 0.62) / 0.38).clamp(0.0, 1.0));
        final letters = Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            for (var i = 0; i < _word.length; i++) _letter(_word[i], style, _letterT(t, i)),
          ],
        );
        if (sheen <= 0 || sheen >= 1) return letters;
        return ShaderMask(
          blendMode: BlendMode.srcATop,
          shaderCallback: (rect) {
            final x = rect.left - rect.width * 0.4 + rect.width * 1.8 * sheen;
            return ui.Gradient.linear(
              Offset(x - 40, rect.top),
              Offset(x + 40, rect.bottom),
              const [Color(0x00FFFFFF), Color(0xCCFFFFFF), Color(0x00FFFFFF)],
              const [0, 0.5, 1],
            );
          },
          child: letters,
        );
      },
    );
  }

  static double _letterT(double t, int i) {
    final start = i * ZipperUnlockMotion.letterStagger;
    return Curves.easeOutCubic.transform(((t - start) / ZipperUnlockMotion.letterSpan).clamp(0.0, 1.0));
  }

  static Widget _letter(String char, TextStyle style, double t) {
    Widget child = Text(char, style: style.copyWith(color: style.color!.withValues(alpha: style.color!.a * t)));
    final blur = 9 * (1 - t);
    if (blur > 0.1) {
      child = ImageFiltered(imageFilter: ui.ImageFilter.blur(sigmaX: blur, sigmaY: blur), child: child);
    }
    return Transform.translate(offset: Offset(0, 14 * (1 - t)), child: child);
  }
}
