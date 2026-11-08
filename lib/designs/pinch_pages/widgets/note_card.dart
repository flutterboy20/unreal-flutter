import 'package:flutter/widgets.dart';

import '../theme.dart';
import 'paper_card.dart';

/// A tinted sticky note for the brainstorming page.
class NoteCard extends StatelessWidget {
  const NoteCard({
    super.key,
    required this.text,
    required this.color,
    this.tag = 'Idea',
  });

  final String text;
  final Color color;
  final String tag;

  @override
  Widget build(BuildContext context) {
    return PaperCard(
      color: color,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(text, style: PinchPagesText.serif.copyWith(fontSize: 17)),
          const Spacer(),
          Text(
            tag,
            style: PinchPagesText.tag.copyWith(color: const Color(0x80000000)),
          ),
        ],
      ),
    );
  }
}
