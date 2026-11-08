import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../../core/widgets/pressable.dart';
import '../motion.dart';
import '../theme.dart';
import '../world_clock.dart';

/// One city "hand": a thin line from the dial center and a pill whose outer
/// end sits just inside the numerals. Built as a horizontal strip centered on
/// the dial and rotated, so the pill points at its city's hour.
class CityHand extends StatelessWidget {
  const CityHand({
    super.key,
    required this.city,
    required this.angle,
    required this.outerRadius,
    required this.light,
    required this.visible,
    this.onTap,
  });

  final City city;

  /// Clockwise from 12 at the top.
  final double angle;
  final double outerRadius;

  /// White pill (Local, or the focused city).
  final bool light;
  final bool visible;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final a = angle % (2 * math.pi);
    // Labels on the left half read toward the center so they're never upside down.
    final flipped = a > math.pi * 1.06 && a < math.pi * 1.995;
    final lineColor = light ? WorldDialColors.arc : WorldDialColors.handLine;

    return AnimatedOpacity(
      opacity: visible ? 1 : 0,
      duration: WorldDialMotion.focus,
      curve: Curves.easeOutCubic,
      child: AnimatedScale(
        scale: visible ? 1 : 0.35,
        duration: WorldDialMotion.focus,
        curve: visible ? WorldDialMotion.overshoot : Curves.easeInCubic,
        child: IgnorePointer(
          ignoring: !visible,
          child: Transform.rotate(
            angle: angle - math.pi / 2,
            child: SizedBox(
              width: outerRadius * 2,
              height: WorldDialSpace.pillHeight,
              child: Row(
                children: [
                  SizedBox(width: outerRadius + 3),
                  Expanded(
                    child: IgnorePointer(
                      child: Center(
                        child: AnimatedContainer(
                          duration: WorldDialMotion.fade,
                          height: light ? 2 : 1,
                          color: lineColor,
                        ),
                      ),
                    ),
                  ),
                  Pressable(
                    onTap: onTap,
                    scale: 0.88,
                    child: _Pill(city: city, light: light, flipped: flipped),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _Pill extends StatelessWidget {
  const _Pill({required this.city, required this.light, required this.flipped});

  final City city;
  final bool light;
  final bool flipped;

  @override
  Widget build(BuildContext context) {
    final fg = light ? WorldDialColors.pillLightText : WorldDialColors.text;
    return AnimatedContainer(
      duration: WorldDialMotion.focus,
      curve: Curves.easeOutCubic,
      height: WorldDialSpace.pillHeight,
      padding: const EdgeInsets.symmetric(horizontal: 11),
      decoration: BoxDecoration(
        color: light ? WorldDialColors.pillLight : WorldDialColors.glassStrong,
        borderRadius: BorderRadius.circular(WorldDialSpace.pillHeight / 2),
        border: Border.all(
          color: light ? Colors.transparent : WorldDialColors.hairline,
        ),
        boxShadow: light
            ? const [
                BoxShadow(
                  color: Color(0x40000000),
                  blurRadius: 10,
                  offset: Offset(0, 3),
                ),
              ]
            : null,
      ),
      alignment: Alignment.center,
      // Turning the content half a turn re-orients the label smoothly when
      // the hand crosses between the dial's halves.
      child: AnimatedRotation(
        turns: flipped ? 0.5 : 0,
        duration: WorldDialMotion.flip,
        curve: Curves.easeInOutCubic,
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (city.isLocal) ...[
              Transform.rotate(
                angle: -math.pi / 2,
                child: Icon(Icons.near_me_rounded, size: 12, color: fg),
              ),
              const SizedBox(width: 5),
            ],
            AnimatedDefaultTextStyle(
              duration: WorldDialMotion.focus,
              style: WorldDialText.pill.copyWith(color: fg),
              child: Text(city.name),
            ),
          ],
        ),
      ),
    );
  }
}
