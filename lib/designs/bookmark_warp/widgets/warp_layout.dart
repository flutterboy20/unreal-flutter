import 'dart:math' as math;

import 'package:flutter/animation.dart';

import '../motion.dart';
import '../theme.dart';

const _assets = 'assets/designs/bookmark-warp';

/// One card of the collage, at its final (pulled back) place.
class CollageCard {
  const CollageCard(this.name, this.center, this.width, this.aspect);

  final String name;

  /// Center as fractions of screen width and height.
  final Offset center;

  /// Width as a fraction of screen width.
  final double width;

  /// Width / height.
  final double aspect;

  String get asset => '$_assets/$name.jpg';
}

/// Paint order. The hero card comes first; the rest drop in this order.
const collage = [
  CollageCard('hero', Offset(0.33, 0.105), 0.24, 0.82),
  CollageCard('orchid', Offset(0.50, 0.215), 0.22, 1.2),
  CollageCard('lotus', Offset(0.22, 0.345), 0.22, 1.0),
  CollageCard('sunset', Offset(0.36, 0.44), 0.24, 0.9),
  CollageCard('lake', Offset(0.74, 0.31), 0.28, 1.3),
  CollageCard('statue', Offset(0.82, 0.44), 0.24, 0.8),
  CollageCard('cubes', Offset(0.62, 0.62), 0.26, 1.0),
  CollageCard('cat', Offset(0.18, 0.52), 0.33, 0.85),
  CollageCard('blob', Offset(0.52, 0.395), 0.46, 1.0),
  CollageCard('lemon', Offset(0.68, 0.525), 0.46, 1.25),
  CollageCard('van', Offset(0.49, 0.665), 0.44, 1.15),
];

final streamAssets = [for (var i = 1; i <= 14; i++) '$_assets/stream_${i.toString().padLeft(2, '0')}.jpg'];

/// Aspect of every stream image (360x420).
const streamAspect = 360 / 420;

/// An image flying down the warp tunnel into the bookmark.
class WarpParticle {
  const WarpParticle({
    required this.image,
    required this.start,
    required this.life,
    required this.direction,
    required this.distance,
    required this.size,
    required this.rotation,
  });

  /// Index into the combined image list (stream images, then collage).
  final int image;
  final double start;
  final double life;

  /// Unit vector from the bookmark toward where it spawns.
  final Offset direction;

  /// Spawn distance as a fraction of screen height.
  final double distance;

  /// Starting width as a fraction of screen width.
  final double size;
  final double rotation;

  double get end => start + life;
}

/// Deterministic stream so every run (and the recording) looks the same.
final List<WarpParticle> warpParticles = () {
  final rnd = math.Random(7);
  const count = 46;
  final (from, to) = BookmarkWarpMotion.stream;
  final (minLife, maxLife) = BookmarkWarpMotion.streamLife;
  final imageCount = streamAssets.length + collage.length;
  return [
    for (var i = 0; i < count; i++)
      () {
        // Triangular spread keeps most images in the upper funnel.
        final spread = (rnd.nextDouble() + rnd.nextDouble() - 1) * 0.85;
        final angle = -math.pi / 2 + spread;
        return WarpParticle(
          image: (i * 7) % imageCount,
          start: from + (to - from) * i / count + rnd.nextDouble() * 40,
          life: minLife + (maxLife - minLife) * rnd.nextDouble(),
          direction: Offset(math.cos(angle), math.sin(angle)),
          distance: 0.85 + rnd.nextDouble() * 0.45,
          size: 0.26 + rnd.nextDouble() * 0.3,
          rotation: (rnd.nextDouble() - 0.5) * 0.35,
        );
      }(),
  ];
}();

/// Progress of [t] through the window (from, to), clamped to 0..1.
double window(double t, (double, double) w) => ((t - w.$1) / (w.$2 - w.$1)).clamp(0.0, 1.0);

/// Screen geometry for one frame size.
class WarpGeometry {
  WarpGeometry(this.size);

  final Size size;

  double get w => size.width;
  double get h => size.height;

  Rect logoRect() {
    final lw = BookmarkWarpSpace.logoWidth * w;
    final c = Offset(BookmarkWarpSpace.logoCenter.dx * w, BookmarkWarpSpace.logoCenter.dy * h);
    return Rect.fromCenter(center: c, width: lw, height: lw * BookmarkWarpSpace.bookmarkAspect);
  }

  /// The logo zooms about a point above its notch, so the notch exits at the bottom.
  Offset get logoAnchor => Offset(0.5 * w, 0.45 * h);

  Offset get cameraAnchor => Offset(BookmarkWarpSpace.cameraAnchor.dx * w, BookmarkWarpSpace.cameraAnchor.dy * h);

  double cameraScale(double t) {
    final p = Curves.easeInOutCubic.transform(window(t, BookmarkWarpMotion.camera));
    return BookmarkWarpSpace.cameraStartScale + (1 - BookmarkWarpSpace.cameraStartScale) * p;
  }

  /// Card rect at the pulled-back layout.
  Rect cardRect(CollageCard c) {
    final cw = c.width * w;
    return Rect.fromCenter(center: Offset(c.center.dx * w, c.center.dy * h), width: cw, height: cw / c.aspect);
  }

  /// Card rect through the camera at time [t].
  Rect cardRectAt(CollageCard c, double t) {
    final s = cameraScale(t);
    final r = cardRect(c);
    final a = cameraAnchor;
    return Rect.fromCenter(center: a + (r.center - a) * s, width: r.width * s, height: r.height * s);
  }

  Size get iconSize {
    final iw = BookmarkWarpSpace.iconWidth * w;
    return Size(iw, iw * BookmarkWarpSpace.bookmarkAspect);
  }

  Offset iconCenter(double t) {
    final p = BookmarkWarpMotion.riseCurve.transform(window(t, BookmarkWarpMotion.rise));
    final y = BookmarkWarpSpace.iconStartY + (BookmarkWarpSpace.iconEndY - BookmarkWarpSpace.iconStartY) * p;
    return Offset(0.5 * w, y * h);
  }

  /// Where images vanish: a little above the icon's middle.
  Offset vanish(double t) => iconCenter(t) - Offset(0, iconSize.height * 0.12);
}
