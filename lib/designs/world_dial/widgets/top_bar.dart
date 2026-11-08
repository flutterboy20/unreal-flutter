import 'package:flutter/material.dart';

import '../../../core/widgets/pressable.dart';
import '../showcase.dart';
import '../theme.dart';
import 'glass_circle.dart';

/// ··· button, City | Time segmented control, aperture button.
class TopBar extends StatelessWidget {
  const TopBar({super.key, required this.onCity, required this.focused});

  final VoidCallback onCity;

  /// Name of the focused city, shown in the City segment while one is solo.
  final String? focused;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: WorldDialSpace.topBar,
      child: Row(
        children: [
          const GlassCircle(
            size: WorldDialSpace.topBar,
            child: Icon(
              Icons.more_horiz_rounded,
              color: WorldDialColors.text,
              size: 22,
            ),
          ),
          const Spacer(),
          Container(
            height: WorldDialSpace.topBar + 2,
            padding: const EdgeInsets.all(3),
            decoration: BoxDecoration(
              color: WorldDialColors.glass,
              borderRadius: BorderRadius.circular(30),
              border: Border.all(color: WorldDialColors.hairline),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Pressable(
                  key: WorldDialKeys.citySegment,
                  onTap: onCity,
                  child: AnimatedContainer(
                    duration: const Duration(milliseconds: 300),
                    curve: Curves.easeOutCubic,
                    padding: const EdgeInsets.symmetric(horizontal: 14),
                    alignment: Alignment.center,
                    decoration: BoxDecoration(
                      color: WorldDialColors.glassHighlight,
                      borderRadius: BorderRadius.circular(30),
                    ),
                    child: AnimatedSize(
                      duration: const Duration(milliseconds: 300),
                      curve: Curves.easeOutCubic,
                      child: AnimatedSwitcher(
                        duration: const Duration(milliseconds: 250),
                        child: Row(
                          key: ValueKey(focused),
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            if (focused != null) ...[
                              const Icon(
                                Icons.place_rounded,
                                size: 14,
                                color: WorldDialColors.text,
                              ),
                              const SizedBox(width: 4),
                            ],
                            Text(
                              focused ?? 'City',
                              style: WorldDialText.segment,
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 14),
                  child: Text('Time', style: WorldDialText.segment),
                ),
              ],
            ),
          ),
          const Spacer(),
          const GlassCircle(
            size: WorldDialSpace.topBar,
            child: Icon(
              Icons.camera_outlined,
              color: WorldDialColors.text,
              size: 22,
            ),
          ),
        ],
      ),
    );
  }
}
