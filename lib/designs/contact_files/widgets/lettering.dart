import 'package:flutter/widgets.dart';

/// Laid-out text for the painters, so nothing is measured twice.
class Lettering {
  Lettering() {
    PaintingBinding.instance.systemFonts.addListener(_clear);
  }

  final _cache = <(String, TextStyle, Color, double, TextAlign), TextPainter>{};

  TextPainter call(
    String text,
    TextStyle style,
    Color color, {
    double width = double.infinity,
    TextAlign align = TextAlign.left,
  }) => _cache[(text, style, color, width, align)] ??= TextPainter(
    text: TextSpan(
      text: text,
      style: style.copyWith(color: color),
    ),
    textDirection: TextDirection.ltr,
    textAlign: align,
  )..layout(minWidth: width.isFinite ? width : 0, maxWidth: width);

  /// A font that arrived late changes every measurement.
  void _clear() {
    for (final painter in _cache.values) {
      painter.dispose();
    }
    _cache.clear();
  }

  void dispose() {
    PaintingBinding.instance.systemFonts.removeListener(_clear);
    _clear();
  }
}
