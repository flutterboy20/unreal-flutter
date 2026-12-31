import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';

import '../../core/design_host.dart';
import 'machine.dart';
import 'model/page_store.dart';
import 'model/typeset.dart';
import 'motion.dart';
import 'showcase.dart';
import 'sounds.dart';
import 'theme.dart';
import 'widgets/box_view.dart';
import 'widgets/carriage.dart';
import 'widgets/desk_bar.dart';
import 'widgets/embossed.dart';
import 'widgets/keyboard.dart';
import 'widgets/paper.dart';
import 'widgets/typed_link.dart';
import 'widgets/typed_sheet.dart';

/// A typewriter for notes. The desk is where you write, the box is where pages
/// are filed. The lamp in the carriage is the dark mode: hold the capsule, or
/// use the switch.
class LamplightScreen extends StatefulWidget {
  const LamplightScreen({super.key});

  @override
  State<LamplightScreen> createState() => _LamplightScreenState();
}

class _LamplightScreenState extends State<LamplightScreen> with TickerProviderStateMixin {
  static const _maxLetters = 4000;
  static const _fileAt = -92.0;

  late final _machine = LampMachine(this);
  late final _keyboard = AnimationController(vsync: this, duration: LamplightMotion.keyboard);
  late final _hold = AnimationController(vsync: this, duration: LamplightMotion.hold);
  late final _filing = AnimationController(vsync: this, duration: LamplightMotion.file);

  /// 1 on the desk, 0 in the box.
  late final _open = AnimationController(vsync: this, duration: LamplightMotion.box, value: 1);

  final _busy = ValueNotifier(false);
  final _sounds = LamplightSounds();
  final _focus = FocusNode();
  Timer? _idle, _save, _undoTimer;

  late final PageStore _store;
  LamplightState? _state;
  PaperStock? _stock;
  LamplightGeo? _geo;

  bool _inBox = false;
  Typeset _set = Typeset('', 20);

  List<FiledPage> _filed = const [];
  int? _opened;
  int _gapFrom = 1 << 30;
  TypedPage? _torn;
  double _pullFrom = 0;

  /// Line the roller last clicked at while the paper is dragged.
  int _rolled = 0;

  @override
  void initState() {
    super.initState();
    // Scripted demos start fresh every time and leave saved pages alone.
    final demo = context.findAncestorWidgetOfExactType<DesignHost>()?.autoplay ?? false;
    _store = PageStore(remember: !demo);
    _open.addListener(_placeRail);
    _filing.addListener(() {
      final t = Curves.easeIn.transform(_filing.value);
      _machine.pull.jump(_pullFrom + (-_machine.railY - 80 - _pullFrom) * t);
      _machine.wake();
    });
    _load();
    unawaited(_sounds.load());
  }

  Future<void> _load() async {
    final view = WidgetsBinding.instance.platformDispatcher.views.first;
    final (state, stock) = await (_store.load(), PaperStock.load(view.devicePixelRatio)).wait;
    if (!mounted) {
      stock.dispose();
      return;
    }
    setState(() {
      _state = state;
      _stock = stock;
      _sounds.muted = state.muted;
      _machine.setLamp(state.dark, instant: true);
      _setText(_currentPage?.text ?? '');
    });
    _placeCarriage(jump: true);
    unawaited(_keyboard.forward());
  }

  @override
  void dispose() {
    _idle?.cancel();
    _undoTimer?.cancel();
    if (_save?.isActive ?? false) _write();
    _save?.cancel();
    for (final c in [_keyboard, _hold, _filing, _open]) {
      c.dispose();
    }
    _machine.dispose();
    _busy.dispose();
    _focus.dispose();
    _sounds.dispose();
    _stock?.dispose();
    super.dispose();
  }

  // ---- Pages ---------------------------------------------------------------

  TypedPage? get _currentPage {
    final s = _state;
    if (s?.current == null) return null;
    for (final p in s!.pages) {
      if (p.id == s.current) return p;
    }
    return null;
  }

  void _setText(String text) => _set = Typeset(text, _geo?.columns ?? 20);

  /// Keeps the page behind the sheet in step with what is typed.
  void _keep(String text) {
    final s = _state!;
    var page = _currentPage;
    if (page == null) {
      if (text.trim().isEmpty) return;
      final id = s.pages.fold(0, (top, p) => math.max(top, p.id)) + 1;
      page = TypedPage(id: id, text: text, edited: DateTime.now());
      s.pages.insert(0, page);
      s.current = id;
    } else {
      page
        ..text = text
        ..edited = DateTime.now();
    }
    _saveSoon();
  }

  void _saveSoon() {
    _save?.cancel();
    _save = Timer(const Duration(milliseconds: 500), _write);
  }

  void _write() {
    final s = _state;
    if (s != null) unawaited(_store.save(s));
  }

  /// Drops blank pages and sorts by last edit, newest first.
  void _tidy() {
    final s = _state!;
    s.pages
      ..removeWhere((p) => p.isBlank)
      ..sort((a, b) => b.edited.compareTo(a.edited));
    if (_currentPage == null) s.current = null;
    _filed = [for (final p in s.pages) FiledPage(p, _geo!.columns)];
  }

  // ---- Typing --------------------------------------------------------------

  void _touchLed() {
    _busy.value = true;
    _idle?.cancel();
    _idle = Timer(LamplightMotion.typingIdle, () => _busy.value = false);
  }

  void _type(String char) {
    final geo = _geo;
    if (geo == null || _inBox || _filing.isAnimating) return;
    _touchLed();
    if (_set.text.length >= _maxLetters) {
      _machine.ringBell();
      _sounds.play(LampSound.bell);
      return;
    }
    final oldRow = _set.cursorRow;
    setState(() => _setText(_set.text + char));
    _keep(_set.text);
    final row = _set.cursorRow, column = _set.cursorColumn;
    if (char == ' ') {
      _machine.step(geo.columnX(column), row.toDouble());
      _sounds.play(LampSound.space, volume: 0.8);
    } else {
      _machine.strike(geo.columnX(math.max(column - 1, 0)), geo.columnX(column), row.toDouble());
      _sounds.key();
    }
    if (row > oldRow) _lineEnd(bell: true);
  }

  void _lineEnd({required bool bell}) {
    if (bell) {
      _machine.ringBell();
      _sounds.play(LampSound.bell, volume: 0.7);
    }
    _sounds.play(LampSound.carriageReturn);
    HapticFeedback.lightImpact();
  }

  void _enter() {
    final geo = _geo;
    if (geo == null || _inBox || _filing.isAnimating) return;
    if (_set.text.length >= _maxLetters) return;
    _touchLed();
    setState(() => _setText('${_set.text}\n'));
    _keep(_set.text);
    _machine.step(geo.columnX(_set.cursorColumn), _set.cursorRow.toDouble());
    _lineEnd(bell: false);
  }

  void _backspace() {
    final geo = _geo;
    if (geo == null || _inBox || _set.text.isEmpty || _filing.isAnimating) return;
    _touchLed();
    final oldRow = _set.cursorRow;
    setState(() => _setText(_set.text.substring(0, _set.text.length - 1)));
    _keep(_set.text);
    _machine.step(geo.columnX(_set.cursorColumn), _set.cursorRow.toDouble());
    _sounds.play(LampSound.erase, volume: 0.9);
    if (_set.cursorRow < oldRow) _sounds.play(LampSound.roller);
  }

  Future<void> _face(String face) async {
    for (final c in face.split('')) {
      if (!mounted) return;
      _type(c);
      await Future<void>.delayed(const Duration(milliseconds: 95));
    }
  }

  bool get _sentenceStart {
    final t = _set.text;
    if (t.isEmpty || t.endsWith('\n')) return true;
    if (!t.endsWith(' ')) return false;
    final last = t.trimRight();
    return last.isEmpty || '.!?'.contains(last[last.length - 1]);
  }

  KeyEventResult _onKey(FocusNode _, KeyEvent event) {
    if (event is KeyUpEvent || _inBox) return KeyEventResult.ignored;
    if (HardwareKeyboard.instance.isControlPressed || HardwareKeyboard.instance.isMetaPressed) {
      return KeyEventResult.ignored;
    }
    if (event.logicalKey == LogicalKeyboardKey.backspace) {
      _backspace();
    } else if (event.logicalKey == LogicalKeyboardKey.enter) {
      _enter();
    } else {
      final c = event.character;
      if (c == null || c.length != 1 || c.codeUnitAt(0) < 32 || c.codeUnitAt(0) == 127) {
        return KeyEventResult.ignored;
      }
      _type(c);
    }
    return KeyEventResult.handled;
  }

  // ---- Lamp ----------------------------------------------------------------

  void _toggleLamp() {
    final s = _state;
    if (s == null) return;
    setState(() => s.dark = !s.dark);
    _machine.setLamp(s.dark);
    _sounds.play(LampSound.lamp);
    _saveSoon();
  }

  // ---- Carriage ------------------------------------------------------------

  double _scrubX(double f) {
    final geo = _geo!;
    if (_filed.length < 2) return geo.width / 2;
    final t = (f / (_filed.length - 1)).clamp(0.0, 1.0);
    return geo.scrubMin + (geo.scrubMax - geo.scrubMin) * t;
  }

  void _placeRail() {
    final geo = _geo;
    if (geo == null) return;
    final u = LamplightMotion.boxCurve.transform(_open.value);
    _machine
      ..railY = geo.boxRail + (geo.deskRail - geo.boxRail) * u
      ..wake();
  }

  void _placeCarriage({bool jump = false}) {
    final geo = _geo;
    if (geo == null || _state == null) return;
    final x = _inBox ? _scrubX(_machine.scrub.target) : geo.columnX(_set.cursorColumn);
    if (jump) {
      _machine.carriage.jump(x);
      _machine.feed.jump(_set.cursorRow.toDouble());
      _placeRail();
    } else {
      _machine.glide(x);
    }
  }

  void _dragCapsule(double dx) {
    final geo = _geo!;
    final m = _machine;
    m.carriage.value = (m.carriage.value + dx).clamp(geo.scrubMin - 10, geo.scrubMax + 10);
    if (_inBox && _filed.length > 1) {
      final t = (m.carriage.value - geo.scrubMin) / (geo.scrubMax - geo.scrubMin);
      final before = m.scrub.target.round();
      m.scrub.target = t.clamp(0.0, 1.0) * (_filed.length - 1);
      if (m.scrub.target.round() != before) _flipped();
    }
    m.wake();
  }

  void _dropCapsule(double velocity) {
    if (_inBox) {
      _machine.dragging = false;
      _snapScrub(_machine.scrub.target);
    } else {
      _machine.release(_geo!.columnX(_set.cursorColumn), velocity);
    }
  }

  // ---- Paper gestures ------------------------------------------------------

  bool get _canPull => !_inBox && !_filing.isAnimating;

  void _dragPaper(DragUpdateDetails d) {
    if (!_canPull) return;
    final m = _machine;
    var dy = d.delta.dy;
    if (m.scroll.value > 0 || (dy > 0 && m.pull.value >= 0)) {
      final max = _set.cursorRow * LamplightGeo.line;
      final next = m.scroll.value + dy;
      m.scroll.jump(next.clamp(0.0, max));
      dy = math.min(next, 0);
    }
    if (dy != 0) m.pull.jump(math.min(m.pull.value + dy * 0.66, 0));
    final line = ((m.scroll.value + m.pull.value) / LamplightGeo.line).round();
    if (line != _rolled) {
      _rolled = line;
      _sounds.play(LampSound.roller, volume: 0.7);
    }
    m.wake();
  }

  void _dropPaper(DragEndDetails d) {
    if (!_canPull) return;
    final m = _machine;
    if (m.pull.value < _fileAt && !(_currentPage?.isBlank ?? true)) {
      _filePage();
      return;
    }
    m.pull.target = 0;
    if (m.scroll.value > 0) {
      final max = _set.cursorRow * LamplightGeo.line;
      m.scroll.target = (m.scroll.value + d.velocity.pixelsPerSecond.dy * 0.16).clamp(0.0, max);
    }
    m.wake();
  }

  /// The pulled sheet leaves through the top and a blank one is waiting.
  Future<void> _filePage() async {
    HapticFeedback.mediumImpact();
    _sounds.play(LampSound.pull);
    _pullFrom = _machine.pull.value;
    _machine.glide(_geo!.columnX(0));
    await _filing.forward(from: 0);
    if (!mounted) return;
    setState(() {
      _state!.current = null;
      _setText('');
    });
    _machine
      ..pull.jump(0)
      ..scroll.jump(0)
      ..feed.jump(0)
      ..ringBell();
    _sounds.play(LampSound.bell, volume: 0.6);
    _saveSoon();
  }

  // ---- Box -----------------------------------------------------------------

  Future<void> _openBox() async {
    if (_inBox || _open.isAnimating || _filing.isAnimating) return;
    final m = _machine;
    setState(() {
      _tidy();
      final i = _filed.indexWhere((f) => f.page.id == _state!.current);
      _opened = i < 0 ? null : i;
      _inBox = true;
      _gapFrom = 1 << 30;
    });
    m
      ..scrub.jump((_opened ?? 0).toDouble())
      ..gap.jump(0)
      ..toss.jump(0)
      ..pull.target = 0
      ..scroll.target = 0;
    unawaited(_keyboard.reverse());
    _sounds.play(LampSound.slide);
    _machine.glide(_scrubX(m.scrub.target));
    await _open.reverse();
  }

  /// Puts page [index] into the machine, or a blank sheet for null.
  Future<void> _insert(int? index) async {
    if (!_inBox || _open.isAnimating) return;
    HapticFeedback.lightImpact();
    _dropUndo();
    setState(() {
      _opened = index;
      _state!.current = index == null ? null : _filed[index].page.id;
      _setText(index == null ? '' : _filed[index].page.text);
    });
    _machine
      ..feed.jump(_set.cursorRow.toDouble())
      ..glide(_geo!.columnX(_set.cursorColumn));
    _sounds.play(LampSound.feed);
    _saveSoon();
    await _open.forward();
    if (!mounted) return;
    setState(() => _inBox = false);
    unawaited(_keyboard.forward());
  }

  void _leaveBox() {
    final current = _filed.indexWhere((f) => f.page.id == _state!.current);
    if (current >= 0 && (current - _machine.scrub.value).abs() < 0.5) {
      _insert(current);
    } else {
      _insert(_filed.isEmpty ? null : _machine.scrub.target.round().clamp(0, _filed.length - 1));
    }
  }

  void _snapScrub(double to) {
    final f = to.round().clamp(0, math.max(_filed.length - 1, 0)).toDouble();
    _machine.scrub.target = f;
    _machine.glide(_scrubX(f));
  }

  void _dragDeck(DragUpdateDetails d) {
    if (_open.isAnimating) return;
    final m = _machine;
    final before = m.scrub.value.round();
    m.scrub.jump((m.scrub.value + d.delta.dy / 92).clamp(-0.25, math.max(_filed.length - 0.75, 0)));
    if (m.scrub.value.round() != before) _flipped();
    m
      ..carriage.value = _scrubX(m.scrub.value)
      ..carriage.target = _scrubX(m.scrub.value)
      ..wake();
  }

  void _dropDeck(DragEndDetails d) {
    final before = _machine.scrub.value.round();
    _snapScrub(_machine.scrub.value + d.velocity.pixelsPerSecond.dy / 900);
    if (_machine.scrub.target.round() != before) _flipped();
  }

  /// Another card came to the front of the box.
  void _flipped() {
    HapticFeedback.selectionClick();
    _sounds.play(LampSound.flip);
  }

  void _dragCard(DragUpdateDetails d) {
    if (_open.isAnimating || _filed.isEmpty) return;
    _machine
      ..toss.jump(_machine.toss.value + d.delta.dx)
      ..wake();
  }

  Future<void> _dropCard(DragEndDetails d) async {
    if (_open.isAnimating || _filed.isEmpty) return;
    final m = _machine;
    final v = d.velocity.pixelsPerSecond.dx;
    if (m.toss.value.abs() < 120 && v.abs() < 900) {
      m
        ..toss.target = 0
        ..wake();
      return;
    }
    final way = (m.toss.value.abs() > 40 ? m.toss.value : v).sign;
    m
      ..toss.target = way * _geo!.width * 1.5
      ..wake();
    HapticFeedback.mediumImpact();
    _sounds.play(LampSound.tear);
    await Future<void>.delayed(const Duration(milliseconds: 170));
    if (!mounted || !_inBox) return;
    final i = m.scrub.target.round().clamp(0, _filed.length - 1);
    final page = _filed[i].page;
    setState(() {
      _state!.pages.remove(page);
      if (_state!.current == page.id) _state!.current = null;
      _torn = page;
      _gapFrom = i;
      _tidy();
    });
    m
      ..toss.jump(0)
      ..gap.jump(1)
      ..gap.target = 0;
    _snapScrub(i.toDouble());
    _saveSoon();
    _undoTimer?.cancel();
    _undoTimer = Timer(LamplightMotion.undo, _dropUndo);
  }

  void _dropUndo() {
    _undoTimer?.cancel();
    if (_torn != null && mounted) setState(() => _torn = null);
  }

  void _undo() {
    final page = _torn;
    if (page == null) return;
    HapticFeedback.lightImpact();
    setState(() {
      _state!.pages.add(page);
      _torn = null;
      _tidy();
      final i = _filed.indexWhere((f) => f.page == page);
      _gapFrom = i + 1;
      _machine
        ..gap.jump(-1)
        ..gap.target = 0
        ..scrub.jump(i.toDouble())
        ..toss.jump(_geo!.width)
        ..toss.target = 0;
      _snapScrub(i.toDouble());
    });
    _sounds.play(LampSound.slide);
    _saveSoon();
  }

  void _tapDeck(TapUpDetails d) {
    if (_open.isAnimating) return;
    final i = _deckPainter(_geo!).hit(d.localPosition);
    if (i == null) return;
    if ((i - _machine.scrub.value).abs() < 0.5) {
      _insert(i);
    } else {
      _flipped();
      _snapScrub(i.toDouble());
    }
  }

  DeckPainter _deckPainter(LamplightGeo geo) => DeckPainter(
    m: _machine,
    geo: geo,
    stock: _stock,
    pages: _filed,
    opened: _opened,
    gapFrom: _gapFrom,
    open: _open,
  );

  // ---- Build ---------------------------------------------------------------

  void _measure(LamplightGeo geo) {
    if (geo == _geo) return;
    _geo = geo;
    _setText(_set.text);
    // Placing the machine notifies painters, which isn't allowed mid-build.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      if (_inBox) setState(_tidy);
      _placeCarriage(jump: true);
    });
  }

  @override
  Widget build(BuildContext context) {
    final state = _state;
    final dark = state?.dark ?? false;
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: (dark ? SystemUiOverlayStyle.light : SystemUiOverlayStyle.dark).copyWith(
        statusBarColor: const Color(0x00000000),
        systemNavigationBarColor: const Color(0x00000000),
      ),
      child: PopScope(
        canPop: !_inBox,
        onPopInvokedWithResult: (popped, _) {
          if (!popped) _leaveBox();
        },
        child: Focus(
          focusNode: _focus,
          autofocus: true,
          onKeyEvent: _onKey,
          child: ColoredBox(
            color: LamplightColors.paper,
            child: LayoutBuilder(
              builder: (context, box) {
                final geo = LamplightGeo(box.biggest, MediaQuery.paddingOf(context));
                _measure(geo);
                return state == null
                    ? const SizedBox.expand()
                    : DefaultTextStyle(
                        style: LamplightText.label,
                        child: _scene(geo, state),
                      );
              },
            ),
          ),
        ),
      ),
    );
  }

  Widget _scene(LamplightGeo geo, LamplightState state) {
    return Stack(
      fit: StackFit.expand,
      children: [
        RepaintBoundary(
          child: CustomPaint(painter: PaperPainter(_machine, _stock)),
        ),
        GestureDetector(
          key: LamplightKeys.paper,
          behavior: HitTestBehavior.opaque,
          onVerticalDragUpdate: _inBox ? _dragDeck : _dragPaper,
          onVerticalDragEnd: _inBox ? _dropDeck : _dropPaper,
          onHorizontalDragUpdate: _inBox ? _dragCard : null,
          onHorizontalDragEnd: _inBox ? _dropCard : null,
          onTapUp: _inBox ? _tapDeck : null,
        ),
        if (!_inBox) _sheets(geo),
        if (_inBox)
          IgnorePointer(
            child: RepaintBoundary(child: CustomPaint(painter: _deckPainter(geo))),
          ),
        if (!_inBox) _pullHint(geo),
        IgnorePointer(
          child: RepaintBoundary(
            child: CustomPaint(painter: CarriagePainter(_machine, _busy, _hold)),
          ),
        ),
        CapsuleHandle(
          capsuleKey: LamplightKeys.capsule,
          machine: _machine,
          hold: _hold,
          onLamp: _toggleLamp,
          onDragStart: () => _machine.dragging = true,
          onDrag: _dragCapsule,
          onDragEnd: _dropCapsule,
        ),
        _deskBar(geo, state),
        if (_inBox) _boxControls(geo),
        _keyboardLayer(geo, state),
      ],
    );
  }

  Widget _sheets(LamplightGeo geo) => IgnorePointer(
    child: RepaintBoundary(
      child: TypedSheet(
        machine: _machine,
        geo: geo,
        set: _set,
        showCaret: true,
        fadeTop: geo.top + 26,
      ),
    ),
  );

  Widget _deskBar(LamplightGeo geo, LamplightState state) {
    final count = state.pages.where((p) => !p.isBlank).length;
    final caption = _inBox
        ? 'The box'
        : _set.text.trim().isEmpty
        ? 'New page'
        : FiledPage.wordCount(_set.text);
    return Positioned(
      top: geo.top - 24,
      left: 0,
      right: 0,
      child: DeskBar(
        machine: _machine,
        inBox: _inBox,
        count: count,
        caption: caption,
        dark: state.dark,
        onBox: _inBox ? _leaveBox : _openBox,
        onLamp: _toggleLamp,
      ),
    );
  }

  Widget _boxControls(LamplightGeo geo) => Positioned(
    top: geo.buttonTop,
    left: LamplightGeo.margin,
    right: LamplightGeo.margin,
    height: LamplightGeo.buttonSize.height,
    child: FadeTransition(
      opacity: CurvedAnimation(
        parent: ReverseAnimation(_open),
        curve: const Interval(0.55, 1),
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          AnimatedSwitcher(
            duration: const Duration(milliseconds: 220),
            child: _torn == null
                ? const SizedBox.shrink()
                : TypedLink(
                    key: const ValueKey('undo'),
                    machine: _machine,
                    text: 'Page removed. Undo',
                    onTap: _undo,
                  ),
          ),
          PaperButton(
            key: LamplightKeys.newPage,
            machine: _machine,
            label: 'New page',
            onTap: () => _insert(null),
          ),
        ],
      ),
    ),
  );

  Widget _pullHint(LamplightGeo geo) => IgnorePointer(
    child: CustomPaint(
      painter: PullHintPainter(
        _machine,
        geo,
        threshold: _fileAt,
        blank: _set.text.trim().isEmpty,
      ),
    ),
  );

  Widget _keyboardLayer(LamplightGeo geo, LamplightState state) => Positioned(
    left: 0,
    right: 0,
    bottom: 0,
    height: geo.keyboardHeight,
    child: SlideTransition(
      position: Tween(begin: const Offset(0, 1.12), end: Offset.zero).animate(
        CurvedAnimation(
          parent: _keyboard,
          curve: Curves.easeOutCubic,
          reverseCurve: LamplightMotion.keyboardCurve.flipped,
        ),
      ),
      child: IgnorePointer(
        ignoring: _inBox,
        child: RepaintBoundary(
          child: LampKeyboard(
            machine: _machine,
            geo: geo,
            upper: _sentenceStart,
            muted: state.muted,
            onChar: _type,
            onBackspace: _backspace,
            onEnter: _enter,
            onFace: _face,
            onMute: () {
              setState(() => _sounds.muted = state.muted = !state.muted);
              _saveSoon();
            },
          ),
        ),
      ),
    ),
  );
}
