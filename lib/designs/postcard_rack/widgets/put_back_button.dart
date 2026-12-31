import 'package:flutter/material.dart';

import '../../../core/widgets/pressable.dart';
import '../motion.dart';
import '../theme.dart';

/// Rises from the bottom while a card is out.
class PutBackButton extends StatelessWidget {
  const PutBackButton({super.key, required this.visible, required this.onTap});

  final bool visible;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return IgnorePointer(
      ignoring: !visible,
      child: AnimatedSlide(
        offset: visible ? Offset.zero : const Offset(0, 0.35),
        duration: PostcardRackMotion.label,
        curve: visible ? Curves.easeOutCubic : Curves.easeIn,
        child: AnimatedOpacity(
          opacity: visible ? 1 : 0,
          duration: PostcardRackMotion.label,
          child: Pressable(
            onTap: onTap,
            // The pill is slim, so the area around it counts too.
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
              child: DecoratedBox(
                decoration: const ShapeDecoration(
                  color: PostcardRackColors.ink,
                  shape: StadiumBorder(),
                  shadows: [BoxShadow(color: Color(0x40402008), blurRadius: 14, offset: Offset(0, 5))],
                ),
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(15, 8.5, 15, 8.5),
                  child: Text('Put back', style: PostcardRackText.button),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
