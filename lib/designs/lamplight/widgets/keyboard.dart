import 'dart:async';

import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../machine.dart';
import '../showcase.dart';
import '../theme.dart';

enum _Kind { letter, shift, backspace, mode, space, enter, faces, sound }

class _KeySpec {
  const _KeySpec(this.kind, this.rect, [this.char = '']);

  final _Kind kind;

  /// Visible cap, in keyboard coordinates.
  final Rect rect;
  final String char;
}

/// The app's own keyboard, drawn like the one in the reference. Keys act on
/// touch down, so typing keeps up with fast thumbs.
class LampKeyboard extends StatefulWidget {
  const LampKeyboard({
    super.key,
    required this.machine,
    required this.geo,
    required this.upper,
    required this.muted,
    required this.onChar,
    required this.onBackspace,
    required this.onEnter,
    required this.onFace,
    required this.onMute,
  });

  final LampMachine machine;
  final LamplightGeo geo;

  /// Start of a sentence: shift is on by itself.
  final bool upper;
  final bool muted;
  final ValueChanged<String> onChar;
  final VoidCallback onBackspace;
  final VoidCallback onEnter;

  /// Types a whole typewriter face, one hammer strike per character.
  final ValueChanged<String> onFace;
  final VoidCallback onMute;

  @override
  State<LampKeyboard> createState() => _LampKeyboardState();
}

class _LampKeyboardState extends State<LampKeyboard> {
  static const _letters = ['qwertyuiop', 'asdfghjkl', 'zxcvbnm'];
  static const _symbols = ['1234567890', '-/:;()\$&"', '.,?!\'*+'];
  static const _faces = [':-)', ';-)', ':-D', '<3', ':-(', '*'];

  bool _symbolsOn = false;
  bool _facesOn = false;

  /// Null follows [LampKeyboard.upper]; a tap on shift overrides it once.
  bool? _shift;
  final _pressed = ValueNotifier<_KeySpec?>(null);
  Timer? _repeat;

  bool get _upper => _shift ?? widget.upper;

  @override
  void didUpdateWidget(LampKeyboard old) {
    super.didUpdateWidget(old);
    if (old.upper != widget.upper) _shift = null;
  }

  @override
  void dispose() {
    _repeat?.cancel();
    _pressed.dispose();
    super.dispose();
  }

  List<_KeySpec> _layout(double w) {
    const side = 6.0, gap = 6.2;
    final h = widget.geo.keyHeight, pitchY = widget.geo.keyPitch, top = widget.geo.keysTop;
    final kw = (w - side * 2 - gap * 9) / 10;
    final pitch = kw + gap;
    final keys = <_KeySpec>[];
    final rows = _symbolsOn ? _symbols : _letters;
    for (var r = 0; r < 3; r++) {
      final row = rows[r];
      final x0 = (w - row.length * pitch + gap) / 2;
      for (var i = 0; i < row.length; i++) {
        keys.add(
          _KeySpec(
            _Kind.letter,
            Rect.fromLTWH(x0 + i * pitch, top + r * pitchY, kw, h),
            _symbolsOn ? row[i] : (_upper ? row[i].toUpperCase() : row[i]),
          ),
        );
      }
    }
    final edge = kw * 1.34;
    keys
      ..add(_KeySpec(_Kind.shift, Rect.fromLTWH(side, top + 2 * pitchY, edge, h)))
      ..add(_KeySpec(_Kind.backspace, Rect.fromLTWH(w - side - edge, top + 2 * pitchY, edge, h)));
    final wide = (w - side * 2 - gap * 2) * 0.244;
    final y4 = top + 3 * pitchY;
    keys
      ..add(_KeySpec(_Kind.mode, Rect.fromLTWH(side, y4, wide, h)))
      ..add(
        _KeySpec(_Kind.space, Rect.fromLTRB(side + wide + gap, y4, w - side - wide - gap, y4 + h), ' '),
      )
      ..add(_KeySpec(_Kind.enter, Rect.fromLTWH(w - side - wide, y4, wide, h)));
    return keys;
  }

  void _down(_KeySpec key) {
    _pressed.value = key;
    HapticFeedback.selectionClick();
    switch (key.kind) {
      case _Kind.letter || _Kind.space:
        widget.onChar(key.char);
        if (_shift != null) setState(() => _shift = null);
      case _Kind.backspace:
        widget.onBackspace();
        _repeat?.cancel();
        _repeat = Timer(const Duration(milliseconds: 380), () {
          _repeat = Timer.periodic(const Duration(milliseconds: 70), (_) => widget.onBackspace());
        });
      case _Kind.enter:
        widget.onEnter();
      case _Kind.shift:
        setState(() => _shift = !_upper);
      case _Kind.mode:
        setState(() => _symbolsOn = !_symbolsOn);
      case _Kind.faces:
        setState(() => _facesOn = !_facesOn);
      case _Kind.sound:
        widget.onMute();
    }
  }

  void _up() {
    _repeat?.cancel();
    _pressed.value = null;
  }

  @override
  Widget build(BuildContext context) {
    final w = widget.geo.width;
    final h = widget.geo.keyboardHeight;
    final keys = _layout(w);
    return AnimatedBuilder(
      animation: widget.machine.night,
      builder: (context, _) {
        final night = widget.machine.night.value;
        return _KeyboardTheme(
          night: night,
          child: SizedBox(
            width: w,
            height: h,
            child: Stack(
              clipBehavior: Clip.none,
              children: [
                Positioned.fill(
                  child: DecoratedBox(
                    decoration: BoxDecoration(
                      color: Color.lerp(LamplightColors.keyboard, LamplightColors.keyboardNight, night),
                      borderRadius: const BorderRadius.vertical(top: Radius.circular(28)),
                      border: Border(
                        top: BorderSide(
                          color: Color.lerp(const Color(0xFFF7F3EC), const Color(0xFF4A4340), night)!,
                        ),
                      ),
                    ),
                  ),
                ),
                for (final k in keys) _key(k),
                ..._bottomRow(w, night),
                ValueListenableBuilder(
                  valueListenable: _pressed,
                  builder: (_, k, _) => k == null || k.kind != _Kind.letter
                      ? const SizedBox.shrink()
                      : _Bubble(rect: k.rect, char: k.char, width: w),
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  List<Widget> _bottomRow(double w, double night) {
    final ink = Color.lerp(const Color(0xFF2B2B2C), LamplightColors.keyInkNight, night)!;
    final y = widget.geo.keysTop + widget.geo.keyPitch * 4 - 4.4;
    return [
      Positioned(
        left: 16,
        top: y,
        child: _IconKey(
          label: 'Typewriter faces',
          icon: LucideIcons.smile,
          color: ink,
          onDown: () => _down(const _KeySpec(_Kind.faces, Rect.zero)),
          onUp: _up,
        ),
      ),
      Positioned(
        right: 18,
        top: y,
        child: _IconKey(
          label: widget.muted ? 'Turn sound on' : 'Mute',
          icon: widget.muted ? LucideIcons.volumeX : LucideIcons.volume2,
          color: ink,
          onDown: () => _down(const _KeySpec(_Kind.sound, Rect.zero)),
          onUp: _up,
        ),
      ),
      Positioned(
        left: 68,
        right: 68,
        top: y,
        height: 46,
        child: IgnorePointer(
          ignoring: !_facesOn,
          child: AnimatedOpacity(
            opacity: _facesOn ? 1 : 0,
            duration: const Duration(milliseconds: 180),
            child: AnimatedSlide(
              offset: Offset(_facesOn ? 0 : -0.06, 0),
              duration: const Duration(milliseconds: 240),
              curve: Curves.easeOutCubic,
              child: Row(
                children: [
                  for (final f in _faces)
                    Expanded(
                      child: Listener(
                        onPointerDown: (_) {
                          HapticFeedback.selectionClick();
                          widget.onFace(f);
                        },
                        child: Container(
                          color: const Color(0x00000000),
                          alignment: Alignment.center,
                          child: Text(
                            f,
                            style: TextStyle(
                              fontFamily: LamplightText.typeFamily,
                              fontSize: 17,
                              color: ink,
                            ),
                          ),
                        ),
                      ),
                    ),
                ],
              ),
            ),
          ),
        ),
      ),
    ];
  }

  Widget _key(_KeySpec k) {
    // The touch area reaches halfway into the gaps.
    final hit = Rect.fromLTRB(
      k.rect.left - 3.1,
      k.rect.top - 5,
      k.rect.right + 3.1,
      k.rect.bottom + 5.6,
    );
    final id = switch (k.kind) {
      _Kind.letter => k.char.toLowerCase(),
      _Kind.space => 'space',
      _Kind.enter => 'enter',
      _ => k.kind.name,
    };
    return Positioned.fromRect(
      key: LamplightKeys.key(id),
      rect: hit,
      child: Semantics(
        button: true,
        label: k.kind == _Kind.letter ? k.char : id,
        excludeSemantics: true,
        child: Listener(
          behavior: HitTestBehavior.opaque,
          onPointerDown: (_) => _down(k),
          onPointerUp: (_) => _up(),
          onPointerCancel: (_) => _up(),
          child: Padding(
            padding: const EdgeInsets.fromLTRB(3.1, 5, 3.1, 5.6),
            child: ValueListenableBuilder(
              valueListenable: _pressed,
              builder: (_, p, child) =>
                  _Cap(down: p != null && p.kind == k.kind && p.rect == k.rect, child: child!),
              child: _face(k),
            ),
          ),
        ),
      ),
    );
  }

  Widget _face(_KeySpec k) => switch (k.kind) {
    _Kind.letter => _KeyText(k.char),
    _Kind.mode => _KeyText(_symbolsOn ? 'ABC' : '123', small: true),
    _Kind.space => const Align(
      alignment: Alignment.bottomRight,
      child: Padding(
        padding: EdgeInsets.fromLTRB(0, 0, 6, 4),
        child: _KeyText('EN', tiny: true),
      ),
    ),
    _Kind.shift => _ShiftIcon(on: _upper && !_symbolsOn),
    _Kind.backspace => const _KeyIcon(LucideIcons.delete, 20),
    _Kind.enter => const _KeyIcon(LucideIcons.cornerDownLeft, 20),
    _ => const SizedBox.shrink(),
  };
}

class _KeyboardTheme extends InheritedWidget {
  const _KeyboardTheme({required this.night, required super.child});

  final double night;

  static double of(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<_KeyboardTheme>()!.night;

  @override
  bool updateShouldNotify(_KeyboardTheme old) => old.night != night;
}

Color _keyInk(double night) => Color.lerp(LamplightColors.keyInk, LamplightColors.keyInkNight, night)!;

class _Cap extends StatelessWidget {
  const _Cap({required this.down, required this.child});

  final bool down;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final night = _KeyboardTheme.of(context);
    return DecoratedBox(
      decoration: BoxDecoration(
        color: down
            ? Color.lerp(LamplightColors.keyDown, LamplightColors.keyDownNight, night)
            : Color.lerp(LamplightColors.key, LamplightColors.keyNight, night),
        borderRadius: BorderRadius.circular(8.5),
        boxShadow: [
          BoxShadow(
            color: Color.lerp(const Color(0x1F000000), const Color(0x59000000), night)!,
            offset: const Offset(0, 1),
          ),
        ],
      ),
      child: Center(child: child),
    );
  }
}

class _KeyText extends StatelessWidget {
  const _KeyText(this.text, {this.small = false, this.tiny = false});

  final String text;
  final bool small;
  final bool tiny;

  @override
  Widget build(BuildContext context) {
    final ink = _keyInk(_KeyboardTheme.of(context));
    return Text(
      text,
      textScaler: TextScaler.noScaling,
      style: tiny
          ? LamplightText.keySmall.copyWith(fontSize: 9.5, color: ink.withValues(alpha: 0.28))
          : (small ? LamplightText.keySmall : LamplightText.key).copyWith(color: ink),
    );
  }
}

class _KeyIcon extends StatelessWidget {
  const _KeyIcon(this.icon, this.size);

  final IconData icon;
  final double size;

  @override
  Widget build(BuildContext context) =>
      Icon(icon, size: size, color: _keyInk(_KeyboardTheme.of(context)));
}

class _ShiftIcon extends StatelessWidget {
  const _ShiftIcon({required this.on});

  final bool on;

  @override
  Widget build(BuildContext context) => CustomPaint(
    size: const Size(20, 19),
    painter: _ShiftPainter(on, _keyInk(_KeyboardTheme.of(context))),
  );
}

class _ShiftPainter extends CustomPainter {
  _ShiftPainter(this.on, this.color);

  final bool on;
  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final path = Path()
      ..moveTo(10, 1.5)
      ..lineTo(18.6, 10.4)
      ..lineTo(14, 10.4)
      ..lineTo(14, 17)
      ..lineTo(6, 17)
      ..lineTo(6, 10.4)
      ..lineTo(1.4, 10.4)
      ..close();
    final p = Paint()
      ..color = color
      ..strokeWidth = 1.5
      ..strokeJoin = StrokeJoin.round
      ..style = PaintingStyle.stroke;
    canvas.drawPath(path, p);
    if (on) canvas.drawPath(path, p..style = PaintingStyle.fill);
  }

  @override
  bool shouldRepaint(_ShiftPainter old) => old.on != on || old.color != color;
}

class _IconKey extends StatelessWidget {
  const _IconKey({
    required this.label,
    required this.icon,
    required this.color,
    required this.onDown,
    required this.onUp,
  });

  final String label;
  final IconData icon;
  final Color color;
  final VoidCallback onDown;
  final VoidCallback onUp;

  @override
  Widget build(BuildContext context) => Semantics(
    button: true,
    label: label,
    child: Listener(
      behavior: HitTestBehavior.opaque,
      onPointerDown: (_) => onDown(),
      onPointerUp: (_) => onUp(),
      child: SizedBox.square(
        dimension: 46,
        child: Icon(icon, size: 24, color: color),
      ),
    ),
  );
}

/// The letter that pops up above the finger.
class _Bubble extends StatelessWidget {
  const _Bubble({required this.rect, required this.char, required this.width});

  final Rect rect;
  final String char;
  final double width;

  @override
  Widget build(BuildContext context) {
    final night = _KeyboardTheme.of(context);
    const w = 54.0, h = 60.0;
    final left = (rect.center.dx - w / 2).clamp(3.0, width - w - 3);
    return Positioned(
      left: left,
      top: rect.top - h - 4,
      width: w,
      height: h,
      child: IgnorePointer(
        child: DecoratedBox(
          decoration: BoxDecoration(
            color: Color.lerp(LamplightColors.key, const Color(0xFF5B5451), night),
            borderRadius: BorderRadius.circular(14),
            boxShadow: [
              BoxShadow(
                color: const Color(0xFF000000).withValues(alpha: 0.14 + 0.2 * night),
                blurRadius: 10,
                offset: const Offset(0, 3),
              ),
            ],
          ),
          child: Center(
            child: Text(
              char,
              textScaler: TextScaler.noScaling,
              style: LamplightText.key.copyWith(fontSize: 31, color: _keyInk(night)),
            ),
          ),
        ),
      ),
    );
  }
}
