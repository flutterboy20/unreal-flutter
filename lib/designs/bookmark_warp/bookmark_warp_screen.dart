import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'motion.dart';
import 'showcase.dart';
import 'theme.dart';
import 'widgets/warp_images.dart';
import 'widgets/warp_layout.dart';
import 'widgets/warp_scene_painter.dart';

/// Intro for a visual bookmarking app: the logo zooms into black, saved
/// images pile into a collage, then warp into the bookmark.
class BookmarkWarpScreen extends StatefulWidget {
  const BookmarkWarpScreen({super.key});

  @override
  State<BookmarkWarpScreen> createState() => _BookmarkWarpScreenState();
}

class _BookmarkWarpScreenState extends State<BookmarkWarpScreen> with TickerProviderStateMixin {
  late final _timeline = AnimationController(vsync: this, duration: BookmarkWarpMotion.total);
  late final _save = AnimationController(vsync: this, duration: BookmarkWarpMotion.save);
  late final _breathe = AnimationController(vsync: this, duration: BookmarkWarpMotion.breathe);
  final _images = WarpImages();
  Timer? _autoSave;
  bool _saved = false;
  bool _done = false;

  static final _pause =
      (BookmarkWarpMotion.lead + BookmarkWarpMotion.savePause) / BookmarkWarpMotion.total.inMilliseconds;

  @override
  void initState() {
    super.initState();
    _start();
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _images.load(createLocalImageConfiguration(context));
  }

  void _start() {
    _timeline.animateTo(_pause).then((_) {
      if (!mounted || _saved) return;
      _autoSave = Timer(BookmarkWarpMotion.autoSave, _onSave);
    });
  }

  void _onSave() {
    if (_saved) return;
    _autoSave?.cancel();
    HapticFeedback.mediumImpact();
    setState(() => _saved = true);
    _save.forward(from: 0);
    _timeline.forward().then((_) {
      if (!mounted) return;
      setState(() => _done = true);
      if (!MediaQuery.disableAnimationsOf(context)) _breathe.repeat(reverse: true);
    });
  }

  void _replay() {
    if (!_done) return;
    HapticFeedback.lightImpact();
    setState(() {
      _done = false;
      _saved = false;
    });
    _breathe
      ..stop()
      ..value = 0;
    _save.value = 0;
    _timeline.value = 0;
    _start();
  }

  @override
  void dispose() {
    _autoSave?.cancel();
    _timeline.dispose();
    _save.dispose();
    _breathe.dispose();
    _images.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle.light,
      child: Scaffold(
        backgroundColor: BookmarkWarpColors.background,
        body: LayoutBuilder(
          builder: (context, constraints) {
            final g = WarpGeometry(constraints.biggest);
            final hero = g.cardRectAt(collage.first, BookmarkWarpMotion.savePause);
            final icon = Rect.fromCenter(
              center: g.iconCenter(BookmarkWarpMotion.sceneEnd),
              width: g.iconSize.width * 1.8,
              height: g.iconSize.height * 1.6,
            );
            return Stack(
              children: [
                Positioned.fill(
                  child: RepaintBoundary(
                    child: CustomPaint(
                      painter: WarpScenePainter(
                        timeline: _timeline,
                        save: _save,
                        breathe: _breathe,
                        images: _images,
                      ),
                    ),
                  ),
                ),
                if (!_saved)
                  Positioned.fromRect(
                    rect: hero,
                    child: GestureDetector(
                      key: BookmarkWarpKeys.heroCard,
                      behavior: HitTestBehavior.opaque,
                      onTap: _onSave,
                    ),
                  ),
                if (_done)
                  Positioned.fromRect(
                    rect: icon,
                    child: GestureDetector(
                      key: BookmarkWarpKeys.bookmark,
                      behavior: HitTestBehavior.opaque,
                      onTap: _replay,
                    ),
                  ),
              ],
            );
          },
        ),
      ),
    );
  }
}
