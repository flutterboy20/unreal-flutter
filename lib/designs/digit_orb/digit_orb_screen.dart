import 'package:flutter/material.dart';
import 'package:flutter/scheduler.dart';
import 'package:flutter/services.dart';
import 'package:flutter_animate/flutter_animate.dart';

import 'motion.dart';
import 'orb_engine.dart';
import 'showcase.dart';
import 'theme.dart';
import 'widgets/code_box.dart';
import 'widgets/contact_link.dart';
import 'widgets/digit_atlas.dart';
import 'widgets/floating_digits.dart';
import 'widgets/keypad.dart';
import 'widgets/orb_stage.dart';
import 'widgets/spark_field.dart';

class DigitOrbScreen extends StatefulWidget {
  const DigitOrbScreen({super.key});

  @override
  State<DigitOrbScreen> createState() => _DigitOrbScreenState();
}

class _DigitOrbScreenState extends State<DigitOrbScreen> with SingleTickerProviderStateMixin {
  static const _start = ['1', '4', '4', '6', ''];

  final _engine = OrbEngine();
  final _atlas = DigitAtlas();
  late final Ticker _ticker;
  List<String> _code = List.of(_start);
  bool _keypad = false;
  bool _verified = false;

  @override
  void initState() {
    super.initState();
    _ticker = createTicker(_engine.tick)..start();
  }

  @override
  void dispose() {
    _ticker.dispose();
    _engine.dispose();
    _atlas.dispose();
    super.dispose();
  }

  int get _activeIndex => _code.indexOf('');

  void _openKeypad() {
    if (_verified) {
      _engine.reset();
      setState(() {
        _verified = false;
        _code = List.of(_start);
      });
    }
    _engine.kick(1.6);
    if (_keypad) return;
    _engine.pauseCycle();
    setState(() => _keypad = true);
  }

  void _closeKeypad() {
    if (!_keypad) return;
    if (!_verified) _engine.resumeCycle();
    setState(() => _keypad = false);
  }

  void _type(String d) {
    final i = _activeIndex;
    if (_verified || i < 0) return;
    _engine.kick();
    setState(() => _code[i] = d);
    if (_activeIndex < 0) {
      Future.delayed(const Duration(milliseconds: 280), () {
        if (!mounted || _activeIndex >= 0) return;
        HapticFeedback.heavyImpact();
        _engine.success();
        setState(() => _verified = true);
        Future.delayed(const Duration(milliseconds: 650), () {
          if (mounted && _verified) setState(() => _keypad = false);
        });
      });
    }
  }

  void _backspace() {
    if (_verified) return;
    final last = _code.lastIndexWhere((c) => c.isNotEmpty);
    if (last >= 0) {
      _engine.kick(-2.6);
      setState(() => _code[last] = '');
    }
  }

  @override
  Widget build(BuildContext context) {
    final pad = MediaQuery.paddingOf(context);
    final width = MediaQuery.sizeOf(context).width;
    final rowW = DigitOrbSpace.boxW * 5 + DigitOrbSpace.boxGap * 4;
    final active = _activeIndex;
    final orbCenter = Offset(width / 2, pad.top + DigitOrbSpace.top + DigitOrbSpace.orb / 2);

    Widget enter(Widget child, int i) => child
        .animate(delay: DigitOrbMotion.textDelay + DigitOrbMotion.stagger * (i * 1.6))
        .fadeIn(duration: DigitOrbMotion.enter, curve: DigitOrbMotion.enterCurve)
        .slideY(begin: 0.35, duration: DigitOrbMotion.enter, curve: DigitOrbMotion.enterCurve)
        .blurXY(begin: 6, end: 0, duration: DigitOrbMotion.enter);

    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle.light,
      child: Scaffold(
        backgroundColor: DigitOrbColors.background,
        body: Stack(
          children: [
            Positioned.fill(
              child: GestureDetector(behavior: HitTestBehavior.opaque, onTap: _closeKeypad),
            ),
            Positioned.fill(
              child: FloatingDigits(
                engine: _engine,
                atlas: _atlas,
                center: orbCenter,
                ringRadius: DigitOrbSpace.orb / 2,
              ),
            ),
            Positioned.fill(child: SparkField(engine: _engine, center: orbCenter)),
            Positioned(
              top: pad.top,
              left: 0,
              right: 0,
              child: Column(
                children: [
                  const SizedBox(height: DigitOrbSpace.top),
                  OrbStage(key: DigitOrbKeys.stage, engine: _engine, atlas: _atlas),
                  const SizedBox(height: DigitOrbSpace.orbToTitle),
                  enter(
                    AnimatedSwitcher(
                      duration: const Duration(milliseconds: 420),
                      transitionBuilder: _swap,
                      child: Text(
                        _verified ? 'Code verified' : 'Enter the code',
                        key: ValueKey(_verified),
                        style: DigitOrbText.title,
                      ),
                    ),
                    0,
                  ),
                  const SizedBox(height: DigitOrbSpace.titleToBody),
                  enter(
                    AnimatedSwitcher(
                      duration: const Duration(milliseconds: 420),
                      transitionBuilder: _swap,
                      child: Text(
                        _verified
                            ? 'Your address is confirmed.\nWelcome aboard.'
                            : 'We sent you a code to your email, please\nenter to verify your address.',
                        key: ValueKey(_verified),
                        textAlign: TextAlign.center,
                        style: DigitOrbText.body,
                      ),
                    ),
                    1,
                  ),
                  const SizedBox(height: DigitOrbSpace.bodyToBoxes),
                  SizedBox(
                    width: rowW,
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        for (var i = 0; i < 5; i++)
                          enter(
                            GestureDetector(
                              key: DigitOrbKeys.box(i),
                              behavior: HitTestBehavior.opaque,
                              onTap: _openKeypad,
                              child: CodeBox(
                                digit: _code[i],
                                index: i,
                                active: i == active,
                                focused: _keypad,
                                lit: _verified,
                                engine: _engine,
                              ),
                            ),
                            2 + i,
                          ),
                      ],
                    ),
                  ),
                  const SizedBox(height: DigitOrbSpace.boxesToFooter),
                  enter(const ContactLink(), 8),
                ],
              ),
            ),
            Positioned(
              left: (width - rowW) / 2,
              right: (width - rowW) / 2,
              bottom: pad.bottom + 20,
              child: IgnorePointer(
                ignoring: !_keypad,
                child: AnimatedSlide(
                  offset: _keypad ? Offset.zero : const Offset(0, 0.35),
                  duration: DigitOrbMotion.keypad,
                  curve: DigitOrbMotion.keypadCurve,
                  child: AnimatedOpacity(
                    opacity: _keypad ? 1 : 0,
                    duration: DigitOrbMotion.keypad * 0.6,
                    child: Keypad(onDigit: _type, onBackspace: _backspace),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  static Widget _swap(Widget child, Animation<double> a) => FadeTransition(
        opacity: a,
        child: SlideTransition(
          position: Tween(begin: const Offset(0, 0.25), end: Offset.zero).animate(a),
          child: child,
        ),
      );
}
