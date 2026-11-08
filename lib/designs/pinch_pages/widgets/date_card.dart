import 'package:flutter/widgets.dart';

import '../theme.dart';
import 'paper_card.dart';

/// "Friday / Oct 27" with a Daily Overview tag.
class DateCard extends StatelessWidget {
  const DateCard({super.key, required this.day, required this.date});

  final String day;
  final String date;

  @override
  Widget build(BuildContext context) {
    return PaperCard(
      padding: const EdgeInsets.fromLTRB(18, 20, 16, 14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(day, style: PinchPagesText.dateBold),
          Text(date, style: PinchPagesText.dateLight),
          const Spacer(),
          Text('Daily Overview', style: PinchPagesText.tag),
        ],
      ),
    );
  }
}
