import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter/painting.dart';

import '../machine.dart';
import '../model/typeset.dart';
import '../theme.dart';

/// Prints typewriter letters: one glyph per fixed cell, each with its own ink
/// density and a hair of misalignment. By night every letter picks dark or
/// pale ink from the light falling on it.
abstract final class Ink {
  static final _glyphs = <int, _Glyph>{};

  /// Repeatable noise, 0..1.
  static double noise(int seed) {
    var x = (seed * 374761393 + 668265263) & 0x7FFFFFFF;
    x = ((x ^ (x >> 13)) * 1274126177) & 0x7FFFFFFF;
    return ((x ^ (x >> 16)) & 0xFFFF) / 0xFFFF;
  }

  static const _day = 0, _pale = 1, _lit = 2;
  static const _inks = [LamplightColors.ink, LamplightColors.inkPale, LamplightColors.inkLit];

  static _Glyph _glyph(int code, double size, int alpha, int ink) {
    final key = (((code * 512 + (size * 4).round()) * 16) + alpha) * 4 + ink;
    return _glyphs[key] ??= _Glyph(
      code,
      size,
      _inks[ink].withValues(alpha: (alpha + 1) / 16),
    );
  }

  /// One letter, centered on [x] with its baseline at [y].
  static void letter(
    Canvas canvas,
    LampMachine m,
    int code,
    double x,
    double y, {
    required int seed,
    double size = 18,
    double strength = 1,
    Offset screen = Offset.zero,
    double zoom = 1,
    double shade = 1,
    double flipAt = 108,
  }) {
    if (code == 32 || strength <= 0.02) return;
    var density = 0.52 + 0.44 * noise(seed);
    var ink = _day;
    final dark = m.dark;
    if (dark > 0.01) {
      final light = m.lightAt(Offset(x, y - size * 0.3) * zoom + screen);
      // Red channel of the paper here, which is enough to judge contrast.
      final room = 237 + (61 - 237) * dark;
      final b = (room + (238 - room) * light) * shade;
      // Pale and dark ink read equally well on a paper of about 108. Letters
      // flip there by default, and carry full ink where contrast is lowest.
      final off = b - flipAt;
      if (off < 0) {
        ink = _pale;
      } else if (dark > 0.5) {
        ink = _lit;
      }
      final floor = 0.62 + 0.36 * (1 - (off.abs() / 60).clamp(0.0, 1.0));
      density += (math.max(density, floor) - density) * dark;
    }
    final alpha = (density * strength * 16).round().clamp(1, 16) - 1;
    final g = _glyph(code, size, alpha, ink);
    final dx = (noise(seed * 7 + 3) - 0.5) * 0.7;
    final dy = (noise(seed * 13 + 5) - 0.5) * 0.9;
    final at = Offset(x - g.width / 2 + dx, y - g.baseline + dy);
    canvas.drawParagraph(g.paragraph, at);
    // Heavily inked letters bleed a little, like a double strike.
    if (noise(seed * 31 + 11) > 0.84) {
      canvas.drawParagraph(g.paragraph, at + const Offset(0.35, 0));
    }
  }

  /// A single line, laid out in cells of [cell] and centered on [centerX],
  /// or starting at [startX]. Letters at or past [upTo] are left out, and
  /// letters before [from] too, which is what retyping a heading needs.
  static void line(
    Canvas canvas,
    LampMachine m,
    String text, {
    required double baseline,
    required double size,
    required double cell,
    double? centerX,
    double? startX,
    double? endX,
    int seed = 0,
    int from = 0,
    int? upTo,
    double strength = 1,
    Offset screen = Offset.zero,
    double shade = 1,
  }) {
    final width = text.length * cell;
    final x0 = startX ?? (endX != null ? endX - width : centerX! - width / 2);
    for (var i = from; i < math.min(upTo ?? text.length, text.length); i++) {
      letter(
        canvas,
        m,
        text.codeUnitAt(i),
        x0 + (i + 0.5) * cell,
        baseline,
        // Captions sit at the edge of the beam: a late flip keeps them one ink.
        flipAt: 128,
        seed: seed * 101 + i,
        size: size,
        strength: strength,
        screen: screen,
        shade: shade,
      );
    }
  }

  /// A typeset page. Only lines whose baseline falls in [top]..[bottom] are
  /// drawn, so long pages cost the same as short ones.
  static void page(
    Canvas canvas,
    LampMachine m,
    Typeset set, {
    required double left,
    required double firstBaseline,
    required double top,
    required double bottom,
    double? fadeTop,
    bool hideLast = false,
    double strength = 1,
    Offset screen = Offset.zero,
    double zoom = 1,
    double shade = 1,
  }) {
    const line = LamplightGeo.line;
    final first = math.max(0, ((top - firstBaseline) / line).floor());
    final last = math.min(set.lines - 1, ((bottom - firstBaseline) / line).ceil());
    for (var row = first; row <= last; row++) {
      final y = firstBaseline + row * line;
      final fade = fadeTop == null ? 1.0 : ((y - fadeTop) / 34).clamp(0.0, 1.0);
      if (fade <= 0) continue;
      for (var i = set.starts[row]; i < set.ends[row]; i++) {
        if (hideLast && i == set.text.length - 1) continue;
        letter(
          canvas,
          m,
          set.text.codeUnitAt(i),
          left + (i - set.starts[row] + 0.5) * LamplightGeo.cell,
          y,
          seed: i + 17,
          strength: strength * fade,
          screen: screen,
          zoom: zoom,
          shade: shade,
        );
      }
    }
  }
}

class _Glyph {
  factory _Glyph(int code, double size, Color color) {
    final builder =
        ui.ParagraphBuilder(
            ui.ParagraphStyle(
              textDirection: TextDirection.ltr,
              fontFamily: LamplightText.typeFamily,
              fontSize: size,
            ),
          )
          ..pushStyle(
            ui.TextStyle(
              color: color,
              fontFamily: LamplightText.typeFamily,
              fontSize: size,
            ),
          )
          ..addText(String.fromCharCode(code));
    final p = builder.build()..layout(const ui.ParagraphConstraints(width: 200));
    return _Glyph._(p, p.maxIntrinsicWidth, p.alphabeticBaseline);
  }

  _Glyph._(this.paragraph, this.width, this.baseline);

  final ui.Paragraph paragraph;
  final double width;
  final double baseline;
}
