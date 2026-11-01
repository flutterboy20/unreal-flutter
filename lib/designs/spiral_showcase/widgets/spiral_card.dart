import 'package:flutter/widgets.dart';

import '../theme.dart';

/// One rounded card: a static face plus the per-frame shade and sheen.
/// The face sits behind its own repaint boundary, so moving or dimming the
/// card never repaints the image.
class SpiralCard extends StatelessWidget {
  const SpiralCard({
    super.key,
    required this.face,
    required this.shade,
    required this.sheen,
  });

  final Widget face;
  final double shade;
  final double sheen;

  static const _radius = BorderRadius.all(Radius.circular(SpiralShowcaseSpace.cardRadius));

  @override
  Widget build(BuildContext context) {
    return Stack(
      fit: StackFit.expand,
      children: [
        RepaintBoundary(
          child: ClipRRect(borderRadius: _radius, child: face),
        ),
        if (sheen > 0 && sheen < 1)
          DecoratedBox(
            decoration: BoxDecoration(
              borderRadius: _radius,
              gradient: LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: const [Color(0x00FFFFFF), Color(0x40FFFFFF), Color(0x00FFFFFF)],
                stops: [
                  (-0.35 + 1.7 * sheen).clamp(0.0, 1.0),
                  (-0.2 + 1.7 * sheen).clamp(0.0, 1.0),
                  (-0.05 + 1.7 * sheen).clamp(0.0, 1.0),
                ],
              ),
            ),
          ),
        if (shade > 0)
          DecoratedBox(
            decoration: BoxDecoration(
              borderRadius: _radius,
              color: SpiralShowcaseColors.background.withValues(alpha: shade),
            ),
          ),
      ],
    );
  }
}
