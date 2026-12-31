import 'dart:ui' as ui;

import 'package:flutter/gestures.dart';
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';

import '../machine.dart';
import '../motion.dart';
import '../theme.dart';

/// The rail and the capsule riding on it: hammer, status lights, lamp.
class CarriagePainter extends CustomPainter {
  CarriagePainter(this.m, this.busy, this.hold)
    : super(repaint: Listenable.merge([m, busy, hold]));

  final LampMachine m;

  /// Lights the first LED orange while typing.
  final ValueNotifier<bool> busy;

  /// Long-press progress: warms up the lamp LED before the lamp switches.
  final Animation<double> hold;

  static const _railDay = [
    Color(0xFF2C2D2F), Color(0xFF46494C), Color(0xFF9CA0A5), Color(0xFF777B7F), //
    Color(0xFF54585C), Color(0xFF34353A), Color(0xFF1B1B1F),
  ];
  static const _railNight = [
    Color(0xFF191918), Color(0xFF1F1F1F), Color(0xFF323535), Color(0xFF272929), //
    Color(0xFF202222), Color(0xFF191B1B), Color(0xFF151513),
  ];
  static const _railStops = [0.0, 0.12, 0.27, 0.42, 0.56, 0.74, 1.0];

  Color _mix(Color a, Color b) => Color.lerp(a, b, m.bodyDark)!;

  @override
  void paint(Canvas canvas, Size size) {
    final y = m.railY;
    _rail(canvas, size.width, y);
    canvas.save();
    canvas.translate(m.carriage.value, y);
    final s = 1 - 0.05 * m.press.value;
    canvas.scale(s, s);
    _hammer(canvas);
    _capsule(canvas);
    canvas.restore();
  }

  void _rail(Canvas canvas, double width, double y) {
    const h = LamplightGeo.railHeight;
    final rect = Rect.fromLTRB(0, y - h / 2, width, y + h / 2);
    canvas.drawRect(
      rect.translate(0, 4),
      Paint()
        ..color = Color.lerp(const Color(0x66473A2A), const Color(0x55100D0C), m.bodyDark)!
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 3.5),
    );
    canvas.drawRect(
      rect,
      Paint()
        ..shader = ui.Gradient.linear(
          rect.topCenter,
          rect.bottomCenter,
          [for (var i = 0; i < _railDay.length; i++) _mix(_railDay[i], _railNight[i])],
          _railStops,
        ),
    );
    for (final x in [3.0, width - 18]) {
      final cap = RRect.fromRectAndRadius(
        Rect.fromLTWH(x, y - 13.5, 15, 27),
        const Radius.circular(2.5),
      );
      canvas.drawRRect(
        cap,
        Paint()
          ..shader = ui.Gradient.linear(
            Offset(x, y - 13.5),
            Offset(x, y + 13.5),
            [
              _mix(const Color(0xFF2B2B2D), const Color(0xFF191918)),
              _mix(const Color(0xFF45464A), const Color(0xFF242525)),
              _mix(const Color(0xFF38393C), const Color(0xFF1E1E1E)),
              _mix(const Color(0xFF141415), const Color(0xFF111110)),
            ],
            const [0, 0.25, 0.6, 1],
          ),
      );
    }
  }

  /// Local origin is the capsule center.
  void _hammer(Canvas canvas) {
    final top = -LamplightGeo.capsuleSize.height / 2;
    final up = m.hammer * (m.hammer > 0 ? 16.5 : 5);
    final headTop = top - 27.5 - up;
    final night = m.bodyDark;
    final stemWidth = ui.lerpDouble(7, 4.4, night)!;
    canvas.drawRect(
      Rect.fromLTRB(-stemWidth / 2, headTop + 6, stemWidth / 2, top + 4),
      Paint()
        ..shader = ui.Gradient.linear(
          Offset(-stemWidth / 2, 0),
          Offset(stemWidth / 2, 0),
          [
            _mix(const Color(0xCCB4B3AF), const Color(0xFF232424)),
            _mix(const Color(0xCCE6E3DD), const Color(0xFF2A2B2B)),
            _mix(const Color(0xCCA9A8A5), const Color(0xFF1B1C1C)),
          ],
          const [0, 0.45, 1],
        ),
    );
    final head = Rect.fromLTWH(-9.6, headTop, 19.2, 8);
    canvas.drawRect(
      head.translate(1.5, 2.5),
      Paint()
        ..color = const Color(0xFF3A2E20).withValues(alpha: 0.28 * (1 - night))
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 2),
    );
    canvas.drawRect(
      head,
      Paint()
        ..shader = ui.Gradient.linear(head.topCenter, head.bottomCenter, [
          _mix(const Color(0xFF34353B), const Color(0xFF1E2020)),
          _mix(const Color(0xFF34353B), const Color(0xFF1E2020)),
          _mix(const Color(0xFF8D8F96), const Color(0xFF242626)),
          _mix(const Color(0xFF77797F), const Color(0xFF1E2020)),
          _mix(const Color(0xFF1C1D21), const Color(0xFF191A1A)),
          _mix(const Color(0xFF1C1D21), const Color(0xFF191A1A)),
        ], const [0, 0.2, 0.32, 0.62, 0.72, 1]),
    );
  }

  void _capsule(Canvas canvas) {
    const size = LamplightGeo.capsuleSize;
    final rect = Rect.fromCenter(center: Offset.zero, width: size.width, height: size.height);
    final body = RRect.fromRectAndRadius(rect, const Radius.circular(21));
    final night = m.bodyDark;
    canvas.drawRRect(
      body.shift(const Offset(3, 9)),
      Paint()
        ..color = Color.lerp(const Color(0x664E3F2D), const Color(0x4D0E0B0A), night)!
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 8),
    );
    canvas.drawRRect(
      body.shift(const Offset(0, 2)),
      Paint()
        ..color = Color.lerp(const Color(0x59503F2C), const Color(0x59100D0C), night)!
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 2),
    );
    canvas.drawRRect(
      body,
      Paint()
        ..shader = ui.Gradient.linear(
          rect.topCenter,
          rect.bottomCenter,
          [
            _mix(LamplightColors.capsule, LamplightColors.capsuleNight),
            _mix(LamplightColors.capsuleTop, LamplightColors.capsuleNightTop),
            _mix(LamplightColors.capsule, LamplightColors.capsuleNight),
            _mix(LamplightColors.capsule, LamplightColors.capsuleNight),
            _mix(LamplightColors.capsuleFoot, LamplightColors.capsuleNightFoot),
          ],
          const [0, 0.14, 0.3, 0.8, 1],
        ),
    );
    // Rounded sides fall away from the light.
    canvas.drawRRect(
      body,
      Paint()
        ..shader = ui.Gradient.linear(
          rect.centerLeft,
          rect.centerRight,
          [
            const Color(0xFF6E5F50).withValues(alpha: 0.26 * (1 - night * 0.4)),
            const Color(0x00000000),
            const Color(0x00000000),
            const Color(0xFF6E5F50).withValues(alpha: 0.30 * (1 - night * 0.4)),
          ],
          const [0, 0.09, 0.9, 1],
        ),
    );
    if (m.glow > 0.01) {
      // Lamp light catching the upper lip of the body.
      canvas.drawRRect(
        body.deflate(0.5),
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1
          ..shader = ui.Gradient.radial(
            rect.topCenter,
            44,
            [
              LamplightColors.core.withValues(alpha: 0.75 * m.glow),
              LamplightColors.core.withValues(alpha: 0),
            ],
          ),
      );
    }

    // Slot the hammer comes out of. It glows with the lamp.
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromLTWH(-10.5, rect.top - 0.4, 21, 2.8),
        const Radius.circular(1),
      ),
      Paint()
        ..color = Color.lerp(const Color(0xFF241812), const Color(0xFFEBD3AC), m.glow)!,
    );

    final left = rect.left + 15;
    _led(canvas, left, busy.value ? LamplightColors.ledBusy : LamplightColors.ledReady, 1);
    final warm = m.lampOn ? (m.glow > 0 ? m.glow : m.dark * 0.6) : hold.value;
    _led(
      canvas,
      left + 11.6,
      Color.lerp(LamplightColors.ledOff, LamplightColors.ledLamp, warm)!,
      warm,
    );
    final off = _mix(LamplightColors.ledBellOff, LamplightColors.ledBellOffNight);
    _led(canvas, left + 23.2, Color.lerp(off, LamplightColors.ledBell, m.bell)!, m.bell);
  }

  void _led(Canvas canvas, double x, Color color, double lit) {
    final c = Offset(x, 0);
    if (lit > 0.05) {
      canvas.drawCircle(
        c,
        5.5,
        Paint()
          ..color = color.withValues(alpha: (0.16 + 0.24 * m.bodyDark) * lit)
          ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 2.5),
      );
    }
    canvas.drawCircle(
      c,
      3.4,
      Paint()..color = _mix(const Color(0x40907F70), const Color(0x33000000)),
    );
    canvas.drawCircle(c, 2.8, Paint()..color = color);
    canvas.drawCircle(
      c.translate(-0.8, -0.9),
      0.9,
      Paint()..color = const Color(0xFFFFFFFF).withValues(alpha: 0.12 + 0.3 * lit),
    );
  }

  @override
  bool shouldRepaint(CarriagePainter old) => old.m != m;
}

/// Invisible touch area over the capsule. Hold to switch the lamp, drag to
/// slide the carriage. One finger can do both in a row.
class CapsuleHandle extends StatelessWidget {
  const CapsuleHandle({
    super.key,
    this.capsuleKey,
    required this.machine,
    required this.hold,
    required this.onLamp,
    required this.onDragStart,
    required this.onDrag,
    required this.onDragEnd,
  });

  /// Marks the capsule itself; this widget fills the screen.
  final Key? capsuleKey;
  final LampMachine machine;
  final AnimationController hold;
  final VoidCallback onLamp;
  final VoidCallback onDragStart;
  final ValueChanged<double> onDrag;
  final ValueChanged<double> onDragEnd;

  void _press(bool down) {
    machine.press.target = down ? 1 : 0;
    machine.wake();
    if (down) {
      hold.forward(from: 0);
    } else {
      hold.reverse();
    }
  }

  @override
  Widget build(BuildContext context) {
    const size = Size(131, 68);
    return Align(
      alignment: Alignment.topLeft,
      child: AnimatedBuilder(
        animation: machine,
        builder: (_, child) => Transform.translate(
          offset: Offset(
            machine.carriage.value - size.width / 2,
            machine.railY - size.height / 2 - 4,
          ),
          child: child,
        ),
        child: Semantics(
          button: true,
          label: 'Lamp',
          hint: 'Hold to switch dark mode, drag to move the light',
          onLongPress: onLamp,
          child: Listener(
            onPointerDown: (_) => _press(true),
            onPointerUp: (_) => _press(false),
            onPointerCancel: (_) => _press(false),
            child: RawGestureDetector(
              behavior: HitTestBehavior.opaque,
              gestures: {
                LongPressGestureRecognizer:
                    GestureRecognizerFactoryWithHandlers<LongPressGestureRecognizer>(
                      () => LongPressGestureRecognizer(duration: LamplightMotion.hold),
                      (r) {
                        var last = 0.0;
                        r
                          ..onLongPressStart = (_) {
                            last = 0;
                            HapticFeedback.mediumImpact();
                            onLamp();
                            onDragStart();
                          }
                          ..onLongPressMoveUpdate = (d) {
                            onDrag(d.offsetFromOrigin.dx - last);
                            last = d.offsetFromOrigin.dx;
                          }
                          ..onLongPressEnd = (d) {
                            onDragEnd(d.velocity.pixelsPerSecond.dx);
                          };
                      },
                    ),
                HorizontalDragGestureRecognizer:
                    GestureRecognizerFactoryWithHandlers<HorizontalDragGestureRecognizer>(
                      HorizontalDragGestureRecognizer.new,
                      (r) => r
                        ..onStart = (_) {
                          hold.reverse();
                          onDragStart();
                        }
                        ..onUpdate = (d) {
                          onDrag(d.delta.dx);
                        }
                        ..onEnd = (d) {
                          onDragEnd(d.velocity.pixelsPerSecond.dx);
                        }
                        ..onCancel = () {},
                    ),
              },
              child: SizedBox.fromSize(key: capsuleKey, size: size),
            ),
          ),
        ),
      ),
    );
  }
}
