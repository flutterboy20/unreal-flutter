import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter/widgets.dart';

import '../theme.dart';
import 'portal_rig.dart';

/// The box interior and the tube, ray-marched by shaders/gyro_portal/portal.frag.
class PortalScene extends StatefulWidget {
  const PortalScene({super.key, required this.rig, this.onReady});

  final PortalRig rig;

  /// Called once the shader has compiled and the first frame can draw.
  final VoidCallback? onReady;

  @override
  State<PortalScene> createState() => _PortalSceneState();
}

class _PortalSceneState extends State<PortalScene> {
  static Future<ui.FragmentProgram>? _program;
  ui.FragmentShader? _shader;

  @override
  void initState() {
    super.initState();
    (_program ??= ui.FragmentProgram.fromAsset('shaders/gyro_portal/portal.frag')).then((p) {
      if (!mounted) return;
      setState(() => _shader = p.fragmentShader());
      widget.onReady?.call();
    });
  }

  @override
  void dispose() {
    _shader?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final shader = _shader;
    if (shader == null) return const SizedBox.expand();
    return RepaintBoundary(
      child: CustomPaint(
        size: Size.infinite,
        painter: _ScenePainter(rig: widget.rig, shader: shader, pixelRatio: MediaQuery.devicePixelRatioOf(context)),
      ),
    );
  }
}

class _ScenePainter extends CustomPainter {
  _ScenePainter({required this.rig, required this.shader, required this.pixelRatio}) : super(repaint: rig);

  final PortalRig rig;
  final ui.FragmentShader shader;
  final double pixelRatio;

  @override
  void paint(Canvas canvas, Size size) {
    if (size.isEmpty) return;
    // The ray march is the expensive part: cap its resolution and upscale.
    final scale = math.min(pixelRatio, GyroPortalSpace.maxRenderScale);
    final w = (size.width * scale).ceilToDouble();
    final h = (size.height * scale).ceilToDouble();
    _setUniforms(w, h);
    final paint = Paint()..shader = shader;

    if (scale >= pixelRatio - 0.01) {
      canvas.save();
      canvas.scale(size.width / w, size.height / h);
      canvas.drawRect(Rect.fromLTWH(0, 0, w, h), paint);
      canvas.restore();
      return;
    }

    final recorder = ui.PictureRecorder();
    Canvas(recorder).drawRect(Rect.fromLTWH(0, 0, w, h), paint);
    final picture = recorder.endRecording();
    final image = picture.toImageSync(w.toInt(), h.toInt());
    canvas.drawImageRect(
      image,
      Rect.fromLTWH(0, 0, w, h),
      Offset.zero & size,
      Paint()..filterQuality = FilterQuality.medium,
    );
    image.dispose();
    picture.dispose();
  }

  void _setUniforms(double w, double h) {
    final r = rig;
    var i = 0;
    void f(double v) => shader.setFloat(i++, v);
    f(w);
    f(h);
    f(r.eyeX);
    f(r.eyeY);
    f(GyroPortalSpace.eyeDistance);
    f(r.depth);
    f(r.time);
    f(r.glow);
    r.ballData.forEach(f);
    r.rings.forEach(f);
  }

  @override
  bool shouldRepaint(_ScenePainter old) => old.rig != rig || old.shader != shader || old.pixelRatio != pixelRatio;
}
