import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/physics.dart';
import 'package:flutter/services.dart';

import 'motion.dart';
import 'theme.dart';
import 'widgets/printer_stage.dart';
import 'widgets/success_copy.dart';
import 'widgets/warm_backdrop.dart';

enum _Phase { idle, printing, printed, tearing }

class ReceiptPrinterScreen extends StatefulWidget {
  const ReceiptPrinterScreen({super.key});

  @override
  State<ReceiptPrinterScreen> createState() => _ReceiptPrinterScreenState();
}

class _ReceiptPrinterScreenState extends State<ReceiptPrinterScreen> with TickerProviderStateMixin {
  static const _paperH = ReceiptPrinterSpace.paperHeight;

  late final _feed = AnimationController(vsync: this, upperBound: _paperH);
  late final _copy = AnimationController(vsync: this);
  late final _swing = AnimationController.unbounded(vsync: this);
  late final _pull = AnimationController.unbounded(vsync: this);
  late final _tear = AnimationController(vsync: this, duration: ReceiptPrinterMotion.tearFall);
  late final _remnant = AnimationController.unbounded(vsync: this);
  late final _count = AnimationController(vsync: this, duration: ReceiptPrinterMotion.count);
  late final _stamp = AnimationController(vsync: this, duration: ReceiptPrinterMotion.stamp);
  late final _heat = AnimationController(vsync: this);
  late final _breath = AnimationController(vsync: this, duration: ReceiptPrinterMotion.glow);

  late final _amount = CurvedAnimation(parent: _count, curve: Curves.easeOutCubic);

  _Phase _phase = _Phase.idle;
  bool _counted = false;
  bool _torn = false;
  double _tearSpin = 0;
  double _rawPull = 0;
  final _timers = <Timer>[];

  @override
  void initState() {
    super.initState();
    _feed.addListener(_onFeed);
    // Warm-up: the stub feeds out and the copy rises in.
    _later(250, () => _feed.animateTo(ReceiptPrinterSpace.stubFed, duration: ReceiptPrinterMotion.stubFeed, curve: Curves.easeOut));
    _later(350, () => _copy.animateTo(1, duration: ReceiptPrinterMotion.copyIn, curve: ReceiptPrinterMotion.enter));
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (MediaQuery.disableAnimationsOf(context)) {
      _breath.stop();
    } else if (!_breath.isAnimating) {
      _breath.repeat();
    }
  }

  @override
  void dispose() {
    for (final t in _timers) {
      t.cancel();
    }
    _amount.dispose();
    for (final c in [_feed, _copy, _swing, _pull, _tear, _remnant, _count, _stamp, _heat, _breath]) {
      c.dispose();
    }
    super.dispose();
  }

  void _later(int ms, VoidCallback fn) {
    _timers.add(Timer(Duration(milliseconds: ms), () {
      if (mounted) fn();
    }));
  }

  // ---- Printing ----------------------------------------------------------

  Future<void> _print() async {
    if (_phase != _Phase.idle) return;
    setState(() => _phase = _Phase.printing);
    _counted = false;
    _copy.animateTo(0, duration: ReceiptPrinterMotion.copyOut, curve: ReceiptPrinterMotion.exit);
    _heat.animateTo(1, duration: const Duration(milliseconds: 700), curve: Curves.easeOut);

    await Future<void>.delayed(ReceiptPrinterMotion.retractDelay);
    if (!mounted) return;
    await _feed.animateTo(0, duration: ReceiptPrinterMotion.retract, curve: Curves.easeIn);
    await Future<void>.delayed(const Duration(milliseconds: 90));
    if (!mounted) return;
    HapticFeedback.lightImpact();
    await _feed.animateTo(_paperH, duration: ReceiptPrinterMotion.print, curve: ReceiptPrinterMotion.printCurve);
    if (!mounted) return;
    setState(() => _phase = _Phase.printed);
    _kick(0.11);
    _heat.animateTo(0, duration: const Duration(milliseconds: 1600), curve: Curves.easeInOut);
  }

  void _onFeed() {
    // The total counts up as soon as the header clears the slot.
    if (_phase == _Phase.printing && !_counted && _feed.value > _paperH - 58) {
      _counted = true;
      _count.forward(from: 0).then((_) {
        if (!mounted || _phase == _Phase.idle) return;
        _stamp.forward(from: 0);
        _later(160, () {
          HapticFeedback.mediumImpact();
          _kick(-0.05);
        });
      });
    }
  }

  /// Gives the hanging receipt a push; it swings and settles.
  void _kick(double velocity) {
    _swing.animateWith(SpringSimulation(ReceiptPrinterMotion.swing, _swing.value, 0, velocity));
  }

  // ---- Tear-off ----------------------------------------------------------

  void _pullStart() {
    if (_phase != _Phase.printed) return;
    _rawPull = _pull.value;
    _pull.stop();
  }

  void _pullBy(double dy) {
    if (_phase != _Phase.printed) return;
    _rawPull = math.max(-8, _rawPull + dy);
    // Rubber band: paper only gives a little before it tears.
    _pull.value = _rawPull <= 0 ? _rawPull * 0.3 : 42 * (1 - math.exp(-_rawPull / 90));
  }

  void _release(double velocity) {
    if (_phase != _Phase.printed) return;
    if (_rawPull > 70 || (velocity > 650 && _rawPull > 20)) {
      _tearOff();
    } else {
      _pull.animateWith(SpringSimulation(ReceiptPrinterMotion.pullBack, _pull.value, 0, 0));
    }
    _rawPull = 0;
  }

  void _tearOff() {
    HapticFeedback.heavyImpact();
    setState(() {
      _phase = _Phase.tearing;
      _torn = true;
      _tearSpin = (_swing.value >= 0 ? 1 : -1) * 0.32;
    });
    _remnant.value = _pull.value + 6;
    _remnant.animateTo(0, duration: const Duration(milliseconds: 320), curve: Curves.easeInCubic);
    _kick(-0.06);
    _tear.forward(from: 0).then((_) => _reset());
    _later(380, () => _copy.animateTo(1, duration: ReceiptPrinterMotion.copyIn, curve: ReceiptPrinterMotion.enter));
  }

  void _reset() {
    if (!mounted) return;
    _feed.value = 0;
    _pull.value = 0;
    _tear.value = 0;
    _swing
      ..stop()
      ..value = 0;
    _count.value = 0;
    _stamp.value = 0;
    setState(() {
      _torn = false;
      _phase = _Phase.idle;
    });
    _feed.animateTo(ReceiptPrinterSpace.stubFed, duration: ReceiptPrinterMotion.stubFeed, curve: Curves.easeOut);
  }

  // ---- Layout ------------------------------------------------------------

  @override
  Widget build(BuildContext context) {
    final size = MediaQuery.sizeOf(context);
    final pad = MediaQuery.paddingOf(context);
    const idleBlock = ReceiptPrinterSpace.mouthY + ReceiptPrinterSpace.stubFed + ReceiptPrinterSpace.copyGap + 150;
    final top = math.max(pad.top + 40, (size.height - idleBlock) / 2 - 30);
    final scale = math.min(1.0, (size.width - 32) / ReceiptPrinterSpace.printerWidth);
    final copyTop = top + (ReceiptPrinterSpace.mouthY + ReceiptPrinterSpace.stubFed + ReceiptPrinterSpace.copyGap) * scale;

    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle.dark,
      child: Scaffold(
        backgroundColor: ReceiptPrinterColors.bgMid,
        body: Stack(
          children: [
            Positioned.fill(
              child: WarmBackdrop(
                center: Offset(size.width / 2, top + 58 * scale),
                breath: _breath,
                heat: _heat,
              ),
            ),
            Positioned(
              left: 0,
              right: 0,
              top: copyTop,
              child: Center(child: SuccessCopy(visible: _copy, onPrint: _print)),
            ),
            Positioned(
              left: 0,
              right: 0,
              top: top,
              child: Center(
                child: Transform.scale(
                  scale: scale,
                  alignment: Alignment.topCenter,
                  child: PrinterStage(
                    feed: _feed,
                    feeding: () => _phase == _Phase.printing && _feed.isAnimating,
                    swing: _swing,
                    pull: _pull,
                    tear: _tear,
                    remnant: _remnant,
                    torn: _torn,
                    tearSpin: _tearSpin,
                    amount: _amount,
                    stamp: _stamp,
                    onPullStart: _pullStart,
                    onPull: _pullBy,
                    onRelease: _release,
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
