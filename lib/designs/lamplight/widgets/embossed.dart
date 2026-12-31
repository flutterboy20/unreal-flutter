import 'dart:ui' as ui;

import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../machine.dart';
import '../theme.dart';
import 'ink.dart';

/// A shape pressed out of the paper by day, a raised dark key by night.
class EmbossPainter extends CustomPainter {
  EmbossPainter(this.m, {required this.radius, this.press, this.sunk = 0})
    : super(repaint: Listenable.merge([m, press]));

  final LampMachine m;
  final double radius;
  final Animation<double>? press;

  /// 1 draws a groove instead of a bump.
  final double sunk;

  @override
  void paint(Canvas canvas, Size size) {
    final night = m.bodyDark;
    final body = RRect.fromRectAndRadius(Offset.zero & size, Radius.circular(radius));
    // 1 is fully raised, -1 fully pushed in.
    final raise = (1 - 2 * sunk) * (1 - 1.4 * (press?.value ?? 0));
    final light = Color.lerp(LamplightColors.embossLight, LamplightColors.buttonNightTop, night)!;
    final shade = Color.lerp(LamplightColors.embossShade, const Color(0xFF26211F), night)!;
    final (top, foot) = raise >= 0 ? (light, shade) : (shade, light);
    final k = raise.abs();

    if (raise > 0) {
      canvas.drawRRect(
        body.shift(Offset(0, 3 * k)),
        Paint()
          ..color = Color.lerp(const Color(0xFF8E7D63), const Color(0xFF14100F), night)!
              .withValues(alpha: 0.26 * k)
          ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 3.5),
      );
    }
    canvas.drawRRect(body.shift(Offset(0, -1.1 * k)), Paint()..color = top);
    canvas.drawRRect(body.shift(Offset(0, 1.5 * k)), Paint()..color = foot);
    final face = Color.lerp(
      sunk > 0 ? const Color(0xFFDFD4C0) : LamplightColors.paper,
      sunk > 0 ? const Color(0xFF2F2A28) : LamplightColors.buttonNight,
      night,
    )!;
    canvas.drawRRect(body, Paint()..color = face);
    // Soft roll-off along the lower edge.
    canvas.save();
    canvas.clipRRect(body);
    canvas.drawRRect(
      body.inflate(2),
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 5
        ..color = shade.withValues(alpha: 0.30)
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 3),
    );
    canvas.drawRect(
      Rect.fromLTWH(0, 0, size.width, size.height * 0.6),
      Paint()
        ..shader = ui.Gradient.linear(Offset.zero, Offset(0, size.height * 0.6), [
          (raise >= 0 ? face : shade).withValues(alpha: raise >= 0 ? 0.9 : 0.35),
          face.withValues(alpha: 0),
        ]),
    );
    canvas.restore();
  }

  @override
  bool shouldRepaint(EmbossPainter old) => old.radius != radius || old.sunk != sunk || old.m != m;
}

/// Press handling shared by everything stamped into the paper.
class EmbossedTap extends StatefulWidget {
  const EmbossedTap({
    super.key,
    required this.machine,
    required this.size,
    required this.radius,
    required this.onTap,
    required this.label,
    required this.child,
  });

  final LampMachine machine;
  final Size size;
  final double radius;
  final VoidCallback onTap;
  final String label;
  final Widget child;

  @override
  State<EmbossedTap> createState() => _EmbossedTapState();
}

class _EmbossedTapState extends State<EmbossedTap> with SingleTickerProviderStateMixin {
  late final _press = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 70),
    reverseDuration: const Duration(milliseconds: 220),
  );

  @override
  void dispose() {
    _press.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Semantics(
    button: true,
    label: widget.label,
    excludeSemantics: true,
    onTap: widget.onTap,
    child: GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTapDown: (_) => _press.forward(),
      onTapUp: (_) => _press.reverse(),
      onTapCancel: _press.reverse,
      onTap: () {
        HapticFeedback.lightImpact();
        widget.onTap();
      },
      child: CustomPaint(
        size: widget.size,
        painter: EmbossPainter(widget.machine, radius: widget.radius, press: _press),
        child: SizedBox.fromSize(
          size: widget.size,
          child: AnimatedBuilder(
            animation: _press,
            builder: (_, child) =>
                Transform.translate(offset: Offset(0, 1.2 * _press.value), child: child),
            child: Center(child: widget.child),
          ),
        ),
      ),
    ),
  );
}

/// "Next", "Begin", "New page": typed label on an embossed pill.
class PaperButton extends StatelessWidget {
  const PaperButton({
    super.key,
    required this.machine,
    required this.label,
    required this.onTap,
  });

  final LampMachine machine;
  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => EmbossedTap(
    machine: machine,
    size: LamplightGeo.buttonSize,
    radius: 24,
    onTap: onTap,
    label: label,
    child: CustomPaint(
      size: const Size(110, 20),
      painter: _LabelPainter(machine, label),
    ),
  );
}

class _LabelPainter extends CustomPainter {
  _LabelPainter(this.m, this.text) : super(repaint: m);

  final LampMachine m;
  final String text;

  @override
  void paint(Canvas canvas, Size size) => Ink.line(
    canvas,
    m,
    text,
    centerX: size.width / 2,
    baseline: size.height / 2 + 4.6,
    size: 15,
    cell: 9,
    seed: 40,
    strength: 1.15,
    // The label lights itself from the button face, not from the beam.
    screen: const Offset(0, 4000),
  );

  @override
  bool shouldRepaint(_LabelPainter old) => old.text != text || old.m != m;
}

/// The dark / light toggle: a capsule sliding in a groove.
class LampSwitch extends StatelessWidget {
  const LampSwitch({super.key, required this.machine, required this.on, required this.onTap});

  final LampMachine machine;
  final bool on;
  final VoidCallback onTap;

  static const _size = Size(66, 36);

  @override
  Widget build(BuildContext context) {
    return Semantics(
      toggled: on,
      label: 'Dark mode',
      onTap: onTap,
      excludeSemantics: true,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: () {
          HapticFeedback.selectionClick();
          onTap();
        },
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 6),
          child: CustomPaint(
            size: _size,
            painter: EmbossPainter(machine, radius: 18, sunk: 1),
            child: SizedBox.fromSize(
              size: _size,
              child: AnimatedAlign(
                duration: const Duration(milliseconds: 340),
                curve: const Cubic(0.3, 1.35, 0.5, 1),
                alignment: on ? Alignment.centerRight : Alignment.centerLeft,
                child: Padding(
                  padding: const EdgeInsets.all(3.5),
                  child: _Knob(machine: machine, on: on),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _Knob extends StatelessWidget {
  const _Knob({required this.machine, required this.on});

  final LampMachine machine;
  final bool on;

  @override
  Widget build(BuildContext context) => AnimatedBuilder(
    animation: machine,
    builder: (_, child) {
      final night = machine.bodyDark;
      final glow = machine.glow;
      return Container(
        width: 36,
        height: 29,
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(14.5),
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [
              Color.lerp(LamplightColors.capsuleTop, const Color(0xFFF6E3BF), night)!,
              Color.lerp(LamplightColors.capsule, const Color(0xFFE3C48F), night)!,
              Color.lerp(const Color(0xFFCFC4B8), const Color(0xFFB9945C), night)!,
            ],
            stops: const [0, 0.55, 1],
          ),
          boxShadow: [
            BoxShadow(
              color: const Color(0xFF3B2C1C).withValues(alpha: 0.34),
              blurRadius: 4,
              offset: const Offset(0, 2),
            ),
            if (glow > 0.01)
              BoxShadow(
                color: LamplightColors.core.withValues(alpha: 0.34 * glow),
                blurRadius: 14,
              ),
          ],
        ),
        child: child,
      );
    },
    child: AnimatedSwitcher(
      duration: const Duration(milliseconds: 260),
      transitionBuilder: (child, a) => RotationTransition(
        turns: Tween(begin: -0.18, end: 0.0).animate(a),
        child: FadeTransition(opacity: a, child: child),
      ),
      child: Icon(
        on ? LucideIcons.moon : LucideIcons.sun,
        key: ValueKey(on),
        size: 16,
        color: const Color(0xFF4A3A28),
      ),
    ),
  );
}
