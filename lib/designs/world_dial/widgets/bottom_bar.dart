import 'package:flutter/material.dart';

import '../../../core/widgets/pressable.dart';
import '../showcase.dart';
import '../theme.dart';
import 'glass_circle.dart';

/// List | Clock tab pill and the round + button.
class BottomBar extends StatelessWidget {
  const BottomBar({super.key, required this.onAdd});

  final VoidCallback onAdd;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: WorldDialSpace.tabBar,
      child: Row(
        children: [
          Container(
            width: 184,
            padding: const EdgeInsets.all(4),
            decoration: BoxDecoration(
              color: WorldDialColors.glass,
              borderRadius: BorderRadius.circular(WorldDialSpace.tabBar / 2),
              border: Border.all(color: WorldDialColors.hairline),
            ),
            child: Row(
              children: [
                Expanded(
                  child: Pressable(
                    onTap: () {},
                    child: _Tab(
                      icon: Icons.format_list_bulleted_rounded,
                      label: 'List',
                      color: WorldDialColors.text,
                    ),
                  ),
                ),
                Expanded(
                  child: Container(
                    decoration: BoxDecoration(
                      color: WorldDialColors.glassHighlight,
                      borderRadius: BorderRadius.circular(
                        WorldDialSpace.tabBar / 2,
                      ),
                    ),
                    child: const _Tab(
                      icon: Icons.watch_later_rounded,
                      label: 'Clock',
                      color: WorldDialColors.accent,
                    ),
                  ),
                ),
              ],
            ),
          ),
          const Spacer(),
          GlassCircle(
            key: WorldDialKeys.add,
            size: WorldDialSpace.tabBar,
            onTap: onAdd,
            child: const Icon(
              Icons.add_rounded,
              color: WorldDialColors.text,
              size: 28,
            ),
          ),
        ],
      ),
    );
  }
}

class _Tab extends StatelessWidget {
  const _Tab({required this.icon, required this.label, required this.color});

  final IconData icon;
  final String label;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        Icon(icon, size: 22, color: color),
        const SizedBox(height: 2),
        Text(label, style: WorldDialText.tab.copyWith(color: color)),
      ],
    );
  }
}
