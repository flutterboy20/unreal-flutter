import 'package:flutter/widgets.dart';

import '../theme.dart';
import 'paper_card.dart';

/// Orange recipe card: name, time and serving count.
class RecipeCard extends StatelessWidget {
  const RecipeCard({super.key, required this.name, required this.meta});

  final String name;
  final String meta;

  @override
  Widget build(BuildContext context) {
    return PaperCard(
      color: const Color(0xFFE9782F),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            name,
            style: PinchPagesText.dateBold.copyWith(
              color: const Color(0xFFFFF4EA),
              fontSize: 26,
            ),
          ),
          const Spacer(),
          Text(
            meta,
            style: PinchPagesText.tag.copyWith(color: const Color(0xD9FFF4EA)),
          ),
        ],
      ),
    );
  }
}
