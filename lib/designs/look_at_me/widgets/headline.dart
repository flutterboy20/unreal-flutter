import 'package:flutter/widgets.dart';
import 'package:flutter_animate/flutter_animate.dart';

import '../motion.dart';
import '../theme.dart';
import 'rig.dart';

/// "WITHOUT ALARMS WE'D SLEEP FOREVER". The grey words drift against the
/// head turn, so the type sits on a deeper layer than the character.
class Headline extends StatelessWidget {
  const Headline({super.key, required this.rig});

  final LookRig rig;

  @override
  Widget build(BuildContext context) {
    final style = LookAtMeText.headline;
    final grey = style.copyWith(color: LookAtMeColors.muted);
    Widget drift(Widget child) => ListenableBuilder(
      listenable: rig,
      builder: (_, child) => Transform.translate(offset: Offset(-rig.turn * 7, -rig.pitch * 3), child: child),
      child: child,
    );
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text('WITHOUT', style: style),
        Text('ALARMS', style: style),
        Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text('WE’D ', style: style),
            drift(Text('SLEEP', style: grey)),
          ],
        ),
        drift(Text('FOREVER', style: grey)),
      ]
          .animate(interval: LookAtMeMotion.stagger)
          .fadeIn(duration: LookAtMeMotion.enter, curve: LookAtMeMotion.enterCurve)
          .slideY(begin: 0.35, duration: LookAtMeMotion.enter, curve: LookAtMeMotion.enterCurve),
    );
  }
}
