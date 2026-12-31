import 'dart:math' as math;

import 'package:flutter/foundation.dart';
import 'package:flutter/gestures.dart';
import 'package:flutter/scheduler.dart';
import 'package:flutter/services.dart';
import 'package:google_fonts/google_fonts.dart';

import '../motion.dart';
import '../sounds.dart';
import '../theme.dart';
import 'contacts.dart';
import 'layout.dart';
import 'photos.dart';
import 'sheets.dart';
import 'spring.dart';

/// The drawer, one folder held up, or its letters out on the table.
enum FilePhase { drawer, folder, letters }

/// What the finger turned out to be doing.
enum _Grab { scroll, putBack, flick, none }

/// Everything that moves, on one clock. The painter reads it, the screen feeds
/// it touches in stage coordinates (393 wide), and it stops when all is still.
class FileScene extends ChangeNotifier {
  FileScene(TickerProvider vsync, {required this.sounds, this.reduceMotion = false}) {
    _ticker = vsync.createTicker(_tick);
    photos = PhotoStore(_wake);
  }

  final ContactFilesSounds sounds;
  final bool reduceMotion;
  late final PhotoStore photos;
  late final Ticker _ticker;
  Duration _last = Duration.zero;

  /// Set by the screen before every layout.
  late FileLayout layout;

  final phase = ValueNotifier(FilePhase.drawer);
  final composing = ValueNotifier(false);

  /// Light status bar icons while the room is dark.
  final darkRoom = ValueNotifier(false);

  // The drawer.
  final scroll = Spring();
  final stretch = Spring();
  final press = Spring();
  double anchor = 0;
  double _anchorTo = 0;
  double _speed = 0;
  double _moved = 0;
  double? _seek;
  bool _held = false;
  int? _pressed;
  int _line = 0;
  double _tickAge = 1;

  /// 1 while the other folders are out of the way below the screen.
  final away = Spring(1);

  // The folder that was taken out.
  ContactFile? active;
  final _files = <int, ContactFile>{};
  final lift = Spring();
  final peek = Spring();
  final pocket = Spring(FileLayout.pocketFiled);
  final sunk = Spring();
  double _since = 0;
  bool _landing = false;

  // The room.
  final tint = Spring();
  final flood = Spring();
  final title = Spring();
  final compose = Spring();
  final dim = Spring();
  final thump = Spring();

  /// The note being written: its text once it is sent, and how much of that is
  /// in ink. Null text means the field on top is still in charge.
  String? sending;
  double sendInk = 0;
  double _sendRest = 0;

  // Touch.
  int? _pointer;
  VelocityTracker? _tracker;
  Offset _start = Offset.zero;
  Offset _at = Offset.zero;
  _Grab? _grab;
  bool _caught = false;
  EnvelopeState? _finger;

  /// 0 to 1 while the finger is dragging things back into the drawer.
  double? _pull;

  /// Waits for the fonts, so nothing is drawn twice.
  Future<void> prepare() async {
    photos.loadAll();
    try {
      await GoogleFonts.pendingFonts(ContactFilesText.all).timeout(const Duration(seconds: 4));
    } catch (_) {}
  }

  void enter() {
    anchor = _anchorTo = layout.drawerTop + 60;
    if (reduceMotion) {
      away.jump(0);
    } else {
      stretch.x = 0.9;
    }
    _wake();
  }

  void _wake() {
    if (_ticker.isActive) return;
    _last = Duration.zero;
    _ticker.start();
  }

  @override
  void dispose() {
    _ticker.dispose();
    photos.dispose();
    phase.dispose();
    composing.dispose();
    darkRoom.dispose();
    super.dispose();
  }

  // Where things are.

  /// How far the stretched drawer has moved a folder resting at [y].
  double _displace(double y) {
    final d = (y - anchor) / 170;
    return stretch.x * 110 * d.sign * _logCosh(d.abs());
  }

  static double _logCosh(double x) => x + math.log((1 + math.exp(-2 * x)) / 2);

  /// How far a letter's index card has run ahead of its first folder. Below the
  /// finger it stands out, above it the folder catches up and covers it.
  double cardGap(double y) {
    final d = (y - anchor) / 170;
    return stretch.x * 30 * _tanh(d);
  }

  static double _tanh(double x) => 1 - 2 / (math.exp(2 * x) + 1);

  /// A folder's place in the drawer, before [away] is counted.
  double slotY(int i) {
    final y = layout.drawerTop + layout.folderOffset(i) - scroll.x;
    return y + _displace(y);
  }

  double get _awayDistance => layout.height + 40 - math.max(-60, slotY(0));

  double folderY(int i) => slotY(i) + away.x * _awayDistance - (i == _pressed ? press.x : 0);

  double get activeY => slotY(active!.index) + lift.x;

  /// The room's color spreads from the folder that is held up, and drains into
  /// it again wherever it is by then.
  Offset get floodFrom =>
      Offset(FileLayout.width / 2, mix(activeY, math.min(activeY, layout.openY), flood.x.clamp(0, 1)) + 110);

  /// Slow at the top, so the first folder can cover the title.
  double get headerShift => -math.max(0, scroll.x) * 0.05;

  // Doing things.

  void open(int i) {
    if (phase.value != FilePhase.drawer || (active != null && lift.x.abs() > 60)) return;
    final file = _files.putIfAbsent(i, () => ContactFile(i));
    for (final s in [...file.envelopes.map((e) => e.out), ...file.polaroids.map((p) => p.out), peek, sunk]) {
      s.jump(0);
    }
    active = file;
    lift.jump(-press.x);
    press.jump(0);
    pocket.jump(FileLayout.pocketFiled);
    _pressed = null;
    scroll.v = 0;
    _seek = null;
    for (final p in file.polaroids) {
      photos.sharpen(p.photo);
    }
    HapticFeedback.lightImpact();
    sounds.play(FileSound.slide);
    _go(FilePhase.folder);
  }

  void spread() {
    if (phase.value != FilePhase.folder) return;
    HapticFeedback.lightImpact();
    sounds.play(FileSound.fan);
    _go(FilePhase.letters);
  }

  void putBack() {
    if (phase.value == FilePhase.drawer) return;
    closeSheets();
    if (lift.x.abs() > 160) sounds.play(FileSound.slide, volume: 0.7);
    _landing = true;
    _go(FilePhase.drawer);
  }

  /// One step back, for the system's back gesture.
  void back() {
    if (composing.value || active?.reading != null || active?.held != null) {
      closeSheets();
      _wake();
    } else {
      putBack();
    }
  }

  void _go(FilePhase to) {
    phase.value = to;
    _since = 0;
    _pull = null;
    _wake();
  }

  /// Puts down whatever is held up.
  void closeSheets() {
    final file = active;
    if (file == null) return;
    for (final e in file.envelopes) {
      if (e.open) sounds.stop(FileSound.pen);
      e.open = false;
    }
    for (final p in file.polaroids) {
      p.held = false;
    }
    if (sending == null) composing.value = false;
  }

  void _read(EnvelopeState e) {
    e.open = true;
    HapticFeedback.lightImpact();
    sounds.play(FileSound.flick);
  }

  void startLetter() {
    if (phase.value != FilePhase.letters || composing.value) return;
    closeSheets();
    sending = null;
    composing.value = true;
    HapticFeedback.lightImpact();
    sounds.play(FileSound.flick);
    _wake();
  }

  /// Sends what was written. With nothing written, the suggested reply is
  /// inked in first.
  void send(String text) {
    if (!composing.value || sending != null) return;
    final typed = text.trim();
    sending = typed.isEmpty ? active!.contact.reply : typed;
    sendInk = typed.isEmpty ? 0 : 1;
    _sendRest = typed.isEmpty ? 0.2 : 0.05;
    if (typed.isEmpty) sounds.play(FileSound.pen);
    HapticFeedback.selectionClick();
    _wake();
  }

  /// The envelope for a new letter, never the color of the one in front.
  Color get newPaper => active!.contact.colors.papers[active!.envelopes.length.isEven ? 2 : 3];

  void _seal() {
    final file = active!, text = sending!;
    final flat = text.replaceAll('\n', ' ');
    final letter = Letter(
      flat.length > 26 ? '${flat.substring(0, 25).trimRight()}…' : flat,
      text,
      file.contact.photos.last.$1,
      mine: true,
    );
    file.envelopes.insert(
      0,
      EnvelopeState(letter, newPaper, 0)
        ..out.x = 1
        ..read = 1
        ..ink = 1
        ..stamp = 0,
    );
    // The pile only fans out so far.
    if (file.envelopes.length > 5) file.envelopes.removeLast();
    sending = null;
    composing.value = false;
    compose.jump(0);
    sounds.play(FileSound.flap);
  }

  // Touch, in stage coordinates.

  void down(PointerDownEvent event, Offset p) {
    if (_pointer != null) return;
    _pointer = event.pointer;
    _tracker = VelocityTracker.withKind(event.kind)..addPosition(event.timeStamp, p);
    _start = _at = p;
    _grab = null;
    _caught = false;
    if (phase.value == FilePhase.drawer) {
      _caught = scroll.v.abs() > 40 || _seek != null;
      _held = true;
      _seek = null;
      scroll.v = 0;
      _anchorTo = p.dy;
      if (stretch.x.abs() < 0.03) anchor = p.dy;
      if (!_caught && active == null && _cardAt(p) == null) _pressed = _folderAt(p);
    }
    _wake();
  }

  void move(PointerMoveEvent event, Offset p) {
    if (event.pointer != _pointer) return;
    _tracker!.addPosition(event.timeStamp, p);
    final total = p - _start;
    if (_grab == null) {
      if (total.distance < 8) return;
      _grab = _recognize(total);
      _pressed = null;
      _start = _at = p;
    }
    final delta = p - _at;
    _at = p;
    switch (_grab!) {
      case _Grab.scroll:
        final outside = scroll.x < 0 || scroll.x > layout.maxScroll;
        final by = -delta.dy * (outside ? 0.42 : 1);
        scroll.x += by;
        _moved += by;
        _anchorTo = p.dy;
      case _Grab.putBack:
        final reach = phase.value == FilePhase.letters ? layout.height * 0.44 : layout.height * 0.3;
        final t = (p.dy - _start.dy) / reach;
        _pull = t < 0 ? t * 0.12 : math.min(t, 1);
      case _Grab.flick:
        _finger!.dx.jump(p.dx - _start.dx);
        _finger!.dy.jump((p.dy - _start.dy) * 0.4);
      case _Grab.none:
    }
    _wake();
  }

  void up(PointerEvent event, {bool cancelled = false}) {
    if (event.pointer != _pointer) return;
    _pointer = null;
    final velocity = _tracker!.getVelocity().pixelsPerSecond;
    final grab = _grab;
    _held = false;
    if (grab == null) {
      if (!cancelled) _tap(_start);
      _pressed = null;
    }
    switch (grab) {
      case _Grab.scroll:
        scroll.v = -velocity.dy.clamp(-5200.0, 5200.0);
      case _Grab.putBack:
        final go = !cancelled && (velocity.dy > 500 || ((_pull ?? 0) > 0.38 && velocity.dy > -300));
        final up = phase.value == FilePhase.folder && velocity.dy < -200;
        _pull = null;
        if (go) {
          putBack();
        } else if (up) {
          spread();
        }
      case _Grab.flick:
        final e = _finger!, far = e.dx.x;
        if (!cancelled && (far.abs() > 90 || (velocity.dx.abs() > 450 && velocity.dx * far > 0))) {
          e.leaving = far.sign;
          e.dx.v = velocity.dx.clamp(-2600, 2600);
          HapticFeedback.selectionClick();
          sounds.play(FileSound.flick);
        }
        _finger = null;
      case _Grab.none || null:
    }
    _grab = null;
    _wake();
  }

  _Grab _recognize(Offset total) {
    if (phase.value == FilePhase.drawer) return _Grab.scroll;
    final file = active!;
    if (composing.value || file.reading != null || file.held != null) {
      if (total.dy > total.dx.abs()) closeSheets();
      return _Grab.none;
    }
    if (total.dx.abs() > total.dy.abs()) {
      if (phase.value != FilePhase.letters) return _Grab.none;
      // Always the top one, even while the one before it is still on its way.
      final still = file.envelopes.where((e) => e.leaving == 0);
      if (!still.any((e) => _onEnvelope(e, _start))) return _Grab.none;
      _finger = still.first;
      return _Grab.flick;
    }
    return _Grab.putBack;
  }

  void _tap(Offset p) {
    switch (phase.value) {
      case FilePhase.drawer:
        // Touching a moving drawer stops it. It doesn't take anything out.
        if (_caught) return;
        final card = _cardAt(p);
        if (card != null) return seek(card);
        final i = _folderAt(p);
        if (i != null) open(i);
      case FilePhase.folder:
        final y = activeY;
        p.dy > y - 24 && p.dy < y + FileLayout.pocketOpen + FileLayout.pocketHeight ? spread() : putBack();
      case FilePhase.letters:
        _tapLetters(p);
    }
  }

  void _tapLetters(Offset p) {
    final file = active!;
    if (composing.value) {
      // The field above the note handles its own touches.
      if (sending == null && !noteRect.contains(p)) closeSheets();
      return;
    }
    if (file.reading != null || file.held != null) return closeSheets();
    for (final e in file.envelopes) {
      if (_onEnvelope(e, p)) return _read(e);
    }
    for (final (i, polaroid) in file.polaroids.indexed) {
      if (!hits(layout.polaroidPose(polaroid, i, activeY), FileLayout.polaroid, p)) continue;
      polaroid.held = true;
      HapticFeedback.lightImpact();
      sounds.play(FileSound.flick);
      return;
    }
    if (p.dy > activeY) putBack();
  }

  bool _onEnvelope(EnvelopeState e, Offset p) =>
      hits(layout.envelopePose(e, activeY, peek.x), FileLayout.envelope, p);

  Rect get noteRect => Rect.fromLTWH(
    (FileLayout.width - FileLayout.note.width) / 2,
    layout.noteTop,
    FileLayout.note.width,
    FileLayout.note.height,
  );

  /// "write", or "send", with room for a thumb.
  Rect get actionRect => Rect.fromLTWH(FileLayout.width - 104, layout.headerTop - 18, 104, 56);

  /// The folder under [p]. The ones further down lie in front.
  int? _folderAt(Offset p) {
    if (p.dx < 14 || p.dx > 379) return null;
    for (var i = contacts.length - 1; i >= 0; i--) {
      final y = folderY(i);
      if (p.dy > y + FileLayout.pocketFiled + FileLayout.pocketHeight) return null;
      if (p.dy >= y + (p.dx < 122 ? 0 : FileLayout.pocketFiled)) return i;
    }
    return null;
  }

  /// The first folder of the letter whose index tab is under [p].
  int? _cardAt(Offset p) {
    if (p.dx < 262) return null;
    for (var i = 0; i < contacts.length; i++) {
      if (!contacts[i].isFirst) continue;
      final y = folderY(i);
      if (p.dy >= y - math.max(0, cardGap(y)) - 2 && p.dy < y + FileLayout.pocketFiled) return i;
    }
    return null;
  }

  /// Runs the drawer to folder [i], just below the title.
  void seek(int i) {
    final to = layout.drawerTop + layout.folderOffset(i) - layout.headerTop - 48;
    _seek = to.clamp(0.0, layout.maxScroll);
    HapticFeedback.lightImpact();
    _wake();
  }

  // The clock.

  void _tick(Duration now) {
    final dt = _last == Duration.zero ? 1 / 60 : (now - _last).inMicroseconds / 1e6;
    _last = now;
    final busy = _step(math.min(dt, 1 / 24));
    notifyListeners();
    if (!busy) _ticker.stop();
  }

  bool _step(double dt) {
    var busy = _pointer != null;
    _since += dt;
    final pull = _pull;

    void go(Spring s, double target, (double, double) spring, [double eps = 0.001]) {
      s.step(target, dt, reduceMotion ? (spring.$1 * 1.5, 1) : spring);
      if (!s.settle(target, eps)) busy = true;
    }

    busy = _scrollDrawer(dt) || busy;
    busy = photos.step(dt) || busy;
    go(press, _pressed == null ? 0 : 7, (20, 0.6), 0.05);

    final at = phase.value;
    final home = at == FilePhase.drawer ? 1.0 : pull ?? 0;
    final gone = 1 - home;

    go(away, gone, pull != null ? ContactFilesMotion.follow : (gone > 0.5 ? ContactFilesMotion.clear : ContactFilesMotion.refill));
    go(tint, gone.clamp(0, 1), ContactFilesMotion.flood);
    final table = at == FilePhase.letters ? gone : 0.0;
    go(flood, table.clamp(0, 1), at == FilePhase.letters && pull == null ? ContactFilesMotion.flood : ContactFilesMotion.drain);
    go(title, (table * 1.4 - 0.4 * (pull != null ? 1 : 0)).clamp(0, 1), ContactFilesMotion.header);
    go(compose, composing.value ? 1 : 0, (11, 0.82));
    go(thump, 0, (26, 0.45), 0.002);

    final file = active;
    if (file == null) return busy;

    // The folder itself.
    final slot = slotY(file.index);
    final up = (at == FilePhase.letters ? layout.sunkY : layout.openY) - slot;
    go(lift, switch (at) {
      FilePhase.drawer => 0,
      _ => mix(up, 0, home),
    }, pull != null ? ContactFilesMotion.follow : switch (at) {
      FilePhase.drawer => ContactFilesMotion.fileBack,
      FilePhase.folder => ContactFilesMotion.lift,
      FilePhase.letters => ContactFilesMotion.sink,
    }, 0.05);
    go(sunk, table.clamp(0, 1), ContactFilesMotion.sink);
    final gap = switch (at) {
      FilePhase.drawer => FileLayout.pocketFiled,
      FilePhase.folder => FileLayout.pocketOpen,
      FilePhase.letters => FileLayout.pocketSunk,
    };
    go(pocket, mix(gap, FileLayout.pocketFiled, home), ContactFilesMotion.lift, 0.05);
    if (_landing && lift.x.abs() < 70) {
      _landing = false;
      HapticFeedback.mediumImpact();
      sounds.play(FileSound.drop);
    }

    final show = at == FilePhase.letters || (at == FilePhase.folder && _since > ContactFilesMotion.peekDelay);
    go(peek, show ? gone.clamp(0, 1) : 0, show ? ContactFilesMotion.peek : ContactFilesMotion.tuckIn);

    // The letters.
    final out = pull != null
        ? ContactFilesMotion.follow
        : (at == FilePhase.letters ? ContactFilesMotion.fan : ContactFilesMotion.tuckIn);
    for (final (i, e) in file.envelopes.toList().indexed) {
      if (at == FilePhase.letters && _since < i * ContactFilesMotion.fanStagger) {
        busy = true;
      } else {
        go(e.out, table, out);
      }
      busy = _stepEnvelope(file, e, i, dt, go) || busy;
    }
    for (final (i, p) in file.polaroids.indexed) {
      if (at == FilePhase.letters && _since < ContactFilesMotion.polaroidDelay + (1 - i) * 0.05) {
        busy = true;
      } else {
        go(p.out, table, out);
      }
      go(p.hold, p.held ? 1 : 0, (11, 0.8));
    }
    busy = _stepSending(dt) || busy;

    final held = composing.value || file.held != null || file.envelopes.any((e) => e.open || (e.read > 0.3 && e.stamp < 1));
    go(dim, held ? 1 : 0, (9, 1));

    if (at == FilePhase.drawer && lift.x == 0 && peek.x == 0 && file.envelopes.every((e) => e.out.x == 0 && !e.busy)) {
      active = null;
    }
    darkRoom.value = flood.x > 0.5 && file.contact.colors.onFlood.computeLuminance() > 0.5;
    return busy;
  }

  bool _stepEnvelope(
    ContactFile file,
    EnvelopeState e,
    int i,
    double dt,
    void Function(Spring, double, (double, double), [double]) go,
  ) {
    var busy = false;
    go(e.place, i.toDouble(), ContactFilesMotion.reorder);
    if (e.leaving != 0) {
      busy = true;
      e.dx.step(e.leaving * 335, dt, (17, 0.9));
      e.dy.step(-14, dt, (12, 1));
      if (e.dx.x.abs() > 290) {
        e.leaving = 0;
        file.envelopes
          ..remove(e)
          ..add(e);
      }
    } else if (e != _finger) {
      go(e.dx, 0, ContactFilesMotion.reorder, 0.05);
      go(e.dy, 0, ContactFilesMotion.reorder, 0.05);
    }

    if (e.open && e.read < 1) {
      final before = e.read;
      e.read = math.min(1, e.read + dt / ContactFilesMotion.readLength * (reduceMotion ? 2.5 : 1));
      if (before < 0.33 && e.read >= 0.33) sounds.play(FileSound.flap);
      busy = true;
    } else if (!e.open && e.read > 0) {
      e.read = math.max(0, e.read - dt / ContactFilesMotion.readLength * ContactFilesMotion.readBackwards);
      busy = true;
    }
    if (e.open && e.read == 1 && e.ink < 1) {
      if (e.ink == 0) sounds.play(FileSound.pen);
      e.ink = math.min(1, e.ink + dt / _penTime(e.letter.body));
      if (e.ink == 1) sounds.stop(FileSound.pen);
      busy = true;
    }
    if (e.read == 0 && e.stamp < 1) {
      e.stamp = math.min(1, e.stamp + dt / ContactFilesMotion.stamp);
      busy = true;
      if (e.stamp == 1) {
        thump.v = -2.2;
        HapticFeedback.mediumImpact();
        sounds.play(FileSound.stamp);
      }
    }
    return busy;
  }

  double _penTime(String text) => math.min(ContactFilesMotion.pen, 0.45 + text.length * 0.013);

  bool _stepSending(double dt) {
    if (sending == null) return false;
    if (sendInk < 1) {
      sendInk = math.min(1, sendInk + dt / _penTime(sending!));
      if (sendInk == 1) sounds.stop(FileSound.pen);
    } else if ((_sendRest -= dt) <= 0) {
      _seal();
    }
    return true;
  }

  bool _scrollDrawer(double dt) {
    final max = layout.maxScroll;
    var busy = false;
    if (_held) {
      _speed += (_moved / dt - _speed) * (1 - math.exp(-dt * 20));
      _moved = 0;
      busy = true;
    } else if (_seek != null) {
      scroll.step(_seek!, dt, ContactFilesMotion.seek);
      if (scroll.settle(_seek!, 0.2)) _seek = null;
      _speed = scroll.v;
      busy = true;
    } else {
      final edge = scroll.x < 0 ? 0.0 : (scroll.x > max ? max : null);
      if (edge != null) {
        scroll.step(edge, dt, ContactFilesMotion.bounce);
        scroll.settle(edge, 0.1);
      } else {
        scroll.x += scroll.v * dt;
        scroll.v *= math.exp(-ContactFilesMotion.friction * dt);
        if (scroll.v.abs() < 5) scroll.v = 0;
      }
      _speed = scroll.v;
      busy = scroll.v != 0;
    }

    final to = reduceMotion ? 0.0 : (_speed.abs() / ContactFilesMotion.stretchSpeed).clamp(0.0, 1.0);
    stretch.step(to, dt, ContactFilesMotion.stretch);
    if (!(to < 0.004 && stretch.settle(0, 0.002))) busy = true;
    if (stretch.x == 0) {
      anchor = _anchorTo;
    } else {
      anchor += (_anchorTo - anchor) * (1 - math.exp(-dt * 10));
    }

    // One tick for every folder that runs past.
    _tickAge += dt;
    final line = (scroll.x / FileLayout.pitch).floor();
    if (line != _line) {
      _line = line;
      if (_tickAge > 0.045 && scroll.x > 0 && scroll.x < max) {
        _tickAge = 0;
        HapticFeedback.selectionClick();
        sounds.play(FileSound.tick, volume: 0.45 + 0.55 * to);
      }
    }
    return busy;
  }
}
