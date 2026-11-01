import 'dart:math' as math;

import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';

import '../motion.dart';
import '../showcase.dart';
import '../theme.dart';
import 'fabric.dart';

/// Fan of fabric swatches peeking up from the bottom edge. Tapping one
/// zips that fabric back over the screen.
class SwatchFan extends StatefulWidget {
  const SwatchFan({super.key, required this.animation, required this.picked, required this.onPick});

  /// 0 hidden below the edge, 1 fanned out.
  final Animation<double> animation;
  final Fabric? picked;
  final ValueChanged<Fabric> onPick;

  @override
  State<SwatchFan> createState() => _SwatchFanState();
}

/// Horizontal offset and fan angle (degrees) per fabric, front card first.
const _layout = {
  Fabric.denim: (-18.0, -20.0),
  Fabric.leather: (0.0, -6.0),
  Fabric.velvet: (20.0, 4.0),
  Fabric.suede: (40.0, 13.0),
};

class _SwatchFanState extends State<SwatchFan> {
  bool _pressed = false;

  void _press(bool down) {
    if (_pressed != down) setState(() => _pressed = down);
  }

  @override
  Widget build(BuildContext context) {
    return TweenAnimationBuilder<double>(
      tween: Tween(end: _pressed ? 1 : 0),
      duration: ZipperUnlockMotion.spread,
      curve: Curves.easeOutCubic,
      builder: (context, spread, _) => AnimatedBuilder(
        animation: widget.animation,
        builder: (context, _) => Stack(
          clipBehavior: Clip.none,
          alignment: Alignment.bottomCenter,
          children: [
            for (final fabric in Fabric.values.reversed) _card(fabric, spread),
          ],
        ),
      ),
    );
  }

  Widget _card(Fabric fabric, double spread) {
    final (dx, deg) = _layout[fabric]!;
    final order = Fabric.values.length - 1 - fabric.index; // back cards rise first
    final start = order * ZipperUnlockMotion.cardStagger;
    final raw = ((widget.animation.value - start) / ZipperUnlockMotion.cardSpan).clamp(0.0, 1.0);
    final rise = Curves.easeOutBack.transform(raw);
    final fan = Curves.easeOutCubic.transform(((raw - 0.15) / 0.85).clamp(0.0, 1.0));
    final picked = widget.picked == fabric;

    return Positioned(
      bottom: 0,
      child: TweenAnimationBuilder<double>(
        tween: Tween(end: picked ? 1 : 0),
        duration: ZipperUnlockMotion.spread,
        curve: Curves.easeOutBack,
        builder: (context, lift, child) => Transform.translate(
          offset: Offset(dx * (1 + 0.3 * spread), (1 - rise) * 260 - 10 * spread - 36 * lift),
          child: Transform.rotate(
            angle: deg * math.pi / 180 * fan * (1 + 0.35 * spread),
            alignment: const Alignment(0, 1.7),
            child: Opacity(opacity: raw < 0.02 ? 0 : 1, child: child),
          ),
        ),
        child: GestureDetector(
          key: ZipperUnlockKeys.card(fabric),
          behavior: HitTestBehavior.opaque,
          onTapDown: (_) => _press(true),
          onTapCancel: () => _press(false),
          onTap: () {
            _press(false);
            HapticFeedback.selectionClick();
            widget.onPick(fabric);
          },
          child: _Swatch(fabric: fabric),
        ),
      ),
    );
  }
}

class _Swatch extends StatelessWidget {
  const _Swatch({required this.fabric});

  final Fabric fabric;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: ZipperUnlockSpace.cardWidth,
      height: ZipperUnlockSpace.cardHeight,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(ZipperUnlockSpace.cardRadius),
        boxShadow: const [BoxShadow(color: ZipperUnlockColors.cardShadow, blurRadius: 16, offset: Offset(0, 6))],
        image: DecorationImage(
          image: ResizeImage(AssetImage(fabric.asset), width: 360),
          fit: BoxFit.cover,
        ),
      ),
      foregroundDecoration: BoxDecoration(
        borderRadius: BorderRadius.circular(ZipperUnlockSpace.cardRadius),
        border: Border.all(color: const Color(0x1FFFFFFF)),
        gradient: const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [Color(0x26FFFFFF), Color(0x00FFFFFF), Color(0x14000000)],
          stops: [0, 0.45, 1],
        ),
      ),
    );
  }
}
