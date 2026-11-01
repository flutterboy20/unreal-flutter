import 'dart:math' as math;

import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';

import '../albums.dart';
import '../theme.dart';
import 'sleeve_art.dart';

/// Label radius as a share of the record radius, measured on the design.
const _labelRatio = 0.44;

/// A black vinyl record with the album art as its label. The grooves and
/// label turn with [spin] (radians); the light sheen stays put, the way a
/// real record catches a lamp while it spins underneath it.
class Vinyl extends StatelessWidget {
  const Vinyl({super.key, required this.album, required this.spin});

  final Album album;
  final ValueListenable<double> spin;

  @override
  Widget build(BuildContext context) {
    return AspectRatio(
      aspectRatio: 1,
      child: Stack(
        fit: StackFit.expand,
        children: [
          const RepaintBoundary(child: CustomPaint(painter: _RecordPainter())),
          ValueListenableBuilder<double>(
            valueListenable: spin,
            builder: (context, a, child) => Transform.rotate(angle: a, child: child),
            child: Stack(
              fit: StackFit.expand,
              children: [
                const CustomPaint(painter: _GrooveGlintPainter()),
                Center(
                  child: FractionallySizedBox(
                    widthFactor: _labelRatio,
                    heightFactor: _labelRatio,
                    child: ClipOval(child: SleeveArt(album: album, cacheSize: 480)),
                  ),
                ),
              ],
            ),
          ),
          const IgnorePointer(child: CustomPaint(painter: _SheenPainter())),
        ],
      ),
    );
  }
}

/// Body, rim, groove rings, dead wax and the spindle.
class _RecordPainter extends CustomPainter {
  const _RecordPainter();

  @override
  void paint(Canvas canvas, Size size) {
    final c = size.center(Offset.zero);
    final r = size.width / 2;

    canvas.drawCircle(c, r, Paint()..color = NeedleDropColors.vinyl);
    // Raised rim.
    canvas.drawCircle(
      c,
      r * 0.985,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = r * 0.03
        ..color = const Color(0xFF19191B),
    );

    // Fine grooves, with a few smooth gaps between tracks.
    final groove = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = math.max(0.6, r * 0.0035);
    const gaps = [0.58, 0.69, 0.81, 0.9];
    for (var t = 0.475; t < 0.955; t += 0.0085) {
      if (gaps.any((g) => (t - g).abs() < 0.008)) continue;
      final i = (t * 1000).round();
      groove.color = i.isEven ? const Color(0xFF1E1E20) : const Color(0xFF131315);
      canvas.drawCircle(c, r * t, groove);
    }
    final gap = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = r * 0.012
      ..color = const Color(0xFF080809);
    for (final g in gaps) {
      canvas.drawCircle(c, r * g, gap);
    }

    // Dead wax around the label.
    canvas.drawCircle(
      c,
      r * (_labelRatio + 0.018),
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = r * 0.036
        ..color = NeedleDropColors.deadWax,
    );
  }

  @override
  bool shouldRepaint(_RecordPainter old) => false;
}

/// Faint uneven arcs in the grooves. They turn with the record, so the spin
/// reads even though the grooves themselves are perfect circles.
class _GrooveGlintPainter extends CustomPainter {
  const _GrooveGlintPainter();

  static final _arcs = () {
    final rnd = math.Random(7);
    return List.generate(26, (_) {
      return (
        0.49 + rnd.nextDouble() * 0.46,
        rnd.nextDouble() * math.pi * 2,
        0.25 + rnd.nextDouble() * 1.1,
        0.025 + rnd.nextDouble() * 0.05,
      );
    });
  }();

  @override
  void paint(Canvas canvas, Size size) {
    final c = size.center(Offset.zero);
    final r = size.width / 2;
    final p = Paint()
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round
      ..strokeWidth = math.max(0.8, r * 0.006);
    for (final (t, start, sweep, alpha) in _arcs) {
      p.color = Color.fromRGBO(255, 255, 255, alpha);
      canvas.drawArc(Rect.fromCircle(center: c, radius: r * t), start, sweep, false, p);
    }
    // Spindle.
    canvas.drawCircle(c, r * 0.028, Paint()..color = const Color(0xFF050505));
    canvas.drawCircle(
      c,
      r * 0.028,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = r * 0.006
        ..color = const Color(0x55FFFFFF),
    );
  }

  @override
  bool shouldRepaint(_GrooveGlintPainter old) => false;
}

/// Two opposite wedges of soft light across the groove area.
class _SheenPainter extends CustomPainter {
  const _SheenPainter();

  @override
  void paint(Canvas canvas, Size size) {
    final c = size.center(Offset.zero);
    final r = size.width / 2;
    final rect = Rect.fromCircle(center: c, radius: r);
    const hi = NeedleDropColors.grooveHi;
    final sheen = Paint()
      ..shader = SweepGradient(
        // Brighter wedge upper left, weaker one lower right (clockwise from 3 o'clock).
        colors: [
          hi.withValues(alpha: 0),
          hi.withValues(alpha: 0.3),
          hi.withValues(alpha: 0),
          hi.withValues(alpha: 0),
          hi.withValues(alpha: 0.6),
          hi.withValues(alpha: 0),
        ],
        stops: const [0.1, 0.2, 0.32, 0.6, 0.71, 0.84],
      ).createShader(rect)
      ..blendMode = BlendMode.plus;

    // Only over the grooves, not the label.
    final ring = Path()
      ..fillType = PathFillType.evenOdd
      ..addOval(Rect.fromCircle(center: c, radius: r * 0.995))
      ..addOval(Rect.fromCircle(center: c, radius: r * (_labelRatio + 0.035)));
    canvas.drawPath(ring, sheen);
  }

  @override
  bool shouldRepaint(_SheenPainter old) => false;
}
