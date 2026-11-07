import 'dart:math' as math;
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flutter/widgets.dart';
import 'package:google_fonts/google_fonts.dart';

import '../theme.dart';

/// White digits 0-9 baked side by side into one image, shared by the globe and
/// the floating background digits, drawn per digit with drawRawAtlas.
/// Rebakes once Inter has loaded, so nothing keeps fallback glyphs.
class DigitAtlas extends ValueNotifier<ui.Image?> {
  DigitAtlas() : super(null) {
    value = _build();
    GoogleFonts.pendingFonts().then((_) {
      if (_disposed) return;
      final old = value;
      value = _build();
      old?.dispose();
    });
  }

  static const cellW = 32.0;
  static const cellH = 50.0;

  /// Visual height of a digit inside a cell (Inter cap height at 40 px).
  static const glyphH = 29.0;

  bool _disposed = false;

  /// Writes the source rect of [digit] into slot [i] of [rects].
  static void writeRect(Float32List rects, int i, int digit) {
    rects
      ..[i * 4] = digit * cellW
      ..[i * 4 + 1] = 0
      ..[i * 4 + 2] = (digit + 1) * cellW
      ..[i * 4 + 3] = cellH;
  }

  /// Writes a transform drawing a digit [glyph] px tall, centred on [at],
  /// rotated by [angle], into slot [i] of [xform].
  static void writeXform(Float32List xform, int i, Offset at, double glyph, [double angle = 0]) {
    final s = glyph / glyphH;
    final scos = angle == 0 ? s : s * math.cos(angle);
    final ssin = angle == 0 ? 0.0 : s * math.sin(angle);
    const hw = cellW / 2, hh = cellH / 2;
    xform
      ..[i * 4] = scos
      ..[i * 4 + 1] = ssin
      ..[i * 4 + 2] = at.dx - scos * hw + ssin * hh
      ..[i * 4 + 3] = at.dy - ssin * hw - scos * hh;
  }

  static ui.Image _build() {
    final recorder = ui.PictureRecorder();
    final canvas = Canvas(recorder);
    final style = DigitOrbText.sphereDigit;
    for (var i = 0; i < 10; i++) {
      final tp = TextPainter(
        text: TextSpan(text: '$i', style: style),
        textDirection: TextDirection.ltr,
      )..layout();
      tp.paint(canvas, Offset(i * cellW + (cellW - tp.width) / 2, (cellH - tp.height) / 2));
      tp.dispose();
    }
    return recorder.endRecording().toImageSync((cellW * 10).toInt(), cellH.toInt());
  }

  @override
  void dispose() {
    _disposed = true;
    value?.dispose();
    super.dispose();
  }
}
