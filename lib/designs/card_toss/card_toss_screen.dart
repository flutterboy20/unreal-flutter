import 'dart:async';
import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:google_fonts/google_fonts.dart';

import 'model/deck.dart';
import 'model/wallet.dart';
import 'showcase.dart';
import 'sounds.dart';
import 'theme.dart';
import 'widgets/card_print.dart';
import 'widgets/header.dart';
import 'widgets/silk.dart';
import 'widgets/stack_painter.dart';

/// A stack of bank cards. Flick the front one up: it spins through the air and
/// lands behind the others, and the screen takes on the color of the next.
class CardTossScreen extends StatefulWidget {
  const CardTossScreen({super.key});

  @override
  State<CardTossScreen> createState() => _CardTossScreenState();
}

class _CardTossScreenState extends State<CardTossScreen> with SingleTickerProviderStateMixin {
  final _sounds = CardTossSounds();
  Deck? _deck;
  ui.FragmentShader? _silk;
  CardPrints? _prints;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_deck != null) return;
    _deck = Deck(this, sounds: _sounds, reduceMotion: MediaQuery.disableAnimationsOf(context));
    unawaited(_sounds.load());
    unawaited(_open());
  }

  Future<void> _open() async {
    for (final style in CardTossText.all) {
      // Asks for the fonts; the cards are printed once they are in.
      TextPainter(text: TextSpan(text: '0', style: style), textDirection: TextDirection.ltr)
        ..layout()
        ..dispose();
    }
    final program = await SilkPainter.load();
    try {
      await GoogleFonts.pendingFonts().timeout(const Duration(seconds: 4));
    } catch (_) {
      // Offline: the cards are printed in the system font.
    }
    if (!mounted) return;
    setState(() {
      _silk = program.fragmentShader();
      _prints = CardPrints(math.min(MediaQuery.devicePixelRatioOf(context) * 1.1, 3));
    });
    _deck!.dealIn();
  }

  @override
  void dispose() {
    _deck?.dispose();
    _sounds.dispose();
    _silk?.dispose();
    _prints?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final deck = _deck!, silk = _silk, prints = _prints;
    final screen = MediaQuery.sizeOf(context), padding = MediaQuery.viewPaddingOf(context);
    const card = CardTossSpace.card;
    final width = math.min(screen.width, 460.0) - CardTossSpace.margin * 2;
    final scale = width / card.width;
    final bottom = math.max(CardTossSpace.bottom, padding.bottom + 24);
    final origin = Offset(screen.width / 2, screen.height - bottom - card.height * scale / 2);
    Offset onCard(Offset local) => Offset(local.dx - width / 2, local.dy - card.height * scale / 2) / scale;

    return ValueListenableBuilder(
      valueListenable: deck.front,
      builder: (context, front, child) => AnnotatedRegion<SystemUiOverlayStyle>(
        value: (front.darkScreen ? SystemUiOverlayStyle.light : SystemUiOverlayStyle.dark).copyWith(
          statusBarColor: Colors.transparent,
        ),
        child: child!,
      ),
      child: Scaffold(
        backgroundColor: wallet.first.silk.base,
        body: silk == null || prints == null
            ? const SizedBox.expand()
            : Stack(
                fit: StackFit.expand,
                children: [
                  RepaintBoundary(
                    child: CustomPaint(painter: SilkPainter(deck, silk, origin: origin, scale: scale)),
                  ),
                  Positioned(
                    left: CardTossSpace.headerLeft,
                    top: math.min(math.max(CardTossSpace.headerTop, padding.top + 32), screen.height * 0.11),
                    child: ValueListenableBuilder(
                      valueListenable: deck.front,
                      builder: (context, front, _) => CardHeader(front),
                    ),
                  ),
                  RepaintBoundary(
                    child: CustomPaint(painter: StackPainter(deck, prints, origin: origin, scale: scale)),
                  ),
                  Positioned.fromRect(
                    rect: Rect.fromCenter(center: origin, width: width, height: card.height * scale),
                    child: ValueListenableBuilder(
                      valueListenable: deck.front,
                      builder: (context, front, child) => Semantics(
                        container: true,
                        label: '${front.bank} card ending in ${front.last4}',
                        hint: 'Swipe up for the next card',
                        onTap: deck.tap,
                        onIncrease: deck.next,
                        value: front.bank,
                        increasedValue: 'Next card',
                        child: child,
                      ),
                      child: GestureDetector(
                        key: CardTossKeys.card,
                        behavior: HitTestBehavior.opaque,
                        excludeFromSemantics: true,
                        dragStartBehavior: DragStartBehavior.down,
                        onTap: deck.tap,
                        onPanStart: (d) => deck.grab(onCard(d.localPosition)),
                        onPanUpdate: (d) => deck.move(d.delta / scale),
                        onPanEnd: (d) => deck.release(d.velocity.pixelsPerSecond / scale),
                        onPanCancel: () => deck.release(Offset.zero),
                      ),
                    ),
                  ),
                ],
              ),
      ),
    );
  }
}
