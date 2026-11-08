import 'package:flutter/widgets.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../theme.dart';

/// The "+  Share with Dot  🎤" input pill at the bottom of every page.
class ComposerBar extends StatelessWidget {
  const ComposerBar({super.key});

  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      decoration: BoxDecoration(
        color: PinchPagesColors.composer,
        borderRadius: BorderRadius.circular(23),
        border: Border.all(color: const Color(0x66FFFFFF)),
      ),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16),
        child: Row(
          children: [
            const Icon(
              LucideIcons.plus,
              size: 18,
              color: PinchPagesColors.inkMuted,
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Text('Share with Dot', style: PinchPagesText.composer),
            ),
            const Icon(
              LucideIcons.mic,
              size: 17,
              color: PinchPagesColors.inkMuted,
            ),
          ],
        ),
      ),
    );
  }
}
