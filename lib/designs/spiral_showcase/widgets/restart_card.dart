import 'package:flutter/widgets.dart';

import '../theme.dart';

/// White type-specimen card with a paragraph set tight in the top corner.
class RestartCard extends StatelessWidget {
  const RestartCard({super.key});

  @override
  Widget build(BuildContext context) {
    return ColoredBox(
      color: SpiralShowcaseColors.paper,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(7, 9, 10, 0),
        child: Text(
          'Restart® is a versatile typeface family by Superior Type — No '
          'logical absurdity results from the hypothesis that the world '
          'consists of myself.',
          style: SpiralShowcaseText.cardCopy,
        ),
      ),
    );
  }
}
