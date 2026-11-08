import 'dart:math' as math;

import 'package:flutter/widgets.dart';

import '../theme.dart';

/// Full-screen sky that follows the dial's time, with twinkling stars at night.
class SkyBackground extends StatelessWidget {
  const SkyBackground({super.key, required this.sky, required this.nightness});

  final Sky sky;
  final double nightness;

  @override
  Widget build(BuildContext context) {
    return Stack(
      fit: StackFit.expand,
      children: [
        DecoratedBox(
          decoration: BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              colors: [sky.top, sky.mid, sky.bottom],
              stops: const [0, 0.55, 1],
            ),
          ),
        ),
        if (nightness > 0.01)
          RepaintBoundary(child: _Stars(nightness: nightness)),
      ],
    );
  }
}

class _Stars extends StatefulWidget {
  const _Stars({required this.nightness});
  final double nightness;

  @override
  State<_Stars> createState() => _StarsState();
}

class _StarsState extends State<_Stars> with SingleTickerProviderStateMixin {
  late final AnimationController _twinkle = AnimationController(
    vsync: this,
    duration: const Duration(seconds: 6),
  )..repeat();

  @override
  void dispose() {
    _twinkle.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return CustomPaint(
      painter: _StarPainter(_twinkle, widget.nightness),
      size: Size.infinite,
    );
  }
}

class _Star {
  const _Star(this.x, this.y, this.r, this.phase, this.speed);
  final double x, y, r, phase, speed;
}

class _StarPainter extends CustomPainter {
  _StarPainter(this.t, this.nightness) : super(repaint: t);

  final Animation<double> t;
  final double nightness;

  static final List<_Star> _stars = () {
    final rnd = math.Random(7);
    return List.generate(
      90,
      (_) => _Star(
        rnd.nextDouble(),
        rnd.nextDouble() * 0.82,
        0.4 + rnd.nextDouble() * rnd.nextDouble() * 1.1,
        rnd.nextDouble() * math.pi * 2,
        1 + rnd.nextInt(3).toDouble(),
      ),
    );
  }();

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint();
    final phase = t.value * math.pi * 2;
    for (final s in _stars) {
      final tw = 0.55 + 0.45 * math.sin(phase * s.speed + s.phase);
      // Stars fade toward the bottom of the screen, where the horizon glows.
      final fall = 1 - s.y * 0.7;
      paint.color = WorldDialColors.star.withValues(
        alpha: (nightness * tw * fall * 0.8).clamp(0, 1),
      );
      canvas.drawCircle(
        Offset(s.x * size.width, s.y * size.height),
        s.r,
        paint,
      );
    }
  }

  @override
  bool shouldRepaint(_StarPainter old) => old.nightness != nightness;
}
