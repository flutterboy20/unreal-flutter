import 'dart:math' as math;

import 'package:flutter/widgets.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../../core/widgets/pressable.dart';
import '../motion.dart';
import '../planets.dart';
import '../showcase.dart';
import '../theme.dart';

/// Bottom picker: thin orbit arc with the planets riding on it, the current
/// one on top with two moons, ‹ › arrows and the spaced planet label.
class OrbitPicker extends StatelessWidget {
  const OrbitPicker({
    super.key,
    required this.orbit,
    required this.arcIn,
    required this.dotsIn,
    required this.labelIn,
    required this.moons,
    required this.name,
    required this.onPrev,
    required this.onNext,
    required this.onOpen,
  });

  static const height = 230.0;

  final Animation<double> orbit;
  final Animation<double> arcIn;
  final Animation<double> dotsIn;
  final Animation<double> labelIn;
  final Animation<double> moons;
  final String name;
  final VoidCallback onPrev;
  final VoidCallback onNext;

  /// Tapping the label flies into the planet.
  final VoidCallback onOpen;

  @override
  Widget build(BuildContext context) {
    const arcTop = height - AstroPlanetsSpace.arcCenterFromBottom - AstroPlanetsSpace.arcRadius;
    return SizedBox(
      height: height,
      child: Stack(
        children: [
          Positioned.fill(
            child: RepaintBoundary(child: CustomPaint(painter: _OrbitPainter(orbit, arcIn, dotsIn, moons))),
          ),
          Positioned(
            left: AstroPlanetsSpace.arrowInset - 22,
            top: arcTop - 22,
            child: FadeTransition(
              opacity: dotsIn,
              child: _Arrow(key: AstroPlanetsKeys.prev, direction: -1, onTap: onPrev),
            ),
          ),
          Positioned(
            right: AstroPlanetsSpace.arrowInset - 22,
            top: arcTop - 22,
            child: FadeTransition(
              opacity: dotsIn,
              child: _Arrow(key: AstroPlanetsKeys.next, direction: 1, onTap: onNext),
            ),
          ),
          Positioned(
            left: 0,
            right: 0,
            top: arcTop + AstroPlanetsSpace.labelBelowTop - 16,
            child: FadeTransition(
              opacity: labelIn,
              child: Center(
                child: Pressable(
                  key: AstroPlanetsKeys.label,
                  scale: 0.92,
                  onTap: onOpen,
                  child: Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
                    child: _PlanetLabel(name: name),
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _OrbitPainter extends CustomPainter {
  _OrbitPainter(this.orbit, this.arcIn, this.dotsIn, this.moons)
    : super(repaint: Listenable.merge([orbit, arcIn, dotsIn, moons]));

  final Animation<double> orbit;
  final Animation<double> arcIn;
  final Animation<double> dotsIn;
  final Animation<double> moons;

  static const _r = AstroPlanetsSpace.arcRadius;

  @override
  void paint(Canvas canvas, Size size) {
    final c = Offset(size.width / 2, size.height - AstroPlanetsSpace.arcCenterFromBottom);

    // Arc draws outward from the top in both directions.
    final sweep = math.pi * arcIn.value;
    if (sweep > 0) {
      canvas.drawArc(
        Rect.fromCircle(center: c, radius: _r),
        -math.pi / 2 - sweep,
        sweep * 2,
        false,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1
          ..color = AstroPlanetsColors.arc,
      );
    }

    final v = orbit.value;
    final pop = dotsIn.value;
    if (pop <= 0) return;
    Offset? current;
    var currentWeight = 0.0;
    for (var i = 0; i < planets.length; i++) {
      final d = i - v;
      final a = d.abs();
      if (a > 2.2) continue;
      final theta = -math.pi / 2 + d * AstroPlanetsSpace.slotAngle;
      final pos = c + Offset(math.cos(theta), math.sin(theta)) * _r;
      final dia = a <= 1
          ? _lerp(AstroPlanetsSpace.currentDot, AstroPlanetsSpace.sideDot, a)
          : _lerp(AstroPlanetsSpace.sideDot, 9, a - 1);
      final fade = a < 1.6 ? 1.0 : (1 - (a - 1.6) / 0.6).clamp(0.0, 1.0);
      // Pop in from the current planet outward.
      final k = ((pop * 1.3 - a * 0.15)).clamp(0.0, 1.0);
      final radius = dia / 2 * Curves.easeOutBack.transform(k);
      if (radius <= 0) continue;
      _sphere(canvas, pos, radius, planets[i].color, fade);
      if (1 - a > currentWeight) {
        currentWeight = 1 - a;
        current = pos;
      }
    }

    // Two moons circling whichever planet is closest to the top.
    if (current != null && currentWeight > 0.5) {
      final alpha = ((currentWeight - 0.5) * 2 * pop).clamp(0.0, 1.0);
      final t = moons.value * 2 * math.pi;
      final paint = Paint()..color = AstroPlanetsColors.moon.withValues(alpha: alpha);
      final m1 = -0.98 + t;
      final m2 = 2.39 - t * 1.6;
      canvas.drawCircle(current + Offset(math.cos(m1) * 29, math.sin(m1) * 25), 2.4, paint);
      canvas.drawCircle(current + Offset(math.cos(m2) * 23, math.sin(m2) * 21), 2.1, paint);
    }
  }

  void _sphere(Canvas canvas, Offset pos, double radius, Color color, double alpha) {
    final hsl = HSLColor.fromColor(color);
    final light = hsl.withLightness((hsl.lightness + 0.12).clamp(0, 1)).toColor();
    final dark = hsl.withLightness((hsl.lightness - 0.08).clamp(0, 1)).toColor();
    canvas.drawCircle(
      pos,
      radius,
      Paint()
        ..shader = RadialGradient(
          center: const Alignment(-0.35, -0.4),
          radius: 1.1,
          colors: [light, color, dark].map((c) => c.withValues(alpha: alpha)).toList(),
          stops: const [0, 0.55, 1],
        ).createShader(Rect.fromCircle(center: pos, radius: radius)),
    );
  }

  static double _lerp(double a, double b, double t) => a + (b - a) * t;

  @override
  bool shouldRepaint(_OrbitPainter old) =>
      old.orbit != orbit || old.arcIn != arcIn || old.dotsIn != dotsIn || old.moons != moons;
}

/// Thin chevron that nudges toward where it points on every tap.
class _Arrow extends StatefulWidget {
  const _Arrow({super.key, required this.direction, required this.onTap});

  final int direction;
  final VoidCallback onTap;

  @override
  State<_Arrow> createState() => _ArrowState();
}

class _ArrowState extends State<_Arrow> with SingleTickerProviderStateMixin {
  late final _nudge = AnimationController(vsync: this, duration: const Duration(milliseconds: 320));

  @override
  void dispose() {
    _nudge.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Pressable(
      scale: 0.82,
      onTap: () {
        _nudge.forward(from: 0);
        widget.onTap();
      },
      child: SizedBox.square(
        dimension: 44,
        child: AnimatedBuilder(
          animation: _nudge,
          builder: (context, child) => Transform.translate(
            offset: Offset(math.sin(math.pi * _nudge.value) * 6 * widget.direction, 0),
            child: child,
          ),
          child: Icon(
            widget.direction < 0 ? LucideIcons.chevronLeft : LucideIcons.chevronRight,
            size: 20,
            color: AstroPlanetsColors.icon,
          ),
        ),
      ),
    );
  }
}

/// "M A R S" with an underline that resizes to the new name.
class _PlanetLabel extends StatelessWidget {
  const _PlanetLabel({required this.name});

  final String name;

  @override
  Widget build(BuildContext context) {
    final style = AstroPlanetsText.label;
    final text = name.toUpperCase();
    final width = (TextPainter(
      text: TextSpan(text: text, style: style),
      textDirection: TextDirection.ltr,
    )..layout()).width;
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        SizedBox(
          height: 16,
          child: AnimatedSwitcher(
            duration: AstroPlanetsMotion.labelSwap,
            switchInCurve: Curves.easeOutCubic,
            switchOutCurve: Curves.easeInCubic,
            transitionBuilder: (child, animation) => FadeTransition(
              opacity: animation,
              child: SlideTransition(
                position: Tween(begin: const Offset(0, 0.6), end: Offset.zero).animate(animation),
                child: child,
              ),
            ),
            // Trailing letter spacing pushes the word left; pad it back.
            child: Padding(
              key: ValueKey(text),
              padding: EdgeInsets.only(left: style.letterSpacing ?? 0),
              child: Text(text, style: style),
            ),
          ),
        ),
        const SizedBox(height: 7),
        AnimatedContainer(
          duration: AstroPlanetsMotion.labelSwap,
          curve: Curves.easeOutCubic,
          width: width - (style.letterSpacing ?? 0) + 6,
          height: 2,
          color: AstroPlanetsColors.underline,
        ),
      ],
    );
  }
}
