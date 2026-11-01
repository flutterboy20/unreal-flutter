import 'package:flutter/widgets.dart';

import 'portal_rig.dart';

/// A card-sized layer floating [depth] units behind the window: it slides
/// with the eye and shrinks toward the card centre, so its text sits in the
/// box rather than on the glass.
class PortalLabel extends StatelessWidget {
  const PortalLabel({super.key, required this.rig, required this.depth, required this.halfHeight, required this.child});

  final PortalRig rig;
  final double depth;

  /// Half the card height in logical px: one box unit on screen.
  final double halfHeight;

  /// Fills the card; place the text inside it with an [Align].
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return IgnorePointer(
      child: ListenableBuilder(
        listenable: rig,
        builder: (context, child) {
          final (dx, dy, scale) = rig.parallax(depth);
          return Transform.translate(
            offset: Offset(dx * halfHeight, -dy * halfHeight),
            child: Transform.scale(scale: scale, child: child),
          );
        },
        child: SizedBox.expand(child: child),
      ),
    );
  }
}
