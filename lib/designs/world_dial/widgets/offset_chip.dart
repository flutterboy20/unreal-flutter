import 'package:flutter/material.dart';

import '../../../core/widgets/pressable.dart';
import '../motion.dart';
import '../showcase.dart';
import '../theme.dart';

/// [ + ]  +10h 33m  [ ↺ ]  — appears while the time is scrubbed away from now.
class OffsetChip extends StatelessWidget {
  const OffsetChip({
    super.key,
    required this.label,
    required this.visible,
    required this.onReset,
    required this.onAdd,
  });

  final String label;
  final bool visible;
  final VoidCallback onReset;
  final VoidCallback onAdd;

  @override
  Widget build(BuildContext context) {
    return AnimatedOpacity(
      opacity: visible ? 1 : 0,
      duration: WorldDialMotion.fade,
      child: AnimatedScale(
        scale: visible ? 1 : 0.7,
        duration: WorldDialMotion.chip,
        curve: visible ? WorldDialMotion.overshoot : Curves.easeInCubic,
        child: IgnorePointer(
          ignoring: !visible,
          child: Container(
            height: WorldDialSpace.chip,
            padding: const EdgeInsets.all(4),
            decoration: BoxDecoration(
              color: WorldDialColors.glassStrong,
              borderRadius: BorderRadius.circular(WorldDialSpace.chip / 2),
              border: Border.all(color: WorldDialColors.hairline),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Pressable(
                  onTap: onAdd,
                  child: Container(
                    width: 46,
                    decoration: BoxDecoration(
                      color: WorldDialColors.accent,
                      borderRadius: BorderRadius.circular(14),
                    ),
                    child: const Icon(
                      Icons.add_rounded,
                      size: 20,
                      color: Colors.white,
                    ),
                  ),
                ),
                SizedBox(
                  width: 96,
                  child: Center(child: Text(label, style: WorldDialText.chip)),
                ),
                Pressable(
                  key: WorldDialKeys.reset,
                  onTap: onReset,
                  child: Container(
                    width: 46,
                    decoration: BoxDecoration(
                      color: WorldDialColors.pillLight,
                      borderRadius: BorderRadius.circular(14),
                    ),
                    child: const Icon(
                      Icons.replay_rounded,
                      size: 18,
                      color: WorldDialColors.pillLightText,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
