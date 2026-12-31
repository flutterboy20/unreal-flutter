import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter/widgets.dart';

import '../theme.dart';

/// Sunlit plaster with the shadow of a window across it. It never changes, so
/// it is painted once into an image: the blurs would be costly every frame.
class Wall extends StatefulWidget {
  const Wall({super.key});

  @override
  State<Wall> createState() => _WallState();
}

class _WallState extends State<Wall> {
  ui.Image? _image;
  Size? _size;

  ui.Image _paintOnce(Size size) {
    if (_image != null && _size == size) return _image!;
    _image?.dispose();
    _size = size;
    // Everything here is soft, so more pixels would show nothing new.
    const ratio = 1.5;
    final recorder = ui.PictureRecorder();
    _WallArt.paint(Canvas(recorder)..scale(ratio), size);
    final picture = recorder.endRecording();
    _image = picture.toImageSync((size.width * ratio).ceil(), (size.height * ratio).ceil());
    picture.dispose();
    return _image!;
  }

  @override
  void dispose() {
    _image?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, box) => RawImage(
        image: _paintOnce(box.biggest).clone(),
        fit: BoxFit.fill,
        width: box.maxWidth,
        height: box.maxHeight,
      ),
    );
  }
}

abstract final class _WallArt {
  static void paint(Canvas canvas, Size size) {
    final w = size.width, h = size.height;
    final all = Offset.zero & size;
    canvas.drawRect(
      all,
      Paint()
        ..shader = const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [Color(0xFFEDB87B), PostcardRackColors.wall, PostcardRackColors.wallDeep],
          stops: [0, 0.45, 1],
        ).createShader(all),
    );

    // Uneven trowel work: broad pale and dark patches.
    final random = math.Random(24);
    for (var i = 0; i < 46; i++) {
      final pale = i.isEven;
      final center = Offset(random.nextDouble() * w, random.nextDouble() * h);
      final radius = 30 + random.nextDouble() * 110;
      final rect = Rect.fromCenter(center: center, width: radius * 2.3, height: radius * 1.5);
      canvas.drawOval(
        rect,
        Paint()
          ..color = (pale ? const Color(0xFFF7CD95) : const Color(0xFFCB8D4C))
              .withValues(alpha: 0.05 + random.nextDouble() * 0.09)
          ..maskFilter = MaskFilter.blur(BlurStyle.normal, radius * 0.32),
      );
    }

    // The window's bars, falling across the wall at an angle.
    final shadow = Paint()
      ..color = PostcardRackColors.wallShade.withValues(alpha: 0.52)
      ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 11);
    canvas
      ..drawPath(_band(Offset(-40, h * 0.325), Offset(w + 40, h * 0.655), 40), shadow)
      ..drawPath(_band(Offset(-40, h * 0.865), Offset(w * 0.62, h * 1.06), 46), shadow);
    final frame = Path()
      ..moveTo(w * 0.835, -40)
      ..lineTo(w * 0.955, -40)
      ..lineTo(w * 0.965, h + 40)
      ..lineTo(w * 0.825, h + 40)
      ..close();
    canvas
      ..drawPath(frame, shadow..color = PostcardRackColors.wallShade.withValues(alpha: 0.62))
      ..drawPath(
        _band(Offset(w * 0.93, h * 0.6), Offset(w + 60, h * 0.655), 50),
        shadow..color = PostcardRackColors.wallShade.withValues(alpha: 0.35),
      );

    // Fine grain in the plaster.
    for (final (color, count) in [(const Color(0x14FFE3B8), 1400), (const Color(0x107A4A1C), 1400)]) {
      canvas.drawPoints(
        ui.PointMode.points,
        [for (var i = 0; i < count; i++) Offset(random.nextDouble() * w, random.nextDouble() * h)],
        Paint()
          ..color = color
          ..strokeWidth = 0.8
          ..strokeCap = StrokeCap.round,
      );
    }

    final floorGlow = Rect.fromLTWH(0, h * 0.86, w, h * 0.14);
    canvas.drawRect(
      floorGlow,
      Paint()
        ..shader = const LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [Color(0x00E6C9A2), Color(0x80E6C9A2)],
        ).createShader(floorGlow),
    );
  }

  static Path _band(Offset a, Offset b, double thickness) => Path()
    ..moveTo(a.dx, a.dy)
    ..lineTo(b.dx, b.dy)
    ..lineTo(b.dx, b.dy + thickness)
    ..lineTo(a.dx, a.dy + thickness)
    ..close();
}
