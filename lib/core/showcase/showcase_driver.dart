import 'package:flutter/gestures.dart';
import 'package:flutter/widgets.dart';

/// A scripted demo of a design, e.g.
///
/// ```dart
/// Future<void> showcase(ShowcaseDriver d) async {
///   await d.wait(800);
///   await d.tap(ShowcaseKeys.cta);
///   await d.scroll(ShowcaseKeys.list, 320);
/// }
/// ```
typedef ShowcaseScript = Future<void> Function(ShowcaseDriver d);

class ShowcaseCancelled implements Exception {
  const ShowcaseCancelled();
}

/// Where the scripted finger is, in global logical pixels.
@immutable
class ShowcasePointer {
  const ShowcasePointer(this.position, {required this.down, this.second});

  final Offset position;
  final bool down;

  /// Second finger during a two-finger gesture (pinch).
  final Offset? second;
}

/// Drives a design with real pointer events, so ripples, gesture detectors,
/// scroll physics and flings behave exactly as they do under a finger.
/// Targets are found by widget [Key].
class ShowcaseDriver {
  ShowcaseDriver({required this._viewId});

  final int Function() _viewId;
  final _clock = Stopwatch()..start();
  bool _cancelled = false;

  /// Synthetic pointer ids stay far away from real touches.
  static int _nextPointer = 900000;

  /// Drives the touch indicator. Null when the finger is lifted away.
  final pointer = ValueNotifier<ShowcasePointer?>(null);

  void cancel() => _cancelled = true;

  void dispose() => pointer.dispose();

  Future<void> wait(int ms) async {
    _check();
    await Future<void>.delayed(Duration(milliseconds: ms));
    _check();
  }

  bool exists(Key key) => _find(key) != null;

  /// On-screen bounds of the widget with [key], including transforms.
  Rect rectOf(Key key) {
    _check();
    final box = _find(key)?.findRenderObject();
    if (box is! RenderBox || !box.attached || !box.hasSize) {
      throw StateError('Showcase: no laid-out widget with key $key');
    }
    return MatrixUtils.transformRect(
      box.getTransformTo(null),
      Offset.zero & box.size,
    );
  }

  Future<void> tap(Key key, {Alignment at = Alignment.center}) =>
      tapAt(at.withinRect(rectOf(key)));

  Future<void> tapAt(Offset position) async {
    await _approach(position);
    final p = _down(position);
    await wait(90);
    _up(p, position);
    await _lift();
  }

  /// A tap without the hover before and after it, for typing on a keyboard.
  /// The finger stays visible between taps; clear [pointer] when done.
  Future<void> quickTap(Key key, {int holdMs = 60, int gapMs = 60}) async {
    final position = rectOf(key).center;
    final p = _down(position);
    await wait(holdMs);
    _up(p, position);
    await wait(gapMs);
  }

  Future<void> longPress(Key key, {int holdMs = 650}) async {
    final position = rectOf(key).center;
    await _approach(position);
    final p = _down(position);
    await wait(holdMs);
    _up(p, position);
    await _lift();
  }

  /// Presses, moves by [delta] over [ms] and releases. The default curve ends
  /// slowly, so scrollables settle without a fling.
  Future<void> drag(
    Key key,
    Offset delta, {
    int ms = 450,
    Curve curve = Curves.easeInOut,
    Alignment from = Alignment.center,
    int holdMs = 0,
  }) => dragAt(from.withinRect(rectOf(key)), delta, ms: ms, curve: curve, holdMs: holdMs);

  /// A quick drag that releases at speed, so it flings.
  Future<void> swipe(Key key, Offset delta, {int ms = 180}) =>
      drag(key, delta, ms: ms, curve: Curves.easeIn);

  /// Scrolls the content of [key] by [dy]; positive reveals content below.
  Future<void> scroll(Key key, double dy, {int ms = 600}) =>
      drag(key, Offset(0, -dy), ms: ms);

  Future<void> dragAt(
    Offset from,
    Offset delta, {
    int ms = 450,
    Curve curve = Curves.easeInOut,
    int holdMs = 0,
  }) async {
    await _approach(from);
    final p = _down(from);
    if (holdMs > 0) await wait(holdMs);
    await wait(60);
    const frameMs = 16;
    final steps = (ms / frameMs).ceil().clamp(1, 1000);
    var last = from;
    for (var i = 1; i <= steps; i++) {
      final next = from + delta * curve.transform(i / steps);
      _send(
        PointerMoveEvent(
          viewId: _viewId(),
          timeStamp: _clock.elapsed,
          pointer: p,
          device: p,
          kind: PointerDeviceKind.touch,
          position: next,
          delta: next - last,
        ),
      );
      pointer.value = ShowcasePointer(next, down: true);
      last = next;
      await wait(frameMs);
    }
    _up(p, last);
    await _lift();
  }

  /// Two fingers placed around [center] at [fromSpan] apart (along [angle],
  /// radians from horizontal) move to [toSpan] apart over [ms], then lift.
  /// A smaller [toSpan] pinches in, a larger one spreads out.
  Future<void> pinch(
    Offset center, {
    required double fromSpan,
    required double toSpan,
    double angle = -0.9,
    int ms = 700,
    Curve curve = Curves.easeInOut,
  }) async {
    final dir = Offset.fromDirection(angle);
    Offset a(double span) => center - dir * (span / 2);
    Offset b(double span) => center + dir * (span / 2);
    pointer.value = ShowcasePointer(
      a(fromSpan),
      down: false,
      second: b(fromSpan),
    );
    await wait(260);
    final p1 = _down(a(fromSpan));
    final p2 = _down(b(fromSpan));
    pointer.value = ShowcasePointer(
      a(fromSpan),
      down: true,
      second: b(fromSpan),
    );
    await wait(60);
    const frameMs = 16;
    final steps = (ms / frameMs).ceil().clamp(1, 1000);
    var lastSpan = fromSpan;
    for (var i = 1; i <= steps; i++) {
      final span = fromSpan + (toSpan - fromSpan) * curve.transform(i / steps);
      for (final (id, pos, prev) in [
        (p1, a(span), a(lastSpan)),
        (p2, b(span), b(lastSpan)),
      ]) {
        _send(
          PointerMoveEvent(
            viewId: _viewId(),
            timeStamp: _clock.elapsed,
            pointer: id,
            device: id,
            kind: PointerDeviceKind.touch,
            position: pos,
            delta: pos - prev,
          ),
        );
      }
      pointer.value = ShowcasePointer(a(span), down: true, second: b(span));
      lastSpan = span;
      await wait(frameMs);
    }
    _up(p1, a(lastSpan));
    _up(p2, b(lastSpan));
    pointer.value = ShowcasePointer(
      a(lastSpan),
      down: false,
      second: b(lastSpan),
    );
    await _lift();
  }

  /// Shows the finger hovering before it presses, so viewers can follow it.
  Future<void> _approach(Offset position) async {
    pointer.value = ShowcasePointer(position, down: false);
    await wait(220);
  }

  Future<void> _lift() async {
    await wait(120);
    pointer.value = null;
    await wait(150);
  }

  int _down(Offset position) {
    _check();
    final p = _nextPointer++;
    final viewId = _viewId();
    _send(
      PointerAddedEvent(
        viewId: viewId,
        timeStamp: _clock.elapsed,
        kind: PointerDeviceKind.touch,
        device: p,
        position: position,
      ),
    );
    _send(
      PointerDownEvent(
        viewId: viewId,
        timeStamp: _clock.elapsed,
        pointer: p,
        device: p,
        kind: PointerDeviceKind.touch,
        position: position,
      ),
    );
    pointer.value = ShowcasePointer(position, down: true);
    return p;
  }

  void _up(int p, Offset position) {
    final viewId = _viewId();
    _send(
      PointerUpEvent(
        viewId: viewId,
        timeStamp: _clock.elapsed,
        pointer: p,
        device: p,
        kind: PointerDeviceKind.touch,
        position: position,
      ),
    );
    _send(
      PointerRemovedEvent(
        viewId: viewId,
        timeStamp: _clock.elapsed,
        kind: PointerDeviceKind.touch,
        device: p,
        position: position,
      ),
    );
    pointer.value = ShowcasePointer(position, down: false);
  }

  void _send(PointerEvent event) =>
      GestureBinding.instance.handlePointerEvent(event);

  void _check() {
    if (_cancelled) throw const ShowcaseCancelled();
  }

  Element? _find(Key key) {
    Element? found;
    void visit(Element element) {
      if (found != null) return;
      if (element.widget.key == key) {
        found = element;
        return;
      }
      element.visitChildren(visit);
    }

    WidgetsBinding.instance.rootElement?.visitChildren(visit);
    return found;
  }
}
