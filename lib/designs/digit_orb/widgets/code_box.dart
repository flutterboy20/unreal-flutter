import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';

import '../motion.dart';
import '../orb_engine.dart';
import '../theme.dart';

/// One OTP cell. The next empty cell is "active": at rest it brightens with
/// the orb's burst; with the keypad open it shows a glowing blinking caret.
/// On success the cells light up white one after another.
class CodeBox extends StatefulWidget {
  const CodeBox({
    super.key,
    required this.digit,
    required this.index,
    required this.active,
    required this.focused,
    required this.lit,
    required this.engine,
  });

  final String digit;
  final int index;
  final bool active;
  final bool focused;
  final bool lit;
  final OrbEngine engine;

  @override
  State<CodeBox> createState() => _CodeBoxState();
}

class _CodeBoxState extends State<CodeBox> with SingleTickerProviderStateMixin {
  late final _light = AnimationController(vsync: this, duration: DigitOrbMotion.boxLight);

  @override
  void didUpdateWidget(CodeBox old) {
    super.didUpdateWidget(old);
    if (widget.lit != old.lit) {
      if (widget.lit) {
        Future.delayed(DigitOrbMotion.boxLightStagger * widget.index, () {
          if (mounted && widget.lit) _light.forward();
        });
      } else {
        _light.reverse();
      }
    }
  }

  @override
  void dispose() {
    _light.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final w = widget;
    final listen = w.active && !w.focused ? Listenable.merge([_light, w.engine]) : _light;
    return AnimatedBuilder(
      animation: listen,
      builder: (context, child) {
        final lit = Curves.easeOut.transform(_light.value);
        Color border;
        if (w.active && w.focused) {
          border = DigitOrbColors.boxBorderActive;
        } else if (w.active) {
          border = Color.lerp(const Color(0xFF333333), DigitOrbColors.boxBorderActive, w.engine.energy)!;
        } else {
          border = DigitOrbColors.boxBorder;
        }
        border = Color.lerp(border, DigitOrbColors.ink, lit)!;
        final glow = (w.active && w.focused ? 0.1 : 0.0) + lit * 0.16;
        return Container(
          width: DigitOrbSpace.boxW,
          height: DigitOrbSpace.boxH,
          alignment: Alignment.center,
          decoration: BoxDecoration(
            color: Color.fromRGBO(255, 255, 255, lit * 0.06),
            borderRadius: BorderRadius.circular(DigitOrbSpace.boxRadius),
            border: Border.all(color: border, width: 1.2),
            boxShadow: glow > 0
                ? [BoxShadow(color: Color.fromRGBO(255, 255, 255, glow), blurRadius: 14)]
                : null,
          ),
          child: DefaultTextStyle.merge(
            style: TextStyle(color: Color.lerp(DigitOrbColors.boxDigit, DigitOrbColors.ink, lit)),
            child: child!,
          ),
        );
      },
      child: AnimatedSwitcher(
        duration: DigitOrbMotion.digitPop,
        switchInCurve: Curves.easeOutBack,
        switchOutCurve: Curves.easeIn,
        transitionBuilder: (child, a) => _Pop(animation: a, child: child),
        child: w.digit.isNotEmpty
            ? Text(w.digit, key: ValueKey('d${w.digit}'), style: DigitOrbText.boxDigit)
            : (w.active && w.focused ? const _Caret(key: ValueKey('caret')) : const SizedBox(key: ValueKey('empty'))),
      ),
    );
  }
}

/// Scale + blur-to-sharp pop for a digit landing in a box.
class _Pop extends AnimatedWidget {
  const _Pop({required Animation<double> animation, required this.child}) : super(listenable: animation);

  final Widget child;

  @override
  Widget build(BuildContext context) {
    final v = (listenable as Animation<double>).value;
    final blur = (1 - v.clamp(0.0, 1.0)) * 6;
    return Opacity(
      opacity: v.clamp(0.0, 1.0),
      child: Transform.scale(
        scale: 0.6 + 0.4 * v,
        child: blur > 0.05
            ? ImageFiltered(imageFilter: ui.ImageFilter.blur(sigmaX: blur, sigmaY: blur), child: child)
            : child,
      ),
    );
  }
}

class _Caret extends StatelessWidget {
  const _Caret({super.key});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 1.6,
      height: 26,
      decoration: BoxDecoration(
        color: DigitOrbColors.ink,
        borderRadius: BorderRadius.circular(1),
        boxShadow: const [BoxShadow(color: Color(0x88FFFFFF), blurRadius: 6)],
      ),
    )
        .animate(onPlay: (c) => c.repeat())
        .fadeOut(delay: DigitOrbMotion.caretBlink * 0.5, duration: 120.ms)
        .then(delay: DigitOrbMotion.caretBlink * 0.4)
        .fadeIn(duration: 120.ms);
  }
}
