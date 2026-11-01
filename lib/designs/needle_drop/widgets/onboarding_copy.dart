import 'package:flutter/widgets.dart';
import 'package:flutter_animate/flutter_animate.dart';

import '../motion.dart';
import '../theme.dart';

/// The headline at the bottom. A new line fades in word by word while the
/// old one fades out; null clears it.
class OnboardingCopy extends StatelessWidget {
  const OnboardingCopy({super.key, required this.text});

  final String? text;

  @override
  Widget build(BuildContext context) {
    final style = NeedleDropText.copy;
    return AnimatedSwitcher(
      duration: NeedleDropMotion.copySwap,
      switchInCurve: Curves.easeOut,
      switchOutCurve: Curves.easeIn,
      layoutBuilder: (current, previous) => Stack(
        alignment: Alignment.bottomLeft,
        children: [...previous, ?current],
      ),
      child: text == null
          ? const SizedBox(key: ValueKey('none'), width: double.infinity)
          : SizedBox(
              key: ValueKey(text),
              width: double.infinity,
              child: Wrap(
                children: [
                  for (final w in text!.split(' ')) Text('$w ', style: style),
                ]
                    .animate(interval: NeedleDropMotion.wordStagger)
                    .fadeIn(duration: 420.ms, curve: Curves.easeOut)
                    .slideY(begin: 0.35, curve: NeedleDropMotion.enterCurve),
              ),
            ),
    );
  }
}
