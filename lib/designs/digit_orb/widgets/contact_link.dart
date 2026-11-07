import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../showcase.dart';
import '../theme.dart';

/// "Need Help? Contact us". On press the underline retracts and redraws.
class ContactLink extends StatefulWidget {
  const ContactLink({super.key});

  @override
  State<ContactLink> createState() => _ContactLinkState();
}

class _ContactLinkState extends State<ContactLink> with SingleTickerProviderStateMixin {
  late final _c = AnimationController(vsync: this, duration: const Duration(milliseconds: 620));

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Text('Need Help? ', style: DigitOrbText.footer),
        GestureDetector(
          key: DigitOrbKeys.contact,
          behavior: HitTestBehavior.opaque,
          onTap: () {
            HapticFeedback.selectionClick();
            _c.forward(from: 0);
          },
          child: Stack(
            clipBehavior: Clip.none,
            children: [
              Text('Contact us', style: DigitOrbText.footer.copyWith(color: DigitOrbColors.ink)),
              Positioned(
                left: 0,
                right: 0,
                bottom: 0.5,
                child: AnimatedBuilder(
                  animation: _c,
                  builder: (context, _) {
                    final v = _c.value;
                    // Retract to the right, then redraw from the left.
                    final out = Curves.easeIn.transform((v / 0.45).clamp(0.0, 1.0));
                    final back = Curves.easeOutCubic.transform(((v - 0.45) / 0.55).clamp(0.0, 1.0));
                    final fromLeft = v < 0.45;
                    return Align(
                      alignment: fromLeft ? Alignment.centerRight : Alignment.centerLeft,
                      child: FractionallySizedBox(
                        widthFactor: fromLeft ? 1 - out : back,
                        child: Container(height: 1, color: DigitOrbColors.ink),
                      ),
                    );
                  },
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}
