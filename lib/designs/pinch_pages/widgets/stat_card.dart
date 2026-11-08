import 'package:flutter/widgets.dart';

import '../theme.dart';
import 'paper_card.dart';

/// Character sheet card: a heading and label/value rows.
class StatCard extends StatelessWidget {
  const StatCard({super.key, required this.heading, required this.rows});

  final String heading;
  final List<(String, String)> rows;

  @override
  Widget build(BuildContext context) {
    return PaperCard(
      padding: const EdgeInsets.fromLTRB(18, 18, 18, 14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(heading, style: PinchPagesText.dateBold.copyWith(fontSize: 22)),
          const SizedBox(height: 12),
          for (final (label, value) in rows)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 4),
              child: Row(
                children: [
                  Expanded(
                    child: Text(
                      label,
                      style: PinchPagesText.serif.copyWith(fontSize: 14.5),
                    ),
                  ),
                  Text(value, style: PinchPagesText.body),
                ],
              ),
            ),
        ],
      ),
    );
  }
}
