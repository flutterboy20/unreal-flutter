import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/physics.dart';
import 'package:flutter/services.dart';
import 'package:flutter_animate/flutter_animate.dart';

import 'entries.dart';
import 'motion.dart';
import 'showcase.dart';
import 'theme.dart';
import 'widgets/add_dream_footer.dart';
import 'widgets/book_stage.dart';
import 'widgets/calendar_sheet.dart';
import 'widgets/expanded_page.dart';
import 'widgets/journal_header.dart';
import 'widgets/title_swap.dart';

/// Dream journal: a closed notebook that opens in 3D into a spread of dreams.
/// Tap the book to open it, drag the upper page down to turn back a night,
/// tap the page to lift it out, drag it down to drop it back, swipe the
/// calendar down to shut the book.
class DreamJournalScreen extends StatefulWidget {
  const DreamJournalScreen({super.key});

  @override
  State<DreamJournalScreen> createState() => _DreamJournalScreenState();
}

class _DreamJournalScreenState extends State<DreamJournalScreen> with TickerProviderStateMixin {
  late final _open = AnimationController(vsync: this, duration: DreamJournalMotion.open)
    ..addStatusListener(_onOpenStatus);
  late final _flip = AnimationController(vsync: this, duration: DreamJournalMotion.flip);
  late final _type = AnimationController(vsync: this, duration: DreamJournalMotion.typewriter);
  late final _expand = AnimationController(vsync: this, duration: DreamJournalMotion.expand);
  late final _drag = AnimationController.unbounded(vsync: this);
  late final _ambient = AnimationController(vsync: this, duration: DreamJournalMotion.ambient);

  final _rootKey = GlobalKey();
  final _stageKey = GlobalKey();

  int _index = 0;

  /// A page is mid-turn. Forward turns back a night (upper page folds down).
  bool _turning = false;
  bool _forward = true;
  double _flipSpan = 400;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _syncAmbient();
  }

  @override
  void dispose() {
    _open.dispose();
    _flip.dispose();
    _type.dispose();
    _expand.dispose();
    _drag.dispose();
    _ambient.dispose();
    super.dispose();
  }

  bool get _reduceMotion => MediaQuery.disableAnimationsOf(context);

  /// The idle float and sheen only show on the closed book.
  void _syncAmbient() {
    final run = !_reduceMotion && _open.value < 1;
    if (run && !_ambient.isAnimating) {
      _ambient.repeat();
    } else if (!run && _ambient.isAnimating) {
      _ambient.stop();
    }
  }

  void _onOpenStatus(AnimationStatus status) {
    if (status == AnimationStatus.completed) {
      _type.forward(from: 0);
    }
    _syncAmbient();
  }

  bool get _isOpen => _open.status == AnimationStatus.completed;
  bool get _canTurn => _isOpen && _expand.value == 0 && !_flip.isAnimating;

  void _onBookTap() {
    if (_open.value == 0 && !_open.isAnimating) {
      HapticFeedback.mediumImpact();
      _open.forward();
    } else if (_canTurn && !_turning) {
      HapticFeedback.lightImpact();
      _drag.value = 0;
      _expand.forward();
    }
  }

  void _closeBook() {
    if (!_isOpen || _expand.value > 0 || _turning) return;
    HapticFeedback.lightImpact();
    _open.reverse();
  }

  // Page turning, driven by a vertical drag on the book.

  void _onTurnStart(DragStartDetails _) {
    final stage = _stageKey.currentContext?.findRenderObject() as RenderBox?;
    if (stage != null) _flipSpan = BookStage.upperPageRect(stage.size).height * 1.7;
  }

  void _onTurnUpdate(DragUpdateDetails d) {
    if (!_turning) {
      if (!_canTurn || d.delta.dy == 0) return;
      final forward = d.delta.dy > 0;
      if (forward && _index >= dreamEntries.length - 1) return;
      if (!forward && _index == 0) return;
      HapticFeedback.selectionClick();
      setState(() {
        _turning = true;
        _forward = forward;
      });
      _flip.value = forward ? 0 : 1;
    }
    _flip.value += d.delta.dy / _flipSpan;
  }

  void _onTurnEnd(DragEndDetails d) {
    if (!_turning) return;
    final v = d.primaryVelocity ?? 0;
    final double target;
    if (_forward) {
      target = _flip.value > 0.35 || v > 500 ? 1 : 0;
    } else {
      target = _flip.value < 0.65 || v < -500 ? 0 : 1;
    }
    _settleTurn(target, fromDrag: true);
  }

  void _turnToToday() {
    if (!_canTurn || _turning || _index == 0) return;
    setState(() {
      _turning = true;
      _forward = false;
    });
    _flip.value = 1;
    _settleTurn(0, fromDrag: false);
  }

  void _settleTurn(double target, {required bool fromDrag}) {
    final distance = (target - _flip.value).abs();
    _flip
        .animateTo(
          target,
          duration: DreamJournalMotion.flip * (fromDrag ? math.max(distance, 0.35) : 1),
          curve: fromDrag ? Curves.easeOutCubic : DreamJournalMotion.flipCurve,
        )
        .then((_) {
          if (!mounted) return;
          final committed = _forward ? target == 1 : target == 0;
          if (committed) HapticFeedback.lightImpact();
          setState(() {
            if (committed) _index += _forward ? 1 : -1;
            _turning = false;
          });
          if (committed && _forward) _type.forward(from: 0);
        });
  }

  // Expanded page, dragged down to drop it back into the book.

  void _onCardDrag(DragUpdateDetails d) {
    if (_expand.value < 1) return;
    // Pulling up past rest only gives a little.
    final dy = d.delta.dy;
    _drag.value = math.max(-30, _drag.value + (_drag.value + dy < 0 ? dy * 0.3 : dy));
  }

  void _onCardDragEnd(DragEndDetails d) {
    final v = d.primaryVelocity ?? 0;
    if (_drag.value > 110 || v > 800) {
      HapticFeedback.lightImpact();
      _expand.reverse().then((_) => _drag.value = 0);
    } else {
      _drag.animateWith(SpringSimulation(DreamJournalMotion.spring, _drag.value, 0, v));
    }
  }

  Rect? _upperPageRect() {
    final stage = _stageKey.currentContext?.findRenderObject() as RenderBox?;
    final root = _rootKey.currentContext?.findRenderObject() as RenderBox?;
    if (stage == null || root == null || !stage.hasSize) return null;
    final origin = stage.localToGlobal(Offset.zero, ancestor: root);
    return BookStage.upperPageRect(stage.size).shift(origin);
  }

  @override
  Widget build(BuildContext context) {
    final padding = MediaQuery.paddingOf(context);
    final top = math.max(padding.top, 47.0);

    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle.light,
      child: Scaffold(
        backgroundColor: DreamJournalColors.background,
        body: Stack(
          key: _rootKey,
          children: [
            Column(
              children: [
                SizedBox(height: top + 14),
                _fadeWithExpand(const JournalHeader()),
                SizedBox(
                  height: 93,
                  child: Padding(
                    padding: const EdgeInsets.only(top: 22),
                    child: AnimatedBuilder(
                      animation: Listenable.merge([_open, _expand]),
                      builder: (_, _) => Opacity(
                        opacity: 1 - _expand.value,
                        child: TitleSwap(open: _open.value),
                      ),
                    ),
                  ),
                ),
                Expanded(child: _book()),
                SizedBox(height: 180, child: _footer()),
              ],
            ).animate().fadeIn(duration: DreamJournalMotion.enter, curve: DreamJournalMotion.enterCurve),
            _expandedCard(),
          ],
        ),
      ),
    );
  }

  Widget _fadeWithExpand(Widget child) => AnimatedBuilder(
    animation: _expand,
    builder: (_, child) => Opacity(opacity: 1 - _expand.value, child: child),
    child: child,
  );

  Widget _book() {
    return GestureDetector(
      key: DreamJournalKeys.book,
      behavior: HitTestBehavior.opaque,
      onTap: _onBookTap,
      onVerticalDragStart: _onTurnStart,
      onVerticalDragUpdate: _onTurnUpdate,
      onVerticalDragEnd: _onTurnEnd,
      child: KeyedSubtree(
        key: _stageKey,
        child: RepaintBoundary(
          child: AnimatedBuilder(
            animation: Listenable.merge([_open, _ambient, _flip, _type, _expand]),
            builder: (_, _) {
              final a = _ambient.value;
              final leaf = _turning ? dreamEntries[_forward ? _index : _index - 1] : null;
              final upper = dreamEntries[_turning && _forward ? _index + 1 : _index];
              return BookStage(
                open: _open.value,
                idle: (a * DreamJournalMotion.floatCycles) % 1,
                sheen: (a * DreamJournalMotion.sheenCycles) % 1,
                twinkle: (a * DreamJournalMotion.twinkleCycles) % 1,
                upper: upper,
                upperReveal: _turning ? (_forward ? 0 : 1) : _type.value,
                leaf: leaf,
                leafTurn: _flip.value,
                hideUpper: _expand.value > 0,
                opacity: 1 - _expand.value,
              );
            },
          ),
        ),
      ),
    );
  }

  Widget _footer() {
    return AnimatedBuilder(
      animation: Listenable.merge([_open, _expand]),
      builder: (_, _) {
        final t = _open.value;
        final out = DreamJournalMotion.footerOut.transform(t);
        final into = DreamJournalMotion.footerIn.transform(t);
        return Stack(
          clipBehavior: Clip.none,
          children: [
            if (out < 1)
              Positioned(
                left: 0,
                right: 0,
                bottom: 37,
                child: Transform.translate(
                  offset: Offset(0, 60 * out),
                  child: Opacity(
                    opacity: 1 - out,
                    child: IgnorePointer(
                      ignoring: t > 0,
                      child: AddDreamFooter(onType: _onBookTap),
                    ),
                  ),
                ),
              ),
            if (into > 0)
              Positioned(
                left: 0,
                right: 0,
                bottom: 0,
                child: Transform.translate(
                  offset: Offset(0, (DreamJournalSpace.sheetHeight + 20) * (1 - into) + 40 * _expand.value),
                  child: Opacity(
                    opacity: 1 - _expand.value,
                    child: CalendarSheet(
                      appear: into,
                      selected: dreamEntries[_index].weekday,
                      onToday: _turnToToday,
                      onDismiss: _closeBook,
                    ),
                  ),
                ),
              ),
          ],
        );
      },
    );
  }

  Widget _expandedCard() {
    return AnimatedBuilder(
      animation: Listenable.merge([_expand, _drag]),
      builder: (context, _) {
        final e = _expand.value;
        if (e == 0) return const SizedBox.shrink();
        final from = _upperPageRect();
        if (from == null) return const SizedBox.shrink();
        final size = MediaQuery.sizeOf(context);
        final to = Rect.fromLTRB(0, math.max(MediaQuery.paddingOf(context).top, 47.0) + 4, size.width, size.height);
        final p = DreamJournalMotion.expandCurve.transform(e);
        final drag = _drag.value * e;
        final rect = Rect.lerp(from, to, p)!.shift(Offset(0, drag));
        return Positioned.fromRect(
          rect: rect,
          child: GestureDetector(
            key: DreamJournalKeys.expanded,
            behavior: HitTestBehavior.opaque,
            onVerticalDragUpdate: _onCardDrag,
            onVerticalDragEnd: _onCardDragEnd,
            child: Transform.scale(
              scale: 1 - (drag.clamp(0, 400) / 2600),
              alignment: Alignment.topCenter,
              child: ExpandedPage(entry: dreamEntries[_index], progress: p),
            ),
          ),
        );
      },
    );
  }
}
