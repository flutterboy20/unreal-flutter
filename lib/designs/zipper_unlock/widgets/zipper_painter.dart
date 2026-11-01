import 'dart:math' as math;
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flutter/widgets.dart';

import '../motion.dart';
import '../theme.dart';
import 'fabric.dart';

/// Where the slider sits for zipper progress [p] (0 closed, 1 fully open).
double sliderY(double p, Size size) =>
    ZipperUnlockSpace.pullTop + p * (size.height - ZipperUnlockSpace.pullBottom - ZipperUnlockSpace.pullTop);

/// The fabric cover: two halves joined by a zipper. Above the slider the
/// halves part into a V; [fall] drops them away to the bottom corners.
class ZipperPainter extends CustomPainter {
  ZipperPainter({
    required this.pull,
    required this.fall,
    required this.hint,
    required this.swing,
    required this.textures,
    required this.fabric,
    required this.hintOn,
  }) : super(repaint: Listenable.merge([pull, fall, hint, swing, textures]));

  final Animation<double> pull;
  final Animation<double> fall;
  final Animation<double> hint;
  final Animation<double> swing;
  final FabricTextures textures;
  final Fabric fabric;
  final bool hintOn;

  static const _bleed = 40.0;
  static const _hotZone = 46.0;

  double _progress(Size size) {
    var p = pull.value;
    if (hintOn) {
      final t = hint.value;
      final bump = t < 0.3 ? math.pow(math.sin(math.pi * t / 0.3), 2).toDouble() : 0.0;
      p += bump * ZipperUnlockMotion.hintNudge / (size.height - ZipperUnlockSpace.pullBottom - ZipperUnlockSpace.pullTop);
    }
    return p;
  }

  @override
  void paint(Canvas canvas, Size size) {
    final e = fall.value;
    if (e >= 1) return;
    final p = _progress(size);
    final pc = p.clamp(0.0, 1.0);
    final y = sliderY(p.clamp(-0.06, 1.0), size);
    final edge = _edge(size, y, pc);
    final half = Path.from(edge)
      ..lineTo(-_bleed, -_bleed)
      ..lineTo(-_bleed, size.height + _bleed)
      ..close();
    final metric = edge.computeMetrics().first;
    final sliderS = size.height + _bleed - y;

    // Left half, then the right half as its mirror image.
    _half(canvas, size, half, edge, metric, sliderS, y, pc, e, mirrored: false);
    canvas
      ..save()
      ..translate(size.width, 0)
      ..scale(-1, 1);
    _half(canvas, size, half, edge, metric, sliderS, y, pc, e, mirrored: true);
    canvas.restore();

    final sliderAlpha = (1 - e * 3).clamp(0.0, 1.0);
    if (sliderAlpha > 0) _slider(canvas, Offset(size.width / 2, y), sliderAlpha);
  }

  /// The left half's inner boundary, from below the bottom edge up through
  /// the slider and out to the top edge.
  Path _edge(Size size, double y, double pc) {
    final cx = size.width / 2;
    final bx = cx - ZipperUnlockSpace.gap;
    final spread = (bx - 14) * math.pow(pc, 0.9);
    final topX = bx - spread;
    final rise = y + _bleed / 2;
    return Path()
      ..moveTo(bx, size.height + _bleed)
      ..lineTo(bx, y)
      ..cubicTo(
        bx - spread * 0.22,
        y - rise * 0.38,
        topX + spread * 0.08,
        y - rise * 0.72,
        topX,
        -_bleed / 2,
      );
  }

  void _half(
    Canvas canvas,
    Size size,
    Path half,
    Path edge,
    ui.PathMetric metric,
    double sliderS,
    double y,
    double pc,
    double e, {
    required bool mirrored,
  }) {
    canvas.save();
    if (e > 0) {
      // Drop toward the bottom corner, tipping outward.
      canvas
        ..translate(-size.width * 0.42 * e, size.height * 0.62 * e)
        ..translate(0, size.height)
        ..rotate(-0.55 * e)
        ..translate(0, -size.height);
    }

    // The fabric lifts off the screen as it opens.
    canvas.drawShadow(half, ZipperUnlockColors.fabricShadow, 3 + 9 * math.max(pc, e), false);

    final fill = Paint();
    final image = textures[fabric];
    if (image != null) {
      final s = fabric.scale;
      final m = mirrored
          ? (Matrix4.translationValues(size.width, 0, 0)..scaleByDouble(-s, s, 1, 1))
          : (Matrix4.diagonal3Values(s, s, 1));
      fill.shader = ui.ImageShader(
        image,
        TileMode.repeated,
        TileMode.repeated,
        Float64List.fromList(m.storage),
        filterQuality: FilterQuality.medium,
      );
    } else {
      fill.color = const Color(0xFF2E5396);
    }

    canvas
      ..save()
      ..clipPath(half)
      ..drawPath(half, fill);

    // Fold shading where the fabric bends away from the teeth.
    if (pc > 0.01) {
      canvas.drawPath(
        edge,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 64
          ..color = ZipperUnlockColors.fabricShadow.withValues(alpha: 0.32 * pc)
          ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 18),
      );
    }

    // Tape along the edge (the outer half of this stroke is clipped away).
    canvas
      ..drawPath(
        edge,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = ZipperUnlockSpace.tapeWidth * 2
          ..color = ZipperUnlockColors.tape,
      )
      ..restore();

    // The gap between the tapes below the slider.
    final cx = size.width / 2;
    canvas.drawRect(
      Rect.fromLTRB(cx - ZipperUnlockSpace.gap - 0.5, y, cx, size.height + _bleed),
      Paint()..color = ZipperUnlockColors.tape,
    );

    _stitchesAndTeeth(canvas, metric, sliderS, phase: mirrored ? ZipperUnlockSpace.toothPitch / 2 : 0);
    canvas.restore();
  }

  void _stitchesAndTeeth(Canvas canvas, ui.PathMetric metric, double sliderS, {required double phase}) {
    const inset = ZipperUnlockSpace.stitchInset;
    const pitch = ZipperUnlockSpace.toothPitch;
    const half = ZipperUnlockSpace.toothThickness / 2;
    final stitches = Path();
    final body = Path();
    final light = Path();
    final shade = Path();

    for (var s = 2.0; s < metric.length - 4; s += 7) {
      final t = metric.getTangentForOffset(s)!;
      final v = t.vector;
      final n = Offset(-v.dy, v.dx);
      final a = t.position - n * inset;
      stitches
        ..moveTo(a.dx, a.dy)
        ..relativeLineTo(v.dx * 3.4, v.dy * 3.4);
    }

    final hot = <(Offset, Offset, Offset, double)>[];
    for (var s = phase; s < metric.length; s += pitch) {
      final t = metric.getTangentForOffset(s)!;
      final v = t.vector;
      final n = Offset(-v.dy, v.dx);
      final d = s - sliderS;
      final k = d > 0 && d < _hotZone ? 1 - d / _hotZone : 0.0;
      final out = ZipperUnlockSpace.toothOut + 2.5 * k;
      final base = t.position - n * ZipperUnlockSpace.toothIn;
      final tip = t.position + n * out;
      body.addPolygon([base - v * half, tip - v * half, tip + v * half, base + v * half], true);
      light.addPolygon([base + n * 1.5, tip - n * 1, tip - n * 1 + v * half * 0.9, base + n * 1.5 + v * half * 0.9], true);
      shade.addPolygon([base - v * half, tip - v * half, tip - v * half * 0.45, base - v * half * 0.45], true);
      if (k > 0) hot.add((base, tip, v, k));
    }

    canvas
      ..drawPath(
        stitches,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1.3
          ..color = ZipperUnlockColors.stitch,
      )
      ..drawPath(body, Paint()..color = ZipperUnlockColors.tooth)
      ..drawPath(shade, Paint()..color = ZipperUnlockColors.toothShade)
      ..drawPath(light, Paint()..color = ZipperUnlockColors.toothLight);

    // Teeth that just came apart catch the light.
    for (final (base, tip, v, k) in hot) {
      canvas.drawPath(
        Path()..addPolygon([base - v * half, tip - v * half, tip + v * half, base + v * half], true),
        Paint()..color = ZipperUnlockColors.toothHot.withValues(alpha: 0.85 * k),
      );
    }
  }

  void _slider(Canvas canvas, Offset at, double alpha) {
    const w = ZipperUnlockSpace.sliderWidth;
    const h = ZipperUnlockSpace.sliderHeight;
    final layer = alpha < 1;
    if (layer) {
      canvas.saveLayer(null, Paint()..color = Color.fromRGBO(0, 0, 0, alpha));
    }

    final body = RRect.fromRectAndCorners(
      Rect.fromLTWH(at.dx - w / 2, at.dy - 6, w, h),
      topLeft: const Radius.circular(8),
      topRight: const Radius.circular(8),
      bottomLeft: const Radius.circular(5),
      bottomRight: const Radius.circular(5),
    );
    canvas
      ..drawShadow(Path()..addRRect(body), ZipperUnlockColors.fabricShadow, 3, false)
      ..drawRRect(body, _metal(body.outerRect));

    // The pull tab hangs from the slider and swings around its pivot.
    final pivot = at + const Offset(0, 4);
    canvas
      ..save()
      ..translate(pivot.dx, pivot.dy)
      ..rotate(swing.value);
    const tw = ZipperUnlockSpace.tabWidth;
    const tl = ZipperUnlockSpace.tabLength;
    final tab = RRect.fromRectAndRadius(const Rect.fromLTWH(-tw / 2, -4, tw, tl), const Radius.circular(tw / 2));
    canvas
      ..drawShadow(Path()..addRRect(tab), ZipperUnlockColors.fabricShadow, 4, false)
      ..drawRRect(tab, _metal(tab.outerRect))
      ..drawRRect(
        tab.deflate(0.6),
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1.2
          ..color = ZipperUnlockColors.metalDark.withValues(alpha: 0.7),
      )
      // Raised bar near the pivot.
      ..drawRRect(
        RRect.fromRectAndRadius(const Rect.fromLTWH(-6, 0, 12, 27), const Radius.circular(6)),
        _metal(const Rect.fromLTWH(-6, 0, 12, 27), bright: true),
      )
      ..drawRRect(
        RRect.fromRectAndRadius(const Rect.fromLTWH(-6, 0, 12, 27), const Radius.circular(6)),
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1
          ..color = ZipperUnlockColors.metalDark,
      )
      // Hole at the end of the tab.
      ..drawCircle(
        const Offset(0, tl - 18),
        5.6,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 2.8
          ..color = ZipperUnlockColors.metalDark,
      )
      ..restore();

    if (layer) canvas.restore();
  }

  static Paint _metal(Rect r, {bool bright = false}) => Paint()
    ..shader = ui.Gradient.linear(
      r.centerLeft,
      r.centerRight,
      bright
          ? const [ZipperUnlockColors.metal, ZipperUnlockColors.toothHot, ZipperUnlockColors.metalLight, ZipperUnlockColors.metal]
          : const [
              ZipperUnlockColors.metalDark,
              ZipperUnlockColors.metalLight,
              ZipperUnlockColors.metal,
              ZipperUnlockColors.metalDark,
            ],
      const [0, 0.35, 0.7, 1],
    );

  @override
  bool shouldRepaint(ZipperPainter old) =>
      old.fabric != fabric ||
      old.hintOn != hintOn ||
      old.pull != pull ||
      old.fall != fall ||
      old.textures != textures;
}
