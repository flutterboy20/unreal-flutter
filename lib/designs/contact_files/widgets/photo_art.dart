import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter/widgets.dart';

import '../model/layout.dart';
import '../model/photos.dart';
import '../theme.dart';
import 'lettering.dart';

/// Lets [paint] draw around the middle of a sheet lying at [pose].
void onSheet(Canvas canvas, Pose pose, VoidCallback paint) {
  canvas
    ..save()
    ..translate(pose.x, pose.y)
    ..rotate(pose.angle)
    ..scale(pose.scale);
  paint();
  canvas.restore();
}

/// A soft shadow straight below a sheet, whichever way the sheet is turned.
void sheetShadow(Canvas canvas, RRect sheet, double angle, double height, [double strength = 1]) {
  final down = Offset(math.sin(angle), math.cos(angle));
  canvas
    ..drawRRect(
      sheet.deflate(height * 0.2).shift(down * height),
      Paint()
        ..color = ContactFilesColors.shadow.withValues(alpha: 0.42 * strength)
        ..maskFilter = MaskFilter.blur(BlurStyle.normal, height * 0.8),
    )
    ..drawRRect(
      sheet.shift(down * 1.2),
      Paint()
        ..color = ContactFilesColors.shadow.withValues(alpha: 0.2 * strength)
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 1.6),
    );
}

/// Photos on the table: as stamps and as polaroids.
class PhotoArt {
  const PhotoArt(this.photos, this.text);

  final PhotoStore photos;
  final Lettering text;

  static const stamp = Size(42, 48);
  static const _step = 6.0;

  /// A stamp with its perforated edge, around the origin.
  static final _perforated = () {
    final sheet = Path()..addRect(Rect.fromCenter(center: Offset.zero, width: stamp.width, height: stamp.height));
    final holes = Path();
    void hole(double x, double y) => holes.addOval(Rect.fromCircle(center: Offset(x, y), radius: 1.75));
    for (var x = -stamp.width / 2; x <= stamp.width / 2; x += _step) {
      hole(x, -stamp.height / 2);
      hole(x, stamp.height / 2);
    }
    for (var y = -stamp.height / 2; y <= stamp.height / 2; y += _step) {
      hole(-stamp.width / 2, y);
      hole(stamp.width / 2, y);
    }
    return Path.combine(PathOperation.difference, sheet, holes);
  }();

  void paintStamp(Canvas canvas, Photo photo, {double lift = 0, double opacity = 1}) {
    if (opacity <= 0) return;
    canvas.drawPath(
      _perforated.shift(Offset(0, 0.8 + lift * 12)),
      Paint()
        ..color = ContactFilesColors.shadow.withValues(alpha: 0.28 * opacity)
        ..maskFilter = MaskFilter.blur(BlurStyle.normal, 1 + lift * 6),
    );
    canvas.drawPath(_perforated, Paint()..color = ContactFilesColors.paper.withValues(alpha: opacity));
    final picture = Rect.fromCenter(center: Offset.zero, width: stamp.width - 7, height: stamp.height - 7);
    _photo(canvas, photo, picture, opacity);
    if (opacity < 1) return;
    text('${photo.index % 4 + 1}', ContactFilesText.postage, ContactFilesColors.paper).paint(canvas, picture.topLeft + const Offset(2.5, 1.5));
  }

  /// A polaroid around the origin.
  void paintPolaroid(Canvas canvas, Photo photo, String caption, Color ink, double angle, double hold) {
    const size = FileLayout.polaroid;
    final sheet = RRect.fromRectAndRadius(
      Rect.fromCenter(center: Offset.zero, width: size.width, height: size.height),
      const Radius.circular(1.8),
    );
    sheetShadow(canvas, sheet, angle, 10 + hold * 6);
    canvas.drawRRect(sheet, Paint()..color = ContactFilesColors.polaroid);
    final picture = Rect.fromLTWH(-size.width / 2 + 7, -size.height / 2 + 7, size.width - 14, size.width - 14);
    _photo(canvas, photo, picture, 1);
    canvas.drawRect(
      picture,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 0.6
        ..color = const Color(0x24000000),
    );
    final words = text(caption, ContactFilesText.caption, ink);
    words.paint(canvas, Offset(picture.right - words.width - 4, picture.bottom + 2.5));
    // Small print, for when the polaroid is held up.
    if (hold > 0.3) {
      final by = text('${photo.photographer} / Unsplash', ContactFilesText.credit, ink.withValues(alpha: 0.55));
      canvas
        ..save()
        ..translate(picture.left - 2, picture.bottom)
        ..rotate(-math.pi / 2);
      by.paint(canvas, Offset(0, -by.height + 0.6));
      canvas.restore();
    }
  }

  void _photo(Canvas canvas, Photo photo, Rect rect, double opacity) {
    canvas.drawRect(
      rect,
      Paint()
        ..color = Color.fromRGBO(0, 0, 0, opacity)
        ..shader = ui.Gradient.linear(rect.topCenter, rect.bottomCenter, [photo.top, photo.bottom]),
    );
    final image = photos.image(photo);
    if (image == null) return;
    canvas.drawImageRect(
      image,
      _cover(image, rect.size),
      rect,
      Paint()
        ..filterQuality = FilterQuality.medium
        ..color = Color.fromRGBO(0, 0, 0, photos.opacity(photo) * opacity),
    );
  }

  static Rect _cover(ui.Image image, Size to) {
    final from = Size(image.width.toDouble(), image.height.toDouble());
    final fitted = applyBoxFit(BoxFit.cover, from, to).source;
    return Alignment.center.inscribe(fitted, Offset.zero & from);
  }
}
