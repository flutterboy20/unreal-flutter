import 'package:flutter/widgets.dart';

import '../../../core/widgets/pressable.dart';
import '../showcase.dart';
import '../theme.dart';

/// White pill that appears once the record is playing.
class ContinueButton extends StatelessWidget {
  const ContinueButton({super.key, required this.onTap});

  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Pressable(
      key: NeedleDropKeys.continueButton,
      onTap: onTap,
      child: Container(
        height: NeedleDropSpace.buttonHeight,
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color: NeedleDropColors.button,
          borderRadius: BorderRadius.circular(NeedleDropSpace.buttonHeight / 2),
        ),
        child: Text('Continue', style: NeedleDropText.button),
      ),
    );
  }
}
