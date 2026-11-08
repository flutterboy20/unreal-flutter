import 'package:flutter/widgets.dart';

import '../motion.dart';
import '../theme.dart';

/// "8:22" with each digit rolling vertically when it changes, plus the day label.
class BigTime extends StatelessWidget {
  const BigTime({
    super.key,
    required this.time,
    required this.day,
    required this.forward,
    required this.roll,
  });

  final String time;
  final String day;

  /// Digits roll up when time moves forward, down when it moves back.
  final bool forward;

  /// Off while the time is being scrubbed or animated, where many minutes
  /// pass per frame and rolling would only smear; on for real minute ticks.
  final bool roll;

  @override
  Widget build(BuildContext context) {
    final style = WorldDialText.bigTime;
    final chars = time.characters.toList();
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        ClipRect(
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              for (var i = 0; i < chars.length; i++)
                if (!roll)
                  Text(chars[i], key: ValueKey(chars.length - i), style: style)
                else
                  _RollingChar(
                    // Index from the right so "9:59" → "10:00" keeps minutes aligned.
                    key: ValueKey(chars.length - i),
                    char: chars[i],
                    style: style,
                    forward: forward,
                  ),
            ],
          ),
        ),
        const SizedBox(height: 6),
        AnimatedSwitcher(
          duration: WorldDialMotion.fade,
          transitionBuilder: (child, a) => FadeTransition(
            opacity: a,
            child: SlideTransition(
              position: Tween(
                begin: const Offset(0, 0.4),
                end: Offset.zero,
              ).animate(a),
              child: child,
            ),
          ),
          child: Text(day, key: ValueKey(day), style: WorldDialText.day),
        ),
      ],
    );
  }
}

class _RollingChar extends StatelessWidget {
  const _RollingChar({
    super.key,
    required this.char,
    required this.style,
    required this.forward,
  });

  final String char;
  final TextStyle style;
  final bool forward;

  @override
  Widget build(BuildContext context) {
    if (char == ':') return Text(char, style: style);
    final dir = forward ? 1.0 : -1.0;
    return AnimatedSwitcher(
      duration: WorldDialMotion.digit,
      switchInCurve: Curves.easeOutCubic,
      switchOutCurve: Curves.easeInCubic,
      layoutBuilder: (current, previous) =>
          Stack(alignment: Alignment.center, children: [...previous, ?current]),
      transitionBuilder: (child, a) {
        final incoming = child.key == ValueKey(char);
        final begin = Offset(0, incoming ? 0.55 * dir : -0.55 * dir);
        return FadeTransition(
          opacity: a,
          child: SlideTransition(
            position: Tween(begin: begin, end: Offset.zero).animate(a),
            child: child,
          ),
        );
      },
      child: Text(char, key: ValueKey(char), style: style),
    );
  }
}
