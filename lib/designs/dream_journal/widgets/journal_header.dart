import 'package:flutter/widgets.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../../core/widgets/pressable.dart';
import '../theme.dart';

/// Today's date, centred, with the settings sliders on the right.
class JournalHeader extends StatelessWidget {
  const JournalHeader({super.key});

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 24,
      width: double.infinity,
      child: Stack(
        alignment: Alignment.center,
        children: [
          Text('Wednesday, 28 May', style: DreamJournalText.date),
          Positioned(
            right: 22,
            child: Pressable(
              scale: 0.85,
              onTap: () {},
              child: const Icon(LucideIcons.slidersVertical, size: 20, color: DreamJournalColors.textMid),
            ),
          ),
        ],
      ),
    );
  }
}
