import 'package:flutter/widgets.dart';

import '../theme.dart';

/// Dark stack-card surface: plum-grey base with a soft radial glow in the
/// middle and a faint light edge. [lift] brightens the glow on press.
class DeckSurface extends StatelessWidget {
  const DeckSurface({
    super.key,
    required this.color,
    required this.radius,
    this.glow,
    this.lift = 0,
  });

  final Color color;
  final Color? glow;
  final double lift;
  final double radius;

  @override
  Widget build(BuildContext context) {
    final glow = this.glow;
    return DecoratedBox(
      decoration: BoxDecoration(
        color: color,
        gradient: glow == null
            ? null
            : RadialGradient(
                center: const Alignment(0, 0.2),
                radius: 0.95 + lift * 0.15,
                colors: [
                  Color.lerp(glow, const Color(0xFFFFFFFF), lift * 0.12)!,
                  Color.lerp(glow, color, 0.45)!,
                  color,
                ],
                stops: const [0, 0.5, 1],
              ),
        border: Border.all(color: PinchPagesColors.deckEdge),
        borderRadius: BorderRadius.circular(radius),
      ),
    );
  }
}
