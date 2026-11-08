import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';

import '../motion.dart';
import '../pages.dart';
import 'morph_card.dart';

/// A page in the stack. While [interactive] (the stack is settled), a press
/// sinks the card and fans its minis out; a tap opens the page.
class DeckCard extends StatefulWidget {
  const DeckCard({
    super.key,
    required this.spec,
    required this.t,
    required this.sx,
    required this.sy,
    required this.drift,
    required this.interactive,
    required this.onOpen,
    this.intro = 1,
  });

  final PageSpec spec;
  final double t;
  final double sx;
  final double sy;
  final Animation<double> drift;
  final bool interactive;
  final VoidCallback onOpen;
  final double intro;

  @override
  State<DeckCard> createState() => _DeckCardState();
}

class _DeckCardState extends State<DeckCard>
    with SingleTickerProviderStateMixin {
  late final AnimationController _fan = AnimationController(
    vsync: this,
    duration: PinchPagesMotion.fan,
    reverseDuration: PinchPagesMotion.fan * 1.6,
  );
  late final Animation<double> _fanCurve = CurvedAnimation(
    parent: _fan,
    curve: Curves.easeOutBack,
    reverseCurve: Curves.easeOutCubic,
  );

  @override
  void didUpdateWidget(DeckCard old) {
    super.didUpdateWidget(old);
    if (!widget.interactive && _fan.value > 0) _fan.reverse();
  }

  @override
  void dispose() {
    _fan.dispose();
    super.dispose();
  }

  void _press(bool down) {
    if (!mounted || (!widget.interactive && down)) return;
    down ? _fan.forward() : _fan.reverse();
  }

  @override
  Widget build(BuildContext context) {
    return Listener(
      onPointerDown: (_) => _press(true),
      onPointerUp: (_) => _press(false),
      onPointerCancel: (_) => _press(false),
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: widget.interactive
            ? () {
                HapticFeedback.lightImpact();
                widget.onOpen();
              }
            : null,
        child: AnimatedBuilder(
          animation: _fanCurve,
          builder: (context, _) {
            final fan = _fanCurve.value;
            return Transform.scale(
              scale: 1 - 0.03 * fan,
              child: MorphCard(
                spec: widget.spec,
                t: widget.t,
                sx: widget.sx,
                sy: widget.sy,
                drift: widget.drift,
                intro: widget.intro,
                fan: fan,
              ),
            );
          },
        ),
      ),
    );
  }
}
