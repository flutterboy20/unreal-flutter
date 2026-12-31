import 'dart:math' as math;
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flutter/widgets.dart';

import '../machine.dart';
import '../theme.dart';

/// Loads the lamp shader and draws the speck tile once, then hands out paper.
class PaperStock {
  PaperStock._(this._program, this._specks, this._scale);

  static Future<PaperStock> load(double scale) async => PaperStock._(
    await ui.FragmentProgram.fromAsset('shaders/lamplight/lamp.frag'),
    _drawSpecks(scale),
    scale,
  );

  static const _tile = Size(393, 420);

  final ui.FragmentProgram _program;
  final ui.Image _specks;
  final double _scale;
  final _shaders = <ui.FragmentShader>[];

  /// Fills [rect] with paper. [origin] is where local (0, 0) sits on screen,
  /// so a moving sheet is still lit from the right place. [slot] keeps one
  /// shader per sheet drawn in the same frame.
  void fill(
    Canvas canvas,
    LampMachine m,
    RRect rect, {
    int slot = 0,
    Offset origin = Offset.zero,
    double scale = 1,
    double shiftX = 0,
    double feed = 0,
    double shade = 1,
    Color paper = LamplightColors.paper,
    Color night = LamplightColors.night,
  }) {
    while (_shaders.length <= slot) {
      _shaders.add(_program.fragmentShader());
    }
    final lamp = (m.lamp - origin) / scale;
    const core = LamplightColors.core;
    final values = [
      lamp.dx, lamp.dy, m.tilt.value, m.glow, m.dark, feed, //
      paper.r, paper.g, paper.b,
      night.r, night.g, night.b,
      core.r, core.g, core.b,
      shade,
    ];
    final shader = _shaders[slot];
    for (var i = 0; i < values.length; i++) {
      shader.setFloat(i, values[i]);
    }
    canvas.drawRRect(rect, Paint()..shader = shader);

    final matrix = Float64List(16)
      ..[0] = 1 / _scale
      ..[5] = 1 / _scale
      ..[10] = 1
      ..[15] = 1
      ..[12] = shiftX
      ..[13] = feed % _tile.height;
    canvas.drawRRect(
      rect,
      Paint()
        ..filterQuality = FilterQuality.low
        ..shader = ImageShader(
          _specks,
          TileMode.repeated,
          TileMode.repeated,
          matrix,
        ),
    );
  }

  static ui.Image _drawSpecks(double scale) {
    final rnd = math.Random(11);
    final recorder = ui.PictureRecorder();
    final canvas = Canvas(recorder)..scale(scale);
    final w = _tile.width, h = _tile.height;
    Offset spot() => Offset(6 + rnd.nextDouble() * (w - 12), 6 + rnd.nextDouble() * (h - 12));
    final p = Paint();
    // Pale flecks and short fibers in the pulp.
    for (var i = 0; i < 60; i++) {
      p.color = const Color(0xFFFFFBF0).withValues(alpha: 0.03 + rnd.nextDouble() * 0.06);
      canvas.drawCircle(spot(), 0.5 + rnd.nextDouble() * 0.9, p);
    }
    final fiber = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 0.6
      ..strokeCap = StrokeCap.round;
    for (var i = 0; i < 16; i++) {
      final a = spot();
      final d = Offset.fromDirection(rnd.nextDouble() * math.pi * 2, 4 + rnd.nextDouble() * 6);
      fiber.color = const Color(0xFF6B5A44).withValues(alpha: 0.05 + rnd.nextDouble() * 0.06);
      canvas.drawPath(
        Path()
          ..moveTo(a.dx, a.dy)
          ..quadraticBezierTo(
            a.dx + d.dx * 0.5 - d.dy * 0.25,
            a.dy + d.dy * 0.5 + d.dx * 0.25,
            a.dx + d.dx,
            a.dy + d.dy,
          ),
        fiber,
      );
    }
    // Fine dust, then a few dark chips.
    for (var i = 0; i < 80; i++) {
      p.color = const Color(0xFF55452F).withValues(alpha: 0.10 + rnd.nextDouble() * 0.28);
      canvas.drawCircle(spot(), 0.4 + rnd.nextDouble() * 0.5, p);
    }
    for (var i = 0; i < 6; i++) {
      final c = spot();
      p.color = const Color(0xFF3A3026).withValues(alpha: 0.45 + rnd.nextDouble() * 0.25);
      canvas
        ..save()
        ..translate(c.dx, c.dy)
        ..rotate(rnd.nextDouble() * 3)
        ..drawOval(
          Rect.fromCenter(center: Offset.zero, width: 2.6, height: 1.5 + rnd.nextDouble()),
          p,
        )
        ..restore();
    }
    return recorder.endRecording().toImageSync(
      (w * scale).round(),
      (h * scale).round(),
    );
  }

  void dispose() {
    for (final s in _shaders) {
      s.dispose();
    }
    _specks.dispose();
  }
}

/// The sheet in the machine: full bleed, moving with every line feed. When it
/// is pulled up, its lower edge leaves the rail and shows a fresh sheet.
class PaperPainter extends CustomPainter {
  PaperPainter(this.machine, this.stock) : super(repaint: machine);

  final LampMachine machine;
  final PaperStock? stock;

  @override
  void paint(Canvas canvas, Size size) {
    final stock = this.stock;
    final all = RRect.fromRectAndRadius(Offset.zero & size, Radius.zero);
    if (stock == null) {
      canvas.drawRRect(
        all,
        Paint()
          ..color = Color.lerp(LamplightColors.paper, LamplightColors.night, machine.dark)!,
      );
      return;
    }
    final m = machine;
    final pull = math.min(m.pull.value, 0.0);
    final roll = -m.feed.value * LamplightGeo.line + m.scroll.value + pull;
    if (pull > -0.5) {
      stock.fill(canvas, m, all, feed: roll);
      return;
    }
    // Fresh sheet below, pulled sheet above.
    stock.fill(canvas, m, all);
    final edge = m.railY + pull;
    if (edge < -20) return;
    final lift = (-pull / 60).clamp(0.0, 1.0);
    canvas.drawRect(
      Rect.fromLTRB(-20, edge - 6, size.width + 20, edge + 3 + 7 * lift),
      Paint()
        ..color = const Color(0xFF2B2016).withValues(alpha: 0.34 * lift)
        ..maskFilter = MaskFilter.blur(BlurStyle.normal, 3 + 4 * lift),
    );
    stock.fill(
      canvas,
      m,
      RRect.fromLTRBR(0, -20, size.width, edge, Radius.zero),
      slot: 1,
      feed: roll,
    );
    canvas.drawRect(
      Rect.fromLTRB(0, edge - 1, size.width, edge),
      Paint()
        ..color = Color.lerp(
          LamplightColors.embossLight,
          LamplightColors.buttonNightTop,
          m.dark,
        )!.withValues(alpha: lift),
    );
  }

  @override
  bool shouldRepaint(PaperPainter old) => old.stock != stock || old.machine != machine;
}
