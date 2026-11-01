import 'package:flutter/widgets.dart';

import '../motion.dart';
import '../theme.dart';

/// Soft light behind the focused cover, tinted by it. Morphs to each new
/// cover's colour.
class AmbientGlow extends StatelessWidget {
  const AmbientGlow({
    super.key,
    required this.color,
    required this.focusY,
    required this.strength,
  });

  final Color color;

  /// Vertical centre of the glow as an alignment, -1..1.
  final double focusY;
  final double strength;

  @override
  Widget build(BuildContext context) {
    return TweenAnimationBuilder<Color?>(
      tween: ColorTween(end: color),
      duration: VinylConstellationMotion.glow,
      curve: Curves.easeOut,
      builder: (context, c, _) {
        final tint = c ?? color;
        return TweenAnimationBuilder<double>(
          tween: Tween(end: strength),
          duration: VinylConstellationMotion.morph,
          curve: Curves.easeInOut,
          // Opaque stops: mixing translucent and opaque stops makes the
          // gradient brighten in a ring between them.
          builder: (context, s, _) {
            Color mix(double a) => Color.alphaBlend(tint.withValues(alpha: a), VinylConstellationColors.background);
            return DecoratedBox(
              decoration: BoxDecoration(
                gradient: RadialGradient(
                  center: Alignment(0, focusY),
                  radius: 1.05,
                  colors: [
                    mix(s),
                    mix(s * 0.55),
                    mix(s * 0.18),
                    VinylConstellationColors.background,
                    VinylConstellationColors.vignette,
                  ],
                  stops: const [0, 0.25, 0.5, 0.8, 1],
                ),
              ),
            );
          },
        );
      },
    );
  }
}
