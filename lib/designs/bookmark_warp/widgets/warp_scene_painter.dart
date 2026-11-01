import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter/foundation.dart';
import 'package:flutter/animation.dart';
import 'package:flutter/rendering.dart';

import '../motion.dart';
import '../theme.dart';
import 'bookmark_path.dart';
import 'warp_images.dart';
import 'warp_layout.dart';

/// Draws the whole intro on one timeline: logo zoom, hero card, collage,
/// warp tunnel and the bookmark icon.
class WarpScenePainter extends CustomPainter {
  WarpScenePainter({
    required this.timeline,
    required this.save,
    required this.breathe,
    required this.images,
  }) : super(repaint: Listenable.merge([timeline, save, breathe, images]));

  /// 0..1 over [BookmarkWarpMotion.total].
  final Animation<double> timeline;

  /// 0..1 badge save pop on the hero card.
  final Animation<double> save;

  /// 0..1 idle glow once the bookmark has settled.
  final Animation<double> breathe;
  final WarpImages images;

  static final _suckRank = () {
    final order = List.generate(collage.length, (i) => i)
      ..sort((a, b) => collage[b].center.dy.compareTo(collage[a].center.dy));
    final rank = List.filled(collage.length, 0);
    for (var r = 0; r < order.length; r++) {
      rank[order[r]] = r;
    }
    return rank;
  }();

  static final _streaks = () {
    final rnd = math.Random(11);
    return [
      for (var i = 0; i < 16; i++)
        (
          angle: -math.pi / 2 + (rnd.nextDouble() - 0.5) * 1.9,
          period: 420 + rnd.nextDouble() * 300,
          phase: rnd.nextDouble(),
          color: BookmarkWarpColors.streaks[i % BookmarkWarpColors.streaks.length],
        ),
    ];
  }();

  final _fill = Paint()..isAntiAlias = true;
  final _shadow = Paint()..color = const Color(0xFF000000);
  final _streak = Paint()
    ..style = PaintingStyle.stroke
    ..strokeCap = StrokeCap.round
    ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 3);

  @override
  void paint(Canvas canvas, Size size) {
    final t = timeline.value * BookmarkWarpMotion.total.inMilliseconds - BookmarkWarpMotion.lead;
    final g = WarpGeometry(size);

    _background(canvas, g, t);
    if (t < BookmarkWarpMotion.heroPop.$1) return;

    _collage(canvas, g, t, sucked: false);

    // Everything in the tunnel shares one blur layer, stretched along the
    // mostly vertical flight, so ghost copies melt into motion blur.
    final env = _warpEnvelope(t);
    if (env > 0) {
      canvas.saveLayer(
        null,
        Paint()..imageFilter = ui.ImageFilter.blur(sigmaX: 2.5 * env, sigmaY: 7 * env, tileMode: TileMode.decal),
      );
    }
    _streakLines(canvas, g, t);
    _collage(canvas, g, t, sucked: true);
    _stream(canvas, g, t);
    if (env > 0) canvas.restore();

    _icon(canvas, g, t);
  }

  void _background(Canvas canvas, WarpGeometry g, double t) {
    final p = window(t, BookmarkWarpMotion.logoZoom);
    if (p >= 1) {
      canvas.drawColor(BookmarkWarpColors.background, BlendMode.src);
      return;
    }
    canvas.drawColor(BookmarkWarpColors.paper, BlendMode.src);
    final s = 1 + 11 * BookmarkWarpMotion.logoCurve.transform(p);
    final a = g.logoAnchor;
    canvas
      ..save()
      ..translate(a.dx, a.dy)
      ..scale(s)
      ..translate(-a.dx, -a.dy)
      ..drawPath(bookmarkPath(g.logoRect()), _fill..shader = null..color = BookmarkWarpColors.background)
      ..restore();
  }

  /// Settled cards when [sucked] is false; cards on their way into the
  /// bookmark when true.
  void _collage(Canvas canvas, WarpGeometry g, double t, {required bool sucked}) {
    for (var i = 0; i < collage.length; i++) {
      final card = collage[i];
      double scale;
      double alpha;
      var dy = 0.0;
      var rot = 0.0;
      if (i == 0) {
        final p = window(t, BookmarkWarpMotion.heroPop);
        scale = Curves.easeOutBack.transform(p);
        alpha = (p * 4).clamp(0.0, 1.0);
      } else {
        final start = BookmarkWarpMotion.drops[i - 1];
        if (t < start) continue;
        final p = window(t, (start, start + BookmarkWarpMotion.drop));
        scale = 0.35 + 0.65 * Curves.easeOutBack.transform(p);
        alpha = (p * 3).clamp(0.0, 1.0);
        dy = -24 * (1 - Curves.easeOutCubic.transform(p));
        // Polish: a small wobble as the card lands.
        final side = i.isEven ? 1.0 : -1.0;
        rot = side * 0.14 * math.pow(1 - p, 2) * math.cos(p * 9);
      }
      if (alpha <= 0) continue;

      final rect = g.cardRectAt(card, t);
      final suckStart = BookmarkWarpMotion.suckStart + _suckRank[i] * BookmarkWarpMotion.suckStagger;
      final sp = window(t, (suckStart, suckStart + BookmarkWarpMotion.suck));
      if (sp >= 1) continue;

      final shader = images.cardShaders[i];
      final isHero = i == 0;
      if (sp <= 0) {
        if (sucked) continue;
        _card(
          canvas,
          shader,
          rect.center + Offset(0, dy * g.cameraScale(t)),
          rect.width * scale,
          rect.height * scale,
          rot,
          alpha,
          shadow: true,
          badge: isHero,
          // Depth of field: the far top cards soften as the camera pulls back.
          blur: i < 2 ? (2.6 - i) * window(t, BookmarkWarpMotion.camera) : 0,
        );
        continue;
      }

      if (!sucked) continue;

      // Sucked into the bookmark, with a ghost trail for motion blur.
      final v = g.vanish(t);
      for (var k = 5; k >= 0; k--) {
        final pk = sp - k * 0.035;
        if (pk < 0) continue;
        final e = Curves.easeInCubic.transform(pk);
        final s = 1 - 0.94 * e;
        _card(
          canvas,
          shader,
          Offset.lerp(rect.center, v, e)!,
          rect.width * s,
          rect.height * s,
          0,
          k == 0 ? 1 : 0.4 * (1 - k / 6),
          badge: isHero && k == 0,
        );
      }
    }
  }

  void _card(
    Canvas canvas,
    ui.Shader? shader,
    Offset center,
    double cw,
    double ch,
    double rot,
    double alpha, {
    bool shadow = false,
    bool badge = false,
    double blur = 0,
  }) {
    if (cw < 1 || ch < 1) return;
    if (blur > 0) {
      canvas.saveLayer(
        Rect.fromCenter(center: center, width: cw * 1.5, height: ch * 1.5),
        Paint()..imageFilter = ui.ImageFilter.blur(sigmaX: blur, sigmaY: blur, tileMode: TileMode.decal),
      );
    }
    final r = math.min(cw, ch) * 0.09;
    canvas
      ..save()
      ..translate(center.dx, center.dy);
    if (rot != 0) canvas.rotate(rot);
    if (shadow) {
      _shadow
        ..color = Color.fromRGBO(0, 0, 0, 0.55 * alpha)
        ..maskFilter = MaskFilter.blur(BlurStyle.normal, 6 + cw * 0.04);
      canvas.drawRRect(
        RRect.fromRectAndRadius(Rect.fromCenter(center: Offset(0, ch * 0.05), width: cw, height: ch), Radius.circular(r)),
        _shadow,
      );
    }
    _fill
      ..shader = shader
      ..color = shader == null ? Color.fromRGBO(40, 40, 48, alpha) : Color.fromRGBO(255, 255, 255, alpha);
    canvas
      ..save()
      ..scale(cw, ch)
      ..drawRRect(RRect.fromLTRBXY(-0.5, -0.5, 0.5, 0.5, r / cw, r / ch), _fill)
      ..restore();
    if (badge) _badge(canvas, cw, ch, alpha);
    canvas.restore();
    if (blur > 0) canvas.restore();
  }

  /// Bookmark badge in the hero card's bottom-right corner, with the save pop.
  void _badge(Canvas canvas, double cw, double ch, double alpha) {
    final bw = cw * 0.085;
    final bh = bw * BookmarkWarpSpace.bookmarkAspect;
    final c = Offset(cw / 2 - cw * 0.06 - bw / 2, ch / 2 - ch * 0.05 - bh / 2);
    final p = save.value;
    final pop = p > 0 && p < 1 ? math.sin(math.pi * math.min(1, p / 0.5)) * 0.7 : 0.0;
    final s = 1 + pop;

    if (p > 0 && p < 1) {
      final e = Curves.easeOutCubic.transform(p);
      canvas.drawCircle(
        c,
        bw * (0.7 + 2.6 * e),
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 0.5 + 2.5 * (1 - p)
          ..color = BookmarkWarpColors.saved.withValues(alpha: (1 - p) * alpha),
      );
    }

    final color = Color.lerp(BookmarkWarpColors.paper, BookmarkWarpColors.saved, (p * 4).clamp(0.0, 1.0))!;
    canvas.drawPath(
      bookmarkPath(Rect.fromCenter(center: c, width: bw * s, height: bh * s), corner: 0.08),
      Paint()..color = color.withValues(alpha: alpha),
    );
  }

  double _warpEnvelope(double t) {
    final (from, to) = BookmarkWarpMotion.streaks;
    return window(t, (from, from + 250)) * (1 - window(t, (to - 400, to)));
  }

  void _streakLines(Canvas canvas, WarpGeometry g, double t) {
    final env = _warpEnvelope(t);
    if (env <= 0) return;
    final v = g.vanish(t);
    final reach = g.h * 1.15;
    for (final s in _streaks) {
      final u = ((t - BookmarkWarpMotion.streaks.$1) / s.period + s.phase) % 1.0;
      final dir = Offset(math.cos(s.angle), math.sin(s.angle));
      final inner = reach * (1 - math.pow(u, 1.5));
      final len = g.h * (0.08 + 0.22 * (1 - u));
      final a = v + dir * inner;
      final b = v + dir * (inner + len);
      _streak
        ..strokeWidth = 1.5 + 4 * (1 - u)
        ..shader = ui.Gradient.linear(b, a, [
          s.color.withValues(alpha: 0),
          s.color.withValues(alpha: 0.85 * env),
          s.color.withValues(alpha: 0),
        ], const [0, 0.7, 1]);
      canvas.drawLine(a, b, _streak);
    }
  }

  void _stream(Canvas canvas, WarpGeometry g, double t) {
    final active = [
      for (final p in warpParticles)
        if (t >= p.start && t < p.end) (p, (t - p.start) / p.life),
    ]..sort((a, b) => b.$2.compareTo(a.$2));
    if (active.isEmpty) return;
    final v = g.vanish(t);
    Offset at(WarpParticle p, double progress) {
      final q = math.pow(progress.clamp(0.0, 1.0), 1.7).toDouble();
      return v + p.direction * (p.distance * g.h * (1 - q));
    }

    for (final (p, progress) in active) {
      final shader = images.fullShaders[p.image % images.imageCount];
      final fade = (progress * 5).clamp(0.0, 1.0);

      // Soft color trail behind each image; reads as a light streak once blurred.
      final head = at(p, progress);
      final tail = at(p, progress - 0.18);
      final color = BookmarkWarpColors.streaks[p.image % BookmarkWarpColors.streaks.length];
      _streak
        ..strokeWidth = p.size * g.w * 0.25 * (1 - progress * 0.8)
        ..shader = ui.Gradient.linear(tail, head, [
          color.withValues(alpha: 0),
          color.withValues(alpha: 0.5 * fade),
        ]);
      canvas.drawLine(tail, head, _streak);

      // Ghost copies pack closer as the image speeds up, so they never
      // separate into a dotted line near the bookmark.
      final spacing = 0.022 * (1 - 0.75 * progress);
      for (var k = 5; k >= 0; k--) {
        final pk = progress - k * spacing;
        if (pk < 0) continue;
        final q = math.pow(pk, 1.7).toDouble();
        final pos = at(p, pk);
        final cw = p.size * g.w * (0.05 + 0.95 * math.pow(1 - q, 1.3));
        _card(
          canvas,
          shader,
          pos,
          cw,
          cw / streamAspect,
          p.rotation * (1 - q),
          k == 0 ? fade : fade * 0.38 * (1 - k / 6),
        );
      }
    }
  }

  void _icon(Canvas canvas, WarpGeometry g, double t) {
    final pop = window(t, BookmarkWarpMotion.iconPop);
    if (pop <= 0) return;

    // Polish: a small gulp every time an image lands in the bookmark.
    var gulp = 0.0;
    void land(double end) {
      final dt = t - end;
      if (dt >= 0 && dt < 160) gulp += 0.07 * (1 - dt / 160);
    }

    for (final p in warpParticles) {
      land(p.end);
    }
    for (var i = 0; i < collage.length; i++) {
      land(BookmarkWarpMotion.suckStart + _suckRank[i] * BookmarkWarpMotion.suckStagger + BookmarkWarpMotion.suck);
    }
    gulp = math.min(gulp, 0.2);

    final settled = t >= BookmarkWarpMotion.rise.$2;
    final idle = settled ? breathe.value : 0.0;
    final scale = Curves.easeOutBack.transform(pop) * (1 + gulp + 0.02 * idle);
    final c = g.iconCenter(t);
    final size = g.iconSize;

    final glow = 0.22 * _warpEnvelope(t) + (settled ? 0.06 + 0.1 * idle : 0) + gulp * 0.8;
    if (glow > 0) {
      final radius = size.width * 1.9;
      canvas.drawCircle(
        c,
        radius,
        Paint()
          ..shader = ui.Gradient.radial(c, radius, [
            Color.fromRGBO(255, 255, 255, math.min(glow, 0.5)),
            const Color(0x00FFFFFF),
          ]),
      );
    }

    canvas.drawPath(
      bookmarkPath(Rect.fromCenter(center: c, width: size.width * scale, height: size.height * scale), corner: 0.06),
      _fill
        ..shader = null
        ..color = BookmarkWarpColors.paper,
    );
  }

  @override
  bool shouldRepaint(WarpScenePainter old) =>
      old.timeline != timeline || old.save != save || old.breathe != breathe || old.images != images;
}
