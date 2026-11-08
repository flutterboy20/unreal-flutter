import 'package:flutter/widgets.dart';

import '../data.dart';

/// Vector glyphs for the three habits, drawn in a unit box of [-1, 1].
abstract final class HabitGlyphs {
  static final Path _heart = Path()
    ..moveTo(0, 0.92)
    ..cubicTo(-1.15, 0.12, -1.08, -0.86, -0.46, -0.86)
    ..cubicTo(-0.16, -0.86, 0, -0.62, 0, -0.46)
    ..cubicTo(0, -0.62, 0.16, -0.86, 0.46, -0.86)
    ..cubicTo(1.08, -0.86, 1.15, 0.12, 0, 0.92)
    ..close();

  static final Path _check = Path()
    ..moveTo(-0.78, 0.02)
    ..lineTo(-0.26, 0.56)
    ..lineTo(0.82, -0.62);

  static final Path _dumbbell = Path()
    ..addRect(const Rect.fromLTRB(-0.62, -0.09, 0.62, 0.09))
    ..addRRect(RRect.fromLTRBR(-0.66, -0.46, -0.42, 0.46, const Radius.circular(0.08)))
    ..addRRect(RRect.fromLTRBR(0.42, -0.46, 0.66, 0.46, const Radius.circular(0.08)))
    ..addRRect(RRect.fromLTRBR(-0.92, -0.28, -0.72, 0.28, const Radius.circular(0.07)))
    ..addRRect(RRect.fromLTRBR(0.72, -0.28, 0.92, 0.28, const Radius.circular(0.07)));

  static final _fill = Paint()..isAntiAlias = true;
  static final _stroke = Paint()
    ..style = PaintingStyle.stroke
    ..strokeCap = StrokeCap.round
    ..strokeJoin = StrokeJoin.round
    ..strokeWidth = 0.34;

  /// Paints [habit] centred on [center], [size] wide, rotated by [rotation].
  static void paint(
    Canvas canvas,
    Habit habit,
    Offset center,
    double size,
    Color color, {
    double rotation = 0,
  }) {
    if (color.a == 0 || size <= 0) return;
    canvas
      ..save()
      ..translate(center.dx, center.dy)
      ..rotate(rotation)
      ..scale(size / 2);
    switch (habit) {
      case Habit.walk:
        canvas.drawPath(_heart, _fill..color = color);
      case Habit.advent:
        canvas.drawPath(_check, _stroke..color = color);
      case Habit.gym:
        canvas.drawPath(_dumbbell, _fill..color = color);
    }
    canvas.restore();
  }
}

/// A glyph as a widget, for chips.
class HabitGlyph extends StatelessWidget {
  const HabitGlyph(this.habit, {super.key, required this.color, this.size = 14});

  final Habit habit;
  final Color color;
  final double size;

  @override
  Widget build(BuildContext context) => CustomPaint(
    size: Size.square(size),
    painter: _GlyphPainter(habit, color),
  );
}

class _GlyphPainter extends CustomPainter {
  _GlyphPainter(this.habit, this.color);

  final Habit habit;
  final Color color;

  @override
  void paint(Canvas canvas, Size size) => HabitGlyphs.paint(
    canvas,
    habit,
    size.center(Offset.zero),
    size.shortestSide,
    color,
  );

  @override
  bool shouldRepaint(_GlyphPainter old) =>
      old.habit != habit || old.color != color;
}
