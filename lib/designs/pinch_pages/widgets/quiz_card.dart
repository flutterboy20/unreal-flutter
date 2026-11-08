import 'package:flutter/widgets.dart';

import '../theme.dart';
import 'paper_card.dart';

/// A numbered question with its answer underneath, as on the quiz page.
class QuizCard extends StatelessWidget {
  const QuizCard({
    super.key,
    required this.number,
    required this.question,
    required this.answer,
  });

  final int number;
  final String question;
  final String answer;

  @override
  Widget build(BuildContext context) {
    return PaperCard(
      padding: const EdgeInsets.fromLTRB(18, 18, 18, 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              SizedBox(
                width: 22,
                child: Text('$number.', style: PinchPagesText.serif),
              ),
              Expanded(child: Text(question, style: PinchPagesText.serif)),
            ],
          ),
          const Spacer(),
          Container(height: 1, color: const Color(0x14000000)),
          const SizedBox(height: 10),
          Text(
            answer,
            style: PinchPagesText.serif.copyWith(
              color: PinchPagesColors.inkMuted,
              fontSize: 13.5,
            ),
          ),
        ],
      ),
    );
  }
}
