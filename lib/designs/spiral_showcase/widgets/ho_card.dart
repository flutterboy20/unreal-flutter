import 'package:flutter/widgets.dart';

import '../theme.dart';

/// White poster card with a huge condensed red "HỌ!".
class HoCard extends StatelessWidget {
  const HoCard({super.key});

  @override
  Widget build(BuildContext context) {
    return ColoredBox(
      color: SpiralShowcaseColors.paper,
      child: Center(
        child: Transform.rotate(
          angle: -0.06,
          child: FittedBox(
            child: Padding(
              padding: const EdgeInsets.all(10),
              child: Text('HỌ!', style: SpiralShowcaseText.cardDisplay),
            ),
          ),
        ),
      ),
    );
  }
}
