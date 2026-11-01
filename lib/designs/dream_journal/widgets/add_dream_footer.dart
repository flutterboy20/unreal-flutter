import 'package:flutter/widgets.dart';

import '../theme.dart';
import 'record_type_pill.dart';

/// Shown while the book is closed: the hint and the Record | Type pill.
class AddDreamFooter extends StatelessWidget {
  const AddDreamFooter({super.key, this.onType});

  final VoidCallback? onType;

  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(
          'Add a dream by simply recording a\nvoice message or typing it out',
          textAlign: TextAlign.center,
          style: DreamJournalText.caption,
        ),
        const SizedBox(height: 18),
        RecordTypePill(onType: onType, onRecord: () {}),
      ],
    );
  }
}
