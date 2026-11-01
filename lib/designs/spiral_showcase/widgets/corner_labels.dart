import 'package:flutter/widgets.dart';

import '../theme.dart';

/// Template chrome in the four corners. The top-right variant tag swaps
/// while the camera is dived in.
class CornerLabels extends StatelessWidget {
  const CornerLabels({super.key, required this.diving});

  final bool diving;

  @override
  Widget build(BuildContext context) {
    final pad = MediaQuery.paddingOf(context);
    final label = SpiralShowcaseText.label;
    const edge = SpiralShowcaseSpace.edge;
    return Padding(
      padding: EdgeInsets.fromLTRB(edge, pad.top + edge, edge, pad.bottom + edge + 3),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text('rico', style: SpiralShowcaseText.logo),
              AnimatedSwitcher(
                duration: const Duration(milliseconds: 260),
                transitionBuilder: (child, anim) => FadeTransition(
                  opacity: anim,
                  child: SlideTransition(
                    position: Tween(begin: const Offset(0, 0.6), end: Offset.zero).animate(anim),
                    child: child,
                  ),
                ),
                child: Text(
                  diving ? 'DIVE VARIANT' : 'NORMAL VARIANT',
                  key: ValueKey(diving),
                  style: label,
                ),
              ),
            ],
          ),
          const Spacer(),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text('JITTER', style: label),
              Text('MOTION', style: label),
              Text('TEMPLATE', style: label),
            ],
          ),
        ],
      ),
    );
  }
}
