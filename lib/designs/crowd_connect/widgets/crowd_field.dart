import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter/scheduler.dart';
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';

import '../motion.dart';
import 'crowd_sim.dart';

/// The spinning cylinder of avatars that folds into a dotted QR code as
/// [morph] runs 0 → 1. Drag sideways to spin it; it coasts back to idle speed.
class CrowdField extends StatefulWidget {
  const CrowdField({super.key, required this.morph});

  final AnimationController morph;

  @override
  State<CrowdField> createState() => _CrowdFieldState();
}

class _CrowdFieldState extends State<CrowdField> with TickerProviderStateMixin {
  final _sim = CrowdSim();
  final _frame = ValueNotifier(0);
  late final Ticker _ticker = createTicker(_tick);
  late final _pulse = AnimationController(vsync: this, duration: CrowdConnectMotion.pulse);
  final _rnd = math.Random(3);

  List<ui.Image>? _peeps;
  Size _size = Size.zero;
  bool _dragging = false;
  double _spin = 0, _spinVel = CrowdConnectMotion.spin, _dragVel = 0;
  Duration? _lastMove;
  double _t = 0, _lastT = 0, _nextPop = 1.0, _popStart = -10, _formedAt = -1, _loadedAt = -1;
  bool _still = false;

  @override
  void initState() {
    super.initState();
    widget.morph.addStatusListener(_onMorph);
    _ticker.start();
    _loadPeeps();
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _still = MediaQuery.disableAnimationsOf(context);
  }

  void _onMorph(AnimationStatus status) {
    if (status == AnimationStatus.completed) {
      HapticFeedback.mediumImpact();
      _pulse.forward(from: 0);
      _formedAt = _t;
    } else {
      _formedAt = -1;
    }
  }

  Future<void> _loadPeeps() async {
    final images = <ui.Image>[];
    for (var i = 1; i <= CrowdSim.peepCount; i++) {
      final data = await rootBundle.load('assets/designs/crowd-connect/peep_${i.toString().padLeft(2, '0')}.png');
      final codec = await ui.instantiateImageCodec(data.buffer.asUint8List());
      final src = (await codec.getNextFrame()).image;
      images.add(await _bake(src));
      src.dispose();
    }
    if (!mounted) {
      for (final img in images) {
        img.dispose();
      }
      return;
    }
    _peeps = images;
    _loadedAt = _t;
    _nextPop = _t + 1.6;
  }

  /// Clips a peep into a circle once, so each frame is a single image draw.
  static Future<ui.Image> _bake(ui.Image src) {
    const s = 320.0;
    final rec = ui.PictureRecorder();
    final c = Canvas(rec);
    c.clipPath(Path()..addOval(const Rect.fromLTWH(0, 0, s, s)));
    c.drawImageRect(
      src,
      Rect.fromLTWH(0, 0, src.width.toDouble(), src.height.toDouble()),
      const Rect.fromLTWH(s * 0.09, s * 0.15, s * 0.82, s * 0.82),
      Paint()..filterQuality = FilterQuality.high,
    );
    return rec.endRecording().toImage(s.toInt(), s.toInt());
  }

  void _tick(Duration elapsed) {
    _t = elapsed.inMicroseconds / 1e6;
    final dt = (_t - _lastT).clamp(0.0, 1 / 20);
    _lastT = _t;
    if (_size.isEmpty) return;

    final m = widget.morph.value;
    if (!_dragging && !_still) {
      final target = CrowdConnectMotion.spin *
          (1 + CrowdConnectMotion.spinBoost * math.sin(math.pi * (m / 0.6).clamp(0.0, 1.0)));
      _spinVel += (target - _spinVel) * (1 - math.exp(-dt * 1.8));
      _spin += _spinVel * dt;
    }
    _updatePop(m);
    _sim.update(
      size: _size,
      t: _t,
      spin: _spin,
      m: m,
      pulse: _pulse.isAnimating ? _pulse.value : 0,
      shine: _formedAt < 0 || _still ? -1 : _t - _formedAt - 0.4,
      intro: _loadedAt < 0 ? -1 : _t - _loadedAt,
      still: _still,
    );
    _frame.value++;
  }

  void _updatePop(double m) {
    if (_still || m > 0 || _loadedAt < 0) {
      _sim.popAmount *= 0.86;
      return;
    }
    final age = _t - _popStart;
    if (age > CrowdConnectMotion.popLength && _t > _nextPop) {
      final picks = [
        for (var i = 0; i < _sim.avatarCount; i++)
          if (_sim.facing[i] > 0.8 &&
              _sim.y[i] > _size.height * 0.1 &&
              _sim.y[i] < _size.height * 0.55 &&
              _sim.x[i] > 24 &&
              _sim.x[i] < _size.width - 24)
            i,
      ];
      if (picks.isNotEmpty) {
        _sim.pop = picks[_rnd.nextInt(picks.length)];
        _sim.popSpin = _spin;
        _popStart = _t;
        _nextPop = _t + CrowdConnectMotion.popEvery;
      }
    }
    final a = (_t - _popStart) / CrowdConnectMotion.popLength;
    // Ease in and out with zero speed at both ends, so it never snaps.
    if (a < 0 || a > 1) {
      _sim.popAmount = 0;
    } else if (a < 0.32) {
      _sim.popAmount = Curves.easeInOutCubic.transform(a / 0.32);
    } else if (a < 0.62) {
      _sim.popAmount = 1;
    } else {
      _sim.popAmount = 1 - Curves.easeInOutCubic.transform((a - 0.62) / 0.38);
    }
  }

  void _onDrag(PointerMoveEvent e) {
    if (!_dragging) return;
    final d = e.delta.dx / CrowdConnectMotion.dragPerRadian;
    _spin += d;
    final last = _lastMove ?? e.timeStamp;
    final dt = (e.timeStamp - last).inMicroseconds / 1e6;
    _lastMove = e.timeStamp;
    if (dt > 0) _dragVel = _dragVel * 0.4 + d / dt * 0.6;
  }

  void _release() {
    if (!_dragging) return;
    _dragging = false;
    _spinVel = _dragVel.clamp(-9.0, 9.0);
  }

  @override
  void dispose() {
    widget.morph.removeStatusListener(_onMorph);
    _ticker.dispose();
    _pulse.dispose();
    _frame.dispose();
    for (final img in _peeps ?? const <ui.Image>[]) {
      img.dispose();
    }
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Listener(
      behavior: HitTestBehavior.opaque,
      onPointerDown: (e) {
        if (widget.morph.value > 0) return;
        _dragging = true;
        _dragVel = 0;
        _lastMove = e.timeStamp;
      },
      onPointerMove: _onDrag,
      onPointerUp: (_) => _release(),
      onPointerCancel: (_) => _release(),
      child: LayoutBuilder(
        builder: (context, constraints) {
          _size = constraints.biggest;
          return RepaintBoundary(
            child: CustomPaint(
              size: _size,
              painter: _CrowdPainter(_sim, () => _peeps, _frame),
            ),
          );
        },
      ),
    );
  }
}

class _CrowdPainter extends CustomPainter {
  _CrowdPainter(this.sim, this.peeps, Listenable repaint) : super(repaint: repaint);

  final CrowdSim sim;
  final List<ui.Image>? Function() peeps;

  final _dot = Paint()..isAntiAlias = true;
  final _img = Paint()..filterQuality = FilterQuality.medium;
  static const _white = Color(0xFFFFFFFF);
  static const _src = Rect.fromLTWH(0, 0, 320, 320);

  @override
  void paint(Canvas canvas, Size size) {
    final images = peeps();

    // Far side of the cylinder first.
    for (final i in sim.order) {
      if (i < sim.avatarCount) {
        _drawAvatar(canvas, i, images);
      } else {
        _drawDot(canvas, i);
      }
    }
  }

  void _drawDot(Canvas canvas, int i) {
    final a = sim.alpha[i];
    if (a < 0.01) return;
    final color = _color(i);
    if (sim.ghost[i] > 0) {
      _dot.color = color.withValues(alpha: a * sim.ghost[i]);
      canvas.drawCircle(Offset(sim.ghostX[i], sim.ghostY[i]), sim.radius[i] * 0.9, _dot);
    }
    _dot.color = color.withValues(alpha: a);
    canvas.drawCircle(Offset(sim.x[i], sim.y[i]), sim.radius[i], _dot);
  }

  void _drawAvatar(Canvas canvas, int i, List<ui.Image>? images) {
    _drawDot(canvas, i);
    final f = sim.face[i] * sim.alpha[i];
    if (images == null || f < 0.01) return;
    _img.color = _white.withValues(alpha: f);
    canvas.drawImageRect(
      images[sim.peep[i]],
      _src,
      Rect.fromCircle(center: Offset(sim.x[i], sim.y[i]), radius: sim.radius[i]),
      _img,
    );
  }

  Color _color(int i) {
    final c = Color.lerp(sim.disk[i], sim.dot[i], sim.blue[i])!;
    final hl = sim.highlight[i];
    return hl > 0.01 ? Color.lerp(c, _white, hl * 0.5)! : c;
  }

  @override
  bool shouldRepaint(_CrowdPainter old) => old.sim != sim;
}
