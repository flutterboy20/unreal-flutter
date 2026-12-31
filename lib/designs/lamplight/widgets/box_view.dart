import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter/widgets.dart';

import '../machine.dart';
import '../model/page_store.dart';
import '../model/typeset.dart';
import '../motion.dart';
import '../theme.dart';
import 'ink.dart';
import 'paper.dart';

/// A filed page, typeset once and kept for painting.
class FiledPage {
  FiledPage(this.page, int columns)
    : set = Typeset(page.text, columns),
      date = TypedPage.dateOf(page.edited),
      words = wordCount(page.text);

  static String wordCount(String text) {
    final n = Typeset.words(text);
    return '$n ${n == 1 ? 'word' : 'words'}';
  }

  final TypedPage page;
  final Typeset set;
  final String date;
  final String words;
}

/// Where a page stands in the box. Depth 0 is the front page; between 0 and
/// -1 it is sinking into the slot behind the rail.
@immutable
class CardPose {
  const CardPose(this.left, this.top, this.scale);

  factory CardPose.at(double depth, LamplightGeo geo) {
    final front = geo.boxRail - geo.cardHeight;
    if (depth >= 0) {
      final d = math.min(depth, 7.0);
      final scale = 1 - 0.05 * d;
      return CardPose(
        (geo.width - (geo.width - LamplightGeo.cardInset * 2) * scale) / 2,
        front - (45 * d - 1.9 * d * d) * geo.stack,
        scale,
      );
    }
    final sink = Curves.easeIn.transform(math.min(-depth, 1));
    return CardPose(LamplightGeo.cardInset, front + (geo.cardHeight + 24) * sink, 1);
  }

  final double left;
  final double top;
  final double scale;
}

/// Filed pages standing behind the rail. The same painter turns a page into
/// the sheet on the desk: [open] is 0 in the box and 1 on the desk.
class DeckPainter extends CustomPainter {
  DeckPainter({
    required this.m,
    required this.geo,
    required this.stock,
    required this.pages,
    required this.opened,
    required this.gapFrom,
    required this.open,
  }) : super(repaint: Listenable.merge([m, open]));

  final LampMachine m;
  final LamplightGeo geo;
  final PaperStock? stock;
  final List<FiledPage> pages;

  /// Page moving between box and desk. Null is a blank sheet.
  final int? opened;

  /// Pages from here on are still closing up after a removal.
  final int gapFrom;
  final Animation<double> open;

  double _depth(int i) => i - m.scrub.value + (i >= gapFrom ? m.gap.value : 0);

  /// Front-most page under [p], or null.
  int? hit(Offset p) {
    if (p.dy > geo.boxRail) return null;
    for (var i = 0; i < pages.length; i++) {
      final d = _depth(i);
      if (d < -0.4 || d > 6) continue;
      final pose = CardPose.at(d, geo);
      final w = (geo.width - LamplightGeo.cardInset * 2) * pose.scale;
      if (p.dy >= pose.top && p.dx >= pose.left && p.dx <= pose.left + w) return i;
    }
    return null;
  }

  @override
  void paint(Canvas canvas, Size size) {
    final stock = this.stock;
    final u = LamplightMotion.boxCurve.transform(open.value);
    if (stock == null || u >= 1) return;
    canvas.save();
    canvas.clipRect(Rect.fromLTRB(0, 0, size.width, m.railY));
    if (pages.isEmpty) {
      Ink.line(
        canvas,
        m,
        'Nothing filed yet.',
        centerX: geo.width / 2,
        baseline: geo.deskRail - 110,
        size: 15.8,
        cell: 9.6,
        seed: 9,
        strength: 1 - u,
      );
    }
    final front = m.scrub.value.floor();
    final last = math.min(pages.length - 1, front + 7);
    for (var i = last; i >= math.max(0, front - 1); i--) {
      final d = _depth(i);
      if (d <= -1 || d > 6.6 || (i == opened && u > 0)) continue;
      final isFront = d.abs() < 0.5;
      final pose = CardPose.at(d, geo);
      _card(
        canvas,
        stock,
        pages[i],
        Rect.fromLTWH(
          pose.left,
          pose.top + u * (70 + 26 * math.max(d, 0)),
          geo.width - LamplightGeo.cardInset * 2,
          // Every page reaches down into the slot, however far back it is.
          math.max(geo.boxRail - pose.top, 0) / pose.scale + 24,
        ),
        scale: pose.scale,
        depth: math.max(d, 0),
        toss: isFront ? m.toss.value : 0,
        slot: 2 + (i % 9),
        alpha: ((6.6 - d) / 0.9).clamp(0.0, 1.0),
      );
    }
    if (u > 0) _opening(canvas, stock, u);
    canvas.restore();
  }

  void _opening(Canvas canvas, PaperStock stock, double u) {
    final i = opened;
    final pose = CardPose.at(i == null ? -1 : _depth(i), geo);
    final rect = Rect.lerp(
      Rect.fromLTWH(
        pose.left,
        pose.top,
        (geo.width - LamplightGeo.cardInset * 2) * pose.scale,
        geo.cardHeight + 24,
      ),
      Rect.fromLTRB(-14, -14, geo.width + 14, geo.height + 14),
      u,
    )!;
    _card(canvas, stock, i == null ? null : pages[i], rect, slot: 11, desk: u);
  }

  void _card(
    Canvas canvas,
    PaperStock stock,
    FiledPage? filed,
    Rect rect, {
    required int slot,
    double scale = 1,
    double depth = 0,
    double toss = 0,
    double desk = 0,
    double alpha = 1,
  }) {
    if (alpha < 1) {
      canvas.saveLayer(
        Rect.fromLTRB(0, rect.top - 20, geo.width, geo.boxRail),
        Paint()..color = const Color(0xFF000000).withValues(alpha: alpha),
      );
    } else {
      canvas.save();
    }
    canvas.translate(rect.left + toss, rect.top);
    if (toss != 0) {
      canvas.translate(rect.width / 2, rect.height);
      canvas.rotate(toss / geo.width * 0.5);
      canvas.translate(-rect.width / 2, -rect.height);
    }
    canvas.scale(scale);
    final origin = Offset(rect.left + toss, rect.top);
    final local = Offset.zero & rect.size;
    final shape = RRect.fromRectAndCorners(
      local,
      topLeft: Radius.circular(9 * (1 - desk)),
      topRight: Radius.circular(9 * (1 - desk)),
    );
    final fadeEdge = 1 - desk;
    canvas.drawRRect(
      shape.shift(const Offset(0, -1)).inflate(1.5),
      Paint()
        ..color = Color.lerp(const Color(0xFF5A4630), const Color(0xFF0E0B0A), m.dark)!.withValues(
          alpha: (0.30 + 0.22 * m.dark) * fadeEdge,
        )
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 6),
    );
    final shade = 1 - depth * ui.lerpDouble(0.018, 0.055, m.dark)!;
    stock.fill(
      canvas,
      m,
      shape,
      slot: slot,
      origin: origin,
      scale: scale,
      shiftX: -rect.left,
      feed: ui.lerpDouble(
        (filed?.page.id ?? 0) * 77.0,
        -m.feed.value * LamplightGeo.line - rect.top,
        desk,
      )!,
      shade: shade,
      paper: Color.lerp(LamplightColors.card, LamplightColors.paper, desk)!,
      night: Color.lerp(LamplightColors.cardNight, LamplightColors.night, desk)!,
    );
    if (fadeEdge > 0) {
      canvas.drawRRect(
        shape.deflate(0.5),
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1
          ..shader = ui.Gradient.linear(Offset.zero, const Offset(0, 60), [
            Color.lerp(
              const Color(0xFFFFFCF4),
              const Color(0xFF7D746C),
              m.dark,
            )!.withValues(alpha: 0.9 * fadeEdge),
            const Color(0x00FFFFFF),
          ]),
      );
    }

    if (filed != null) {
      final textLeft = geo.left - LamplightGeo.cardInset;
      final x = ui.lerpDouble(textLeft, geo.left - rect.left, desk)!;
      if (fadeEdge > 0) {
        for (final right in const [false, true]) {
          Ink.line(
            canvas,
            m,
            right ? filed.words : filed.date,
            startX: right ? null : 20,
            endX: right ? local.width - 20 : null,
            baseline: 27,
            size: 12.6,
            cell: 7.4,
            seed: filed.page.id * 3 + (right ? 1 : 0),
            strength: 0.8 * fadeEdge,
            screen: origin,
            shade: shade,
          );
        }
      }
      Ink.page(
        canvas,
        m,
        filed.set,
        left: x,
        firstBaseline: ui.lerpDouble(
          66,
          geo.baseline - filed.set.cursorRow * LamplightGeo.line - rect.top,
          desk,
        )!,
        top: 40 * fadeEdge,
        bottom: m.railY - rect.top + 20,
        fadeTop: desk > 0 ? ui.lerpDouble(0, geo.top + 30 - rect.top, desk) : null,
        screen: origin,
        zoom: scale,
        shade: shade,
      );
    }
    canvas.restore();
  }

  @override
  bool shouldRepaint(DeckPainter old) => true;
}
