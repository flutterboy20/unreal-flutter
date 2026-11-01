import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter/widgets.dart';

import '../theme.dart';
import 'portal_rig.dart';

/// Thin glowing gold frame. It traces itself in from the top centre, and its
/// bright spot slides round to face the eye as the phone tilts.
class PortalRim extends StatelessWidget {
  const PortalRim({super.key, required this.rig});

  final PortalRig rig;

  @override
  Widget build(BuildContext context) {
    return IgnorePointer(
      child: CustomPaint(size: Size.infinite, painter: _RimPainter(rig)),
    );
  }
}

class _RimPainter extends CustomPainter {
  _RimPainter(this.rig) : super(repaint: rig);

  final PortalRig rig;

  Size? _pathSize;
  Path? _path;
  ui.PathMetric? _metric;

  /// The card outline, starting at the top centre and running clockwise.
  void _ensurePath(Size size) {
    if (_pathSize == size) return;
    const r = GyroPortalSpace.radius;
    final w = size.width, h = size.height;
    final path = Path()
      ..moveTo(w / 2, 0)
      ..lineTo(w - r, 0)
      ..arcToPoint(Offset(w, r), radius: const Radius.circular(r))
      ..lineTo(w, h - r)
      ..arcToPoint(Offset(w - r, h), radius: const Radius.circular(r))
      ..lineTo(r, h)
      ..arcToPoint(Offset(0, h - r), radius: const Radius.circular(r))
      ..lineTo(0, r)
      ..arcToPoint(const Offset(r, 0), radius: const Radius.circular(r))
      ..close();
    _pathSize = size;
    _path = path;
    _metric = path.computeMetrics().first;
  }

  @override
  void paint(Canvas canvas, Size size) {
    _ensurePath(size);
    final metric = _metric!;
    final p = rig.trace;
    if (p <= 0) return;

    // Two strokes leaving the top centre in both directions, meeting below.
    final len = metric.length;
    final Path stroke;
    if (p >= 1) {
      stroke = _path!;
    } else {
      stroke = Path()
        ..addPath(metric.extractPath(0, len * p / 2), Offset.zero)
        ..addPath(metric.extractPath(len * (1 - p / 2), len), Offset.zero);
    }

    final rect = Offset.zero & size;
    final rrect = RRect.fromRectAndRadius(rect, const Radius.circular(GyroPortalSpace.radius));
    final face = math.atan2(-rig.eyeY, rig.eyeX);
    final lean = math.min(1.0, math.sqrt(rig.eyeX * rig.eyeX + rig.eyeY * rig.eyeY));
    final flash = rig.glow;
    final turn =
        (Matrix4.translationValues(rect.center.dx, rect.center.dy, 0)
              ..multiply(Matrix4.rotationZ(face))
              ..multiply(Matrix4.translationValues(-rect.center.dx, -rect.center.dy, 0)))
            .storage;

    if (p >= 1) {
      canvas.save();
      canvas.clipRRect(rrect);
      // Glass glare: a faint diagonal band that slides against the tilt.
      final shift = -rig.eyeX * 0.25 + rig.eyeY * 0.15;
      canvas.drawRect(
        rect,
        Paint()
          ..shader = ui.Gradient.linear(
            rect.topLeft,
            rect.bottomRight,
            const [Color(0x00FFFFFF), Color(0x0EFFFFFF), Color(0x00FFFFFF)],
            [(0.25 + shift).clamp(0.0, 1.0), (0.36 + shift).clamp(0.0, 1.0), (0.47 + shift).clamp(0.0, 1.0)],
          ),
      );
      // Bevel: a dark inner lip, then a hairline catching the light.
      canvas.drawRRect(
        rrect.deflate(1.6),
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1
          ..color = GyroPortalColors.rimShadow,
      );
      canvas.drawRRect(
        rrect.deflate(2.5),
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 0.6
          ..color = const Color(0x24FFF2D0),
      );
      // Warm light from the frame on the walls just inside.
      canvas.drawRRect(
        rrect.deflate(3),
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 6
          ..color = GyroPortalColors.rimGlow.withValues(alpha: 0.14 + 0.3 * flash)
          ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 5),
      );
      canvas.restore();
    }

    // Brushed gold: alternating bright and deep bands round the frame, turned
    // so the brightest band faces the eye.
    final gold = ui.Gradient.sweep(
      rect.center,
      GyroPortalColors.rimBands,
      const [0, 0.12, 0.27, 0.4, 0.55, 0.7, 0.86, 1],
      TileMode.clamp,
      0,
      math.pi * 2,
      turn,
    );

    // Tight halo, brighter on the side facing the eye.
    canvas.drawPath(
      stroke,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 3
        ..shader = gold
        ..color = const Color(0xFFFFFFFF).withValues(alpha: 0.32 + 0.2 * lean + 0.35 * flash)
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 3.5),
    );
    canvas.drawPath(
      stroke,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = GyroPortalSpace.rimWidth
        ..strokeCap = StrokeCap.round
        ..shader = gold,
    );

    // Specular glint: a short white run that slides round toward the eye.
    canvas.drawPath(
      stroke,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = GyroPortalSpace.rimWidth
        ..strokeCap = StrokeCap.round
        ..shader = ui.Gradient.sweep(
          rect.center,
          [
            Color.fromRGBO(255, 255, 255, 0.55 + 0.4 * lean),
            const Color(0x00FFFFFF),
            const Color(0x00FFFFFF),
            Color.fromRGBO(255, 255, 255, 0.55 + 0.4 * lean),
          ],
          const [0, 0.045, 0.955, 1],
          TileMode.clamp,
          0,
          math.pi * 2,
          turn,
        ),
    );
  }

  @override
  bool shouldRepaint(_RimPainter old) => old.rig != rig;
}
