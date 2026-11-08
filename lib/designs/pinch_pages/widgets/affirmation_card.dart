import 'package:flutter/widgets.dart';

import '../theme.dart';
import 'paper_card.dart';

/// "I thrive in new environments…" serif card, tagged Daily Affirmation.
class AffirmationCard extends StatelessWidget {
  const AffirmationCard({
    super.key,
    required this.text,
    this.tag = 'Daily Affirmation',
  });

  final String text;
  final String tag;

  @override
  Widget build(BuildContext context) {
    return PaperCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(text, style: PinchPagesText.serif),
          const Spacer(),
          Text(tag, style: PinchPagesText.tag),
        ],
      ),
    );
  }
}
