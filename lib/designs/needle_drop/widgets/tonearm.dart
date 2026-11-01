import 'dart:math' as math;

import 'package:flutter/widgets.dart';

import '../layout.dart';
import '../theme.dart';

/// The tonearm: base plate, counterweight, polished tube and headshell,
/// turned [angle] radians clockwise from straight down about the pivot.
/// [drop] (0 → 1) plays a ripple from the stylus once it lands.
class Tonearm extends StatelessWidget {
  const Tonearm({super.key, required this.layout, required this.angle, required this.drop});

  final NeedleLayout layout;
  final Animation<double> angle;
  final Animation<double> drop;

  @override
  Widget build(BuildContext context) {
    return RepaintBoundary(
      child: CustomPaint(
        size: layout.size,
        painter: _TonearmPainter(layout, angle, drop),
      ),
    );
  }
}

class _TonearmPainter extends CustomPainter {
  _TonearmPainter(this.l, this.angle, this.drop) : super(repaint: Listenable.merge([angle, drop]));

  final NeedleLayout l;
  final Animation<double> angle;
  final Animation<double> drop;

  static const _tube = LinearGradient(
    colors: [Color(0xFF55555A), Color(0xFFD6D6DA), Color(0xFFFFFFFF), Color(0xFFA2A2A7), Color(0xFF46464A)],
    stops: [0, 0.34, 0.5, 0.72, 1],
  );

  @override
  void paint(Canvas canvas, Size size) {
    final a = angle.value;
    canvas.save();
    canvas.translate(l.pivot.dx, l.pivot.dy);
    canvas.scale(l.u);

    // Base plate (does not turn).
    canvas.drawCircle(const Offset(-6, 2), 54, Paint()..color = NeedleDropColors.armBase);
    canvas.drawCircle(
      const Offset(-6, 2),
      54,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.2
        ..color = const Color(0xFF1B1B1E),
    );

    canvas.rotate(a);

    // Soft shadow of the arm on the platter.
    canvas.drawRRect(
      RRect.fromRectAndRadius(const Rect.fromLTWH(1, 24, 12, 316), const Radius.circular(6)),
      Paint()
        ..color = const Color(0x99000000)
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 7),
    );

    // Counterweight.
    final blockRect = const Rect.fromLTWH(-40, -44, 54, 38);
    canvas.drawRRect(
      RRect.fromRectAndRadius(blockRect, const Radius.circular(5)),
      Paint()
        ..shader = const LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [Color(0xFF38383B), NeedleDropColors.armBlock, Color(0xFF1C1C1F)],
        ).createShader(blockRect),
    );
    canvas.drawRRect(
      RRect.fromRectAndRadius(const Rect.fromLTWH(-33, -58, 26, 16), const Radius.circular(3)),
      Paint()..color = const Color(0xFF2D2D30),
    );

    // Collar, tube, lower joint.
    canvas.drawRRect(
      RRect.fromRectAndRadius(const Rect.fromLTWH(-6, -8, 12, 30), const Radius.circular(3)),
      Paint()..color = NeedleDropColors.armJoint,
    );
    const tubeRect = Rect.fromLTWH(-4.5, 20, 9, 240);
    canvas.drawRect(tubeRect, Paint()..shader = _tube.createShader(tubeRect));
    canvas.drawRRect(
      RRect.fromRectAndRadius(const Rect.fromLTWH(-6, 258, 12, 18), const Radius.circular(3)),
      Paint()..color = NeedleDropColors.armJoint,
    );

    // Headshell, cartridge and finger lift.
    canvas.translate(0, 274);
    canvas.rotate(0.18);
    const shellRect = Rect.fromLTWH(-11, 0, 22, 50);
    canvas.drawRRect(
      RRect.fromRectAndRadius(shellRect, const Radius.circular(4)),
      Paint()
        ..shader = const LinearGradient(
          colors: [Color(0xFF1E1E21), Color(0xFF323236), Color(0xFF1A1A1D)],
        ).createShader(shellRect),
    );
    canvas.drawRRect(
      RRect.fromRectAndRadius(const Rect.fromLTWH(-8, 46, 16, 14), const Radius.circular(2)),
      Paint()..color = const Color(0xFF151517),
    );
    canvas.drawLine(
      const Offset(11, 16),
      const Offset(20, 33),
      Paint()
        ..strokeWidth = 3
        ..strokeCap = StrokeCap.round
        ..color = const Color(0xFF333337),
    );
    canvas.restore();

    // Ripple where the stylus lands.
    final t = drop.value;
    if (t > 0 && t < 1) {
      final tip = l.armTip(a);
      for (final lag in const [0.0, 0.18]) {
        final k = ((t - lag) / (1 - lag)).clamp(0.0, 1.0);
        if (k <= 0) continue;
        final e = Curves.easeOutCubic.transform(k);
        canvas.drawCircle(
          tip,
          (6 + 46 * e) * l.u,
          Paint()
            ..style = PaintingStyle.stroke
            ..strokeWidth = 1.4 * l.u
            ..color = Color.fromRGBO(255, 255, 255, 0.55 * (1 - k)),
        );
      }
    }
  }

  @override
  bool shouldRepaint(_TonearmPainter old) => old.l.size != l.size || old.angle != angle || old.drop != drop;
}

/// Dashed arc from the resting stylus to the record, drawn in and faded on a
/// loop, with a pulsing ring on the stylus. Teaches the drag without a finger.
class DropHint extends StatelessWidget {
  const DropHint({super.key, required this.layout, required this.t, required this.playAngle});

  final NeedleLayout layout;
  final Animation<double> t;
  final double playAngle;

  @override
  Widget build(BuildContext context) {
    return IgnorePointer(
      child: RepaintBoundary(
        child: CustomPaint(size: layout.size, painter: _HintPainter(layout, t, playAngle)),
      ),
    );
  }
}

class _HintPainter extends CustomPainter {
  _HintPainter(this.l, this.t, this.playAngle) : super(repaint: t);

  final NeedleLayout l;
  final Animation<double> t;
  final double playAngle;

  @override
  void paint(Canvas canvas, Size size) {
    final v = t.value;
    final draw = Curves.easeInOutCubic.transform((v / 0.6).clamp(0.0, 1.0));
    final fade = 1 - ((v - 0.7) / 0.3).clamp(0.0, 1.0);
    if (fade <= 0) return;

    final radius = NeedleLayout.armReach * l.u;
    final rect = Rect.fromCircle(center: l.pivot, radius: radius);
    // Arm angle θ (clockwise from down) is canvas angle π/2 + θ.
    const start = math.pi / 2 + 0.07;
    final sweep = (playAngle - 0.07) * draw;
    final path = Path()..addArc(rect, start, sweep);

    final dash = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.6 * l.u
      ..strokeCap = StrokeCap.round
      ..color = Color.fromRGBO(255, 255, 255, 0.55 * fade);
    for (final m in path.computeMetrics()) {
      for (var d = 0.0; d < m.length; d += 9 * l.u) {
        canvas.drawPath(m.extractPath(d, math.min(d + 4 * l.u, m.length)), dash);
      }
    }
    if (draw > 0.98) {
      final end = l.armTip(playAngle);
      canvas.drawCircle(end, 3 * l.u, Paint()..color = Color.fromRGBO(255, 255, 255, 0.7 * fade));
    }

    // Pulsing ring on the resting stylus.
    final pulse = (v * 2) % 1;
    canvas.drawCircle(
      l.armTip(0),
      (10 + 10 * pulse) * l.u,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.5 * l.u
        ..color = Color.fromRGBO(255, 255, 255, 0.5 * (1 - pulse) * fade),
    );
  }

  @override
  bool shouldRepaint(_HintPainter old) => old.l.size != l.size || old.t != t;
}
