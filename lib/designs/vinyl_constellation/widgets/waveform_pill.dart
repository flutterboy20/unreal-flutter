import 'dart:math' as math;
import 'dart:ui' show ImageFilter, lerpDouble;

import 'package:flutter/material.dart';

import '../../../core/widgets/pressable.dart';
import '../motion.dart';
import '../showcase.dart';
import '../theme.dart';

/// Frosted scrubber: played region, waveform bars that breathe to a fake
/// beat and morph into the next track's shape, heart and skip buttons.
class WaveformPill extends StatefulWidget {
  const WaveformPill({
    super.key,
    required this.track,
    required this.showHeart,
    required this.onSkip,
  });

  final int track;
  final bool showHeart;
  final VoidCallback onSkip;

  @override
  State<WaveformPill> createState() => _WaveformPillState();
}

class _WaveformPillState extends State<WaveformPill> with TickerProviderStateMixin {
  late final _beat = AnimationController(vsync: this, duration: VinylConstellationMotion.beat)..repeat();
  late final _progress = AnimationController(vsync: this, duration: const Duration(seconds: 48))
    ..value = 0.12
    ..forward();
  late final _morph = AnimationController(vsync: this, duration: const Duration(milliseconds: 520))
    ..value = 1;
  late int _from = widget.track;
  final _liked = <int>{};

  @override
  void didUpdateWidget(WaveformPill old) {
    super.didUpdateWidget(old);
    if (old.track != widget.track) {
      _from = old.track;
      _morph.forward(from: 0);
      _progress
        ..value = 0
        ..forward();
    }
  }

  @override
  void dispose() {
    _beat.dispose();
    _progress.dispose();
    _morph.dispose();
    super.dispose();
  }

  void _seek(Offset local, double width) {
    _progress
      ..value = (local.dx / width).clamp(0.0, 1.0)
      ..forward();
  }

  @override
  Widget build(BuildContext context) {
    final liked = _liked.contains(widget.track);
    return ClipRRect(
      borderRadius: BorderRadius.circular(VinylConstellationSpace.pillRadius),
      child: BackdropFilter(
        filter: ImageFilter.blur(sigmaX: 16, sigmaY: 16),
        child: Container(
          height: VinylConstellationSpace.pillHeight,
          color: VinylConstellationColors.pill,
          padding: const EdgeInsets.symmetric(horizontal: 6),
          child: Row(
            children: [
              AnimatedSize(
                duration: VinylConstellationMotion.label,
                curve: Curves.easeOutCubic,
                child: widget.showHeart
                    ? Pressable(
                        key: VinylConstellationKeys.heart,
                        scale: 0.8,
                        onTap: () => setState(() {
                          liked ? _liked.remove(widget.track) : _liked.add(widget.track);
                        }),
                        child: SizedBox(
                          width: 36,
                          height: 44,
                          child: Center(
                            child: AnimatedSwitcher(
                              duration: const Duration(milliseconds: 280),
                              switchInCurve: Curves.easeOutBack,
                              transitionBuilder: (child, a) => ScaleTransition(scale: a, child: child),
                              child: Icon(
                                liked ? Icons.favorite_rounded : Icons.favorite_border_rounded,
                                key: ValueKey(liked),
                                size: 18,
                                color: liked ? VinylConstellationColors.heart : VinylConstellationColors.icon,
                              ),
                            ),
                          ),
                        ),
                      )
                    : const SizedBox(width: 6, height: 44),
              ),
              Expanded(
                child: LayoutBuilder(
                  builder: (context, box) => GestureDetector(
                    behavior: HitTestBehavior.opaque,
                    onTapDown: (d) => _seek(d.localPosition, box.maxWidth),
                    onHorizontalDragUpdate: (d) => _seek(d.localPosition, box.maxWidth),
                    child: RepaintBoundary(
                      child: CustomPaint(
                        size: Size(box.maxWidth, 40),
                        painter: _WavePainter(
                          from: _from,
                          to: widget.track,
                          morph: _morph,
                          beat: _beat,
                          progress: _progress,
                        ),
                      ),
                    ),
                  ),
                ),
              ),
              Pressable(
                key: VinylConstellationKeys.skip,
                scale: 0.82,
                onTap: widget.onSkip,
                child: const SizedBox(
                  width: 40,
                  height: 44,
                  child: Icon(Icons.skip_next_rounded, size: 17, color: VinylConstellationColors.icon),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _WavePainter extends CustomPainter {
  _WavePainter({
    required this.from,
    required this.to,
    required this.morph,
    required this.beat,
    required this.progress,
  }) : super(repaint: Listenable.merge([morph, beat, progress]));

  final int from;
  final int to;
  final Animation<double> morph;
  final Animation<double> beat;
  final Animation<double> progress;

  static double _shape(int seed, int i, int n) {
    final s = seed * 1.913 + 0.7;
    final x = i / n;
    final env = 0.55 + 0.45 * math.sin(x * math.pi * (1.5 + (seed % 3) * 0.5) + s);
    final grain = (math.sin(i * 0.61 + s * 3) * math.sin(i * 0.23 + s)).abs();
    return (0.18 + 0.82 * env.abs() * (0.45 + 0.55 * grain)).clamp(0.12, 1.0);
  }

  @override
  void paint(Canvas canvas, Size size) {
    const step = 3.4;
    const barW = 1.7;
    final n = (size.width / step).floor();
    final m = Curves.easeInOutCubic.transform(morph.value);
    final p = progress.value;
    final px = size.width * p;
    final beatT = beat.value * 2 * math.pi;

    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromLTWH(-6, -9, px + 6, size.height + 18),
        const Radius.circular(10),
      ),
      Paint()..color = VinylConstellationColors.pillPlayed,
    );

    final played = Paint()
      ..color = VinylConstellationColors.bar
      ..strokeWidth = barW
      ..strokeCap = StrokeCap.round;
    final idle = Paint()
      ..color = VinylConstellationColors.barIdle
      ..strokeWidth = barW
      ..strokeCap = StrokeCap.round;
    final mid = size.height / 2;
    for (var i = 0; i < n; i++) {
      final x = i * step + barW / 2;
      final base = lerpDouble(_shape(from, i, n), _shape(to, i, n), m)!;
      // Bars near the playhead pump harder.
      final near = math.exp(-math.pow((x - px) / 40, 2));
      final pump = 1 + (0.07 + 0.2 * near) * math.sin(beatT * 2 + i * 0.55);
      final h = (base * pump * size.height * 0.5).clamp(1.5, size.height / 2);
      canvas.drawLine(Offset(x, mid - h), Offset(x, mid + h), x <= px ? played : idle);
    }
  }

  @override
  bool shouldRepaint(_WavePainter old) => old.from != from || old.to != to;
}
