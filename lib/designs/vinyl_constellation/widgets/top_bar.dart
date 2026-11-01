import 'package:flutter/material.dart';

import '../../../core/widgets/pressable.dart';
import '../motion.dart';
import '../showcase.dart';
import '../theme.dart';

/// Stack view: constellation toggle on the right.
/// Constellation view: back-to-stack on the left, history on the right.
class TopBar extends StatelessWidget {
  const TopBar({
    super.key,
    required this.graph,
    required this.canGoBack,
    required this.onGraph,
    required this.onStack,
    required this.onHistory,
  });

  final bool graph;
  final bool canGoBack;
  final VoidCallback onGraph;
  final VoidCallback onStack;
  final VoidCallback onHistory;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 44,
      child: Row(
        children: [
          _Fade(
            visible: graph,
            child: _IconButton(
              key: VinylConstellationKeys.stackToggle,
              icon: Icons.bubble_chart_outlined,
              onTap: onStack,
            ),
          ),
          const Spacer(),
          AnimatedSwitcher(
            duration: VinylConstellationMotion.label,
            switchInCurve: Curves.easeOutBack,
            transitionBuilder: (child, a) => RotationTransition(
              turns: Tween(begin: -0.15, end: 0.0).animate(a),
              child: ScaleTransition(scale: a, child: FadeTransition(opacity: a, child: child)),
            ),
            child: graph
                ? AnimatedOpacity(
                    key: const ValueKey('history'),
                    opacity: canGoBack ? 1 : 0.35,
                    duration: VinylConstellationMotion.label,
                    child: _IconButton(
                      key: VinylConstellationKeys.history,
                      icon: Icons.history_rounded,
                      onTap: onHistory,
                    ),
                  )
                : _IconButton(
                    key: VinylConstellationKeys.graphToggle,
                    icon: Icons.hub_outlined,
                    onTap: onGraph,
                  ),
          ),
        ],
      ),
    );
  }
}

class _Fade extends StatelessWidget {
  const _Fade({required this.visible, required this.child});

  final bool visible;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return IgnorePointer(
      ignoring: !visible,
      child: AnimatedOpacity(
        opacity: visible ? 1 : 0,
        duration: VinylConstellationMotion.label,
        child: AnimatedScale(
          scale: visible ? 1 : 0.6,
          duration: VinylConstellationMotion.label,
          curve: Curves.easeOutBack,
          child: child,
        ),
      ),
    );
  }
}

class _IconButton extends StatelessWidget {
  const _IconButton({super.key, required this.icon, required this.onTap});

  final IconData icon;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Pressable(
      scale: 0.82,
      onTap: onTap,
      child: SizedBox(
        width: 44,
        height: 44,
        child: Icon(icon, size: 21, color: VinylConstellationColors.icon),
      ),
    );
  }
}
