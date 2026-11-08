import 'package:flutter/material.dart';

import '../motion.dart';
import '../showcase.dart';
import '../theme.dart';

/// "‹  Slide to Adjust  ›" bar that turns into a moving tick ruler while the
/// time is scrubbed. Ticks swell near the center, like a magnifier.
class SlideRuler extends StatelessWidget {
  const SlideRuler({
    super.key,
    required this.offset,
    required this.showLabel,
    required this.onStart,
    required this.onUpdate,
    required this.onEnd,
  });

  /// Current scrub offset in minutes; scrolls the ticks.
  final double offset;
  final bool showLabel;
  final VoidCallback onStart;
  final ValueChanged<double> onUpdate;
  final ValueChanged<double> onEnd;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      key: WorldDialKeys.ruler,
      behavior: HitTestBehavior.opaque,
      onHorizontalDragStart: (_) => onStart(),
      onHorizontalDragUpdate: (d) => onUpdate(d.delta.dx),
      onHorizontalDragEnd: (d) => onEnd(d.velocity.pixelsPerSecond.dx),
      child: Container(
        height: WorldDialSpace.ruler,
        width: double.infinity,
        decoration: BoxDecoration(
          color: WorldDialColors.glass,
          borderRadius: BorderRadius.circular(WorldDialSpace.ruler / 2),
          border: Border.all(color: WorldDialColors.hairline),
        ),
        child: Stack(
          alignment: Alignment.center,
          children: [
            Positioned.fill(
              left: 44,
              right: 44,
              child: AnimatedOpacity(
                opacity: showLabel ? 0 : 1,
                duration: WorldDialMotion.fade,
                child: RepaintBoundary(
                  child: ShaderMask(
                    blendMode: BlendMode.dstIn,
                    shaderCallback: (r) => const LinearGradient(
                      colors: [
                        Color(0x00FFFFFF),
                        Color(0xFFFFFFFF),
                        Color(0xFFFFFFFF),
                        Color(0x00FFFFFF),
                      ],
                      stops: [0, 0.3, 0.7, 1],
                    ).createShader(r),
                    child: CustomPaint(painter: _TickPainter(offset)),
                  ),
                ),
              ),
            ),
            AnimatedOpacity(
              opacity: showLabel ? 1 : 0,
              duration: WorldDialMotion.fade,
              child: AnimatedScale(
                scale: showLabel ? 1 : 0.92,
                duration: WorldDialMotion.chip,
                curve: WorldDialMotion.overshoot,
                child: Text(
                  'Slide to Adjust',
                  style: WorldDialText.segment.copyWith(
                    color: WorldDialColors.textMuted,
                  ),
                ),
              ),
            ),
            Positioned(
              left: 16,
              child: Icon(
                Icons.chevron_left_rounded,
                size: 26,
                color: showLabel
                    ? WorldDialColors.textFaint
                    : WorldDialColors.text,
              ),
            ),
            Positioned(
              right: 16,
              child: Icon(
                Icons.chevron_right_rounded,
                size: 26,
                color: showLabel
                    ? WorldDialColors.textFaint
                    : WorldDialColors.text,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _TickPainter extends CustomPainter {
  _TickPainter(this.offset);
  final double offset;

  /// One tick per 15 minutes.
  static const _step = 15 * 1 / WorldDialMotion.minutesPerPixel;

  @override
  void paint(Canvas canvas, Size size) {
    final cx = size.width / 2;
    final cy = size.height / 2;
    final px = offset / WorldDialMotion.minutesPerPixel;
    final first = ((px - cx) / _step).floor();
    final last = ((px + cx) / _step).ceil();
    final paint = Paint()
      ..strokeWidth = 1.6
      ..strokeCap = StrokeCap.round;
    for (var i = first; i <= last; i++) {
      final x = cx + i * _step - px;
      final near = (1 - ((x - cx).abs() / (size.width * 0.32))).clamp(0.0, 1.0);
      final hour = i % 4 == 0;
      final h = (hour ? 13.0 : 9.0) + near * near * 7;
      paint.color = WorldDialColors.text.withValues(alpha: 0.35 + near * 0.6);
      canvas.drawLine(Offset(x, cy - h / 2), Offset(x, cy + h / 2), paint);
    }
  }

  @override
  bool shouldRepaint(_TickPainter old) => old.offset != offset;
}
