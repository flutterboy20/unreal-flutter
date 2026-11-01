import 'package:flutter/widgets.dart';

import '../entries.dart';
import '../theme.dart';

/// Upper page of the open spread, as seen upright: the dream's date and text,
/// with the crease along its bottom edge.
class UpperPage extends StatelessWidget {
  const UpperPage({super.key, required this.entry, this.reveal = 1});

  final DreamEntry entry;

  /// How much of the text has been written, 0 to 1.
  final double reveal;

  @override
  Widget build(BuildContext context) {
    final shown = (entry.text.length * reveal).round();
    final body = DreamJournalText.pageBody;
    return DecoratedBox(
      decoration: const BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [
            DreamJournalColors.page,
            DreamJournalColors.pageWarm,
            Color(0xFFADA9AC),
            DreamJournalColors.crease,
          ],
          stops: [0, 0.55, 0.88, 1],
        ),
      ),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(26, 28, 30, 0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(entry.date, style: DreamJournalText.pageDate),
            const SizedBox(height: 10),
            // The unwritten tail keeps its space so lines never re-wrap.
            Text.rich(
              TextSpan(
                children: [
                  TextSpan(text: entry.text.substring(0, shown)),
                  TextSpan(
                    text: entry.text.substring(shown),
                    style: body.copyWith(color: const Color(0x00000000)),
                  ),
                ],
              ),
              style: body,
            ),
          ],
        ),
      ),
    );
  }
}

/// Lower page of the open spread, as seen upright: crease along the top,
/// "Tap to edit" and the page count at the bottom.
class LowerPage extends StatelessWidget {
  const LowerPage({super.key});

  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      decoration: const BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [
            Color(0xFF9A979B),
            Color(0xFFADAAAE),
            DreamJournalColors.page,
            Color(0xFFB9B7BB),
          ],
          stops: [0, 0.1, 0.45, 1],
        ),
      ),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(26, 0, 30, 20),
        child: Align(
          alignment: Alignment.bottomCenter,
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text('Tap to edit', style: DreamJournalText.pageFoot),
              Text('1/1', style: DreamJournalText.pageFoot),
            ],
          ),
        ),
      ),
    );
  }
}
