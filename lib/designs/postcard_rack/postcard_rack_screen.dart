import 'dart:async';
import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_animate/flutter_animate.dart';

import 'model/postcard.dart';
import 'model/rack_scene.dart';
import 'model/space.dart';
import 'motion.dart';
import 'showcase.dart';
import 'sounds.dart';
import 'theme.dart';
import 'widgets/header_haze.dart';
import 'widgets/open_card_painter.dart';
import 'widgets/put_back_button.dart';
import 'widgets/rack_painter.dart';
import 'widgets/status_pill.dart';
import 'widgets/wall.dart';

/// A revolving postcard rack. Spin it, take a card out, turn it over to read
/// the note, and put it back.
class PostcardRackScreen extends StatefulWidget {
  const PostcardRackScreen({super.key});

  @override
  State<PostcardRackScreen> createState() => _PostcardRackScreenState();
}

class _PostcardRackScreenState extends State<PostcardRackScreen> with TickerProviderStateMixin {
  final _sounds = PostcardRackSounds();
  late final RackScene _scene;
  bool _built = false;
  bool _ready = false;

  /// What the finger is doing with the open card, once it is clear.
  Axis? _axis;
  bool _stoppedRack = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_built) return;
    _built = true;
    _scene = RackScene(this, sounds: _sounds, reduceMotion: MediaQuery.disableAnimationsOf(context));
    unawaited(_sounds.load());
    unawaited(_open());
  }

  Future<void> _open() async {
    await _scene.deck.prepare();
    if (!mounted) return;
    setState(() => _ready = true);
    _scene.enter();
  }

  @override
  void dispose() {
    _scene.dispose();
    _sounds.dispose();
    super.dispose();
  }

  bool get _browsing => _scene.phase.value == RackPhase.browsing;

  void _down(DragDownDetails d) {
    _axis = null;
    _stoppedRack = _browsing && _scene.grab();
  }

  void _update(DragUpdateDetails d) {
    if (_browsing) return _scene.dragBy(d.delta.dx);
    if (_scene.phase.value != RackPhase.open) return;
    _axis ??= d.delta.dx.abs() >= d.delta.dy.abs() ? Axis.horizontal : Axis.vertical;
    if (_axis == Axis.horizontal) {
      _scene.flipBy(d.delta.dx);
    } else {
      _scene.pullBy(d.delta.dy);
    }
  }

  void _end(Offset velocity) {
    if (_browsing) {
      _scene.release(velocity.dx);
    } else if (_axis == Axis.horizontal) {
      _scene.flipRelease(velocity.dx);
    } else if (_axis == Axis.vertical) {
      _scene.pullRelease(velocity.dy);
    }
    _axis = null;
  }

  void _tap(TapUpDetails d) {
    if (_browsing) {
      _scene.release(0);
      // Touching a spinning rack stops it. It doesn't pick a card.
      if (_stoppedRack) return;
      final card = _scene.cardAt(d.localPosition);
      if (card != null) _scene.takeOut(card);
    } else if (_scene.outContains(d.localPosition)) {
      _scene.turnOver();
    } else {
      _scene.putBack();
    }
  }

  @override
  Widget build(BuildContext context) {
    final size = MediaQuery.sizeOf(context);
    final padding = MediaQuery.paddingOf(context);
    final headerTop = math.max(size.height * 0.073, padding.top + 14);
    _scene
      ..camera = RackCamera(size, clear: headerTop + 129)
      ..pixelRatio = MediaQuery.devicePixelRatioOf(context);

    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle.dark.copyWith(statusBarColor: Colors.transparent),
      child: Scaffold(
        backgroundColor: PostcardRackColors.wall,
        body: Stack(
          fit: StackFit.expand,
          children: [
            const RepaintBoundary(child: Wall()),
            Listener(
              onPointerDown: (e) => _scene.press(e.localPosition),
              onPointerMove: (e) => _scene.press(e.localPosition),
              onPointerUp: (_) => _scene.press(null),
              onPointerCancel: (_) => _scene.press(null),
              child: GestureDetector(
                key: PostcardRackKeys.rack,
                behavior: HitTestBehavior.opaque,
                onPanDown: _down,
                onPanUpdate: _update,
                onPanEnd: (d) => _end(d.velocity.pixelsPerSecond),
                onPanCancel: () {
                  if (_browsing) _scene.release(0);
                },
                onTapUp: _tap,
                child: AnimatedOpacity(
                  opacity: _ready ? 1 : 0,
                  duration: PostcardRackMotion.label * 2,
                  child: _Rack(scene: _scene),
                ),
              ),
            ),
            Align(
              alignment: Alignment.topCenter,
              child: HeaderHaze(height: headerTop + 146),
            ),
            ..._slots(),
            Positioned(
              left: PostcardRackSpace.side,
              right: PostcardRackSpace.side,
              top: headerTop,
              child: _ready ? _Header(scene: _scene) : const SizedBox.shrink(),
            ),
            IgnorePointer(
              child: RepaintBoundary(child: CustomPaint(painter: OpenCardPainter(_scene))),
            ),
            Align(
              alignment: const Alignment(0, 0.885),
              child: ValueListenableBuilder(
                valueListenable: _scene.phase,
                builder: (context, phase, _) => PutBackButton(
                  key: PostcardRackKeys.putBack,
                  visible: phase == RackPhase.open,
                  onTap: _scene.putBack,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  /// Marks where the cards on the front side rest, for screen readers and the
  /// showcase. Touches go through to the rack itself.
  List<Widget> _slots() {
    const reach = RackSize.half + RackSize.depth - 14;
    return [
      for (var i = 0; i < cardsPerSide; i++)
        Positioned.fromRect(
          rect: Rect.fromCenter(
            center: _scene.camera.project(
              turn((
                x: (i.isEven ? -1 : 1) * RackSize.half / 2,
                y: RackSize.tiers[i ~/ 2] - 56,
                z: reach,
              ), RackSize.restYaw),
            ),
            width: 84 * _scene.camera.scale,
            height: 116 * _scene.camera.scale,
          ),
          child: IgnorePointer(
            key: PostcardRackKeys.slot(i),
            child: ValueListenableBuilder(
              valueListenable: _scene.status,
              builder: (context, _, _) {
                final card = _scene.frontSide * cardsPerSide + i;
                return Semantics(
                  button: true,
                  label: 'Postcard from ${postcards[card].place}',
                  onTap: () => _scene.takeOut(card),
                );
              },
            ),
          ),
        ),
    ];
  }
}

/// The rack, going out of focus while a card is held up in front of it.
class _Rack extends StatelessWidget {
  const _Rack({required this.scene});

  final RackScene scene;

  @override
  Widget build(BuildContext context) {
    final rack = RepaintBoundary(
      child: CustomPaint(painter: RackPainter(scene), size: Size.infinite, isComplex: true),
    );
    return ListenableBuilder(
      listenable: scene.card,
      builder: (context, child) {
        final blur = scene.fly * 4.2 * scene.camera.scale;
        return ImageFiltered(
          enabled: blur > 0.05,
          imageFilter: ui.ImageFilter.blur(sigmaX: blur, sigmaY: blur, tileMode: TileMode.decal),
          child: child,
        );
      },
      child: rack,
    );
  }
}

class _Header extends StatelessWidget {
  const _Header({required this.scene});

  final RackScene scene;

  @override
  Widget build(BuildContext context) {
    final children = <Widget>[
      Text('TRAVEL JOURNAL / PHOTO MEMORIES', style: PostcardRackText.eyebrow),
      const SizedBox(height: 6),
      Text('Postcard Rack', style: PostcardRackText.title),
      const SizedBox(height: 14),
      StatusPill(status: scene.status),
    ];
    return IgnorePointer(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: MediaQuery.disableAnimationsOf(context)
            ? children
            : children
                  .animate(interval: 45.ms)
                  .fadeIn(duration: PostcardRackMotion.enter * 0.6, curve: Curves.easeOut)
                  .moveY(begin: 10, end: 0, duration: PostcardRackMotion.enter * 0.8, curve: Curves.easeOutCubic),
      ),
    );
  }
}
