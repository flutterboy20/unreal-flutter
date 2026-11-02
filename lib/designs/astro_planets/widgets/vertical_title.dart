import 'package:flutter/widgets.dart';
import 'package:google_fonts/google_fonts.dart';

import '../motion.dart';
import '../theme.dart';

/// The huge planet name set vertically, letters turned a quarter clockwise
/// so it reads top to bottom. On a change the old letters drop away while
/// the new ones scramble through random glyphs and settle, one by one.
class VerticalTitle extends StatefulWidget {
  const VerticalTitle({super.key, required this.name, this.delay = Duration.zero});

  final String name;

  /// Wait before the first reveal, to sit in the screen's entrance.
  final Duration delay;

  @override
  State<VerticalTitle> createState() => _VerticalTitleState();
}

class _VerticalTitleState extends State<VerticalTitle> with SingleTickerProviderStateMixin {
  static const _glyphs = 'ABCDEFGHIJKLMNOPQRSTUVWXYZ';

  late final _swap = AnimationController(vsync: this, duration: AstroPlanetsMotion.titleSwap);
  late final _style = AstroPlanetsText.title;
  _Word _old = const _Word.empty();
  late _Word _new = _Word.measure(widget.name.toUpperCase(), _style);

  @override
  void initState() {
    super.initState();
    Future<void>.delayed(widget.delay, () {
      if (mounted) _swap.forward();
    });
    // Advances measured before the font arrives use the fallback's metrics.
    GoogleFonts.pendingFonts([_style]).then((_) {
      if (!mounted) return;
      setState(() => _new = _Word.measure(_new.text, _style));
    });
  }

  @override
  void didUpdateWidget(VerticalTitle old) {
    super.didUpdateWidget(old);
    final next = widget.name.toUpperCase();
    if (next == _new.text) return;
    if (_swap.value >= 0.5) _old = _new;
    _new = _Word.measure(next, _style);
    _swap.forward(from: 0);
  }

  @override
  void dispose() {
    _swap.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _swap,
      builder: (context, _) {
        final t = _swap.value;
        return Stack(
          alignment: Alignment.topCenter,
          children: [
            _column(_old, (i) => _outgoing(_old.text[i], i, t)),
            _column(_new, (i) => _incoming(_new.text[i], i, t)),
          ],
        );
      },
    );
  }

  Widget _column(_Word word, Widget Function(int i) letter) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        for (var i = 0; i < word.text.length; i++)
          SizedBox(
            width: 90,
            height: word.advances[i] + AstroPlanetsSpace.titleGap,
            child: Align(alignment: Alignment.topCenter, child: letter(i)),
          ),
      ],
    );
  }

  Widget _letter(String glyph) => RotatedBox(quarterTurns: 1, child: Text(glyph, style: _style));

  Widget _outgoing(String letter, int i, double t) {
    final k = Curves.easeIn.transform(_span(t, i * 0.05, 0.3));
    if (k >= 1) return const SizedBox.shrink();
    return Transform.translate(
      offset: Offset(0, 22 * k),
      child: Opacity(opacity: 1 - k, child: _letter(letter)),
    );
  }

  Widget _incoming(String letter, int i, double t) {
    final start = (_old.text.isEmpty ? 0.0 : 0.22) + i * AstroPlanetsMotion.titleStagger;
    final k = _span(t, start, 0.36);
    if (k <= 0) return const SizedBox.shrink();
    final eased = Curves.easeOutCubic.transform(k);
    // Scramble through glyphs for the first part of each letter's reveal.
    final glyph = k > 0.55 ? letter : _glyphs[((k * 14).floor() * 7 + i * 5 + letter.codeUnitAt(0)) % 26];
    return Transform.translate(
      offset: Offset(0, -18 * (1 - eased)),
      child: Opacity(opacity: eased, child: _letter(glyph)),
    );
  }

  static double _span(double t, double start, double length) => ((t - start) / length).clamp(0.0, 1.0);
}

/// A word plus each letter's advance, which becomes its row height once the
/// letter is turned on its side.
class _Word {
  const _Word.empty() : text = '', advances = const [];

  _Word.measure(this.text, TextStyle style)
    : advances = [
        for (final c in text.split(''))
          (TextPainter(
            text: TextSpan(text: c, style: style),
            textDirection: TextDirection.ltr,
          )..layout()).width,
      ];

  final String text;
  final List<double> advances;
}

/// Blocky grey pixel noise in the title column that flickers and clears just
/// before the letters scramble in (GIF 8.9–9.4 s).
class TitleNoise extends StatelessWidget {
  const TitleNoise({super.key, required this.progress, required this.height});

  final Animation<double> progress;
  final double height;

  @override
  Widget build(BuildContext context) {
    return IgnorePointer(
      child: RepaintBoundary(
        child: CustomPaint(size: Size(96, height), painter: _NoisePainter(progress)),
      ),
    );
  }
}

class _NoisePainter extends CustomPainter {
  _NoisePainter(this.progress) : super(repaint: progress);

  final Animation<double> progress;

  @override
  void paint(Canvas canvas, Size size) {
    final t = progress.value;
    if (t <= 0 || t >= 1) return;
    final strength = t < 0.3 ? t / 0.3 : (1 - t) / 0.7;
    final frame = (t * 18).floor();
    const cell = 7.0;
    final cols = (size.width / cell).floor();
    final rows = (size.height / cell).floor();
    final paint = Paint();
    for (var y = 0; y < rows; y++) {
      for (var x = 0; x < cols; x++) {
        final h = ((x * 73856093) ^ (y * 19349663) ^ (frame * 83492791)) & 0xFF;
        if (h > 70 * strength) continue;
        paint.color = AstroPlanetsColors.title.withValues(alpha: 0.12 + 0.25 * (h / 255));
        canvas.drawRect(Rect.fromLTWH(x * cell, y * cell, cell - 1, cell - 1), paint);
      }
    }
  }

  @override
  bool shouldRepaint(_NoisePainter old) => old.progress != progress;
}
