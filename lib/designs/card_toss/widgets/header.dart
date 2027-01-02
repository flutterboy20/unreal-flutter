import 'package:flutter/widgets.dart';

import '../../../core/motion/motion.dart';
import '../model/wallet.dart';
import '../theme.dart';
import 'balance_roll.dart';

/// The bank and the balance of the card in front.
class CardHeader extends StatelessWidget {
  const CardHeader(this.card, {super.key});

  final BankCard card;

  @override
  Widget build(BuildContext context) => Semantics(
    container: true,
    liveRegion: true,
    label: '${card.bank}, balance ${card.balance} dollars',
    child: ExcludeSemantics(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          AnimatedSwitcher(
            duration: Motion.slow,
            switchInCurve: Motion.decelerate,
            // The old name is gone before the new one settles.
            switchOutCurve: const Interval(0.65, 1),
            layoutBuilder: (now, before) => Stack(children: [...before, ?now]),
            transitionBuilder: (child, t) => FadeTransition(
              opacity: t,
              child: SlideTransition(
                position: Tween(
                  begin: Offset(0, child.key == ValueKey(card.bank) ? 0.9 : -0.6),
                  end: Offset.zero,
                ).animate(t),
                child: child,
              ),
            ),
            child: Text(
              card.bank,
              key: ValueKey(card.bank),
              style: CardTossText.name.copyWith(color: card.screenInk),
            ),
          ),
          BalanceRoll(amount: card.balance, color: card.screenInk),
        ],
      ),
    ),
  );
}
