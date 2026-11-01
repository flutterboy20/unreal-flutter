import 'dart:ui' show lerpDouble;

import 'package:flutter/widgets.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../entries.dart';
import '../theme.dart';

/// The upper page lifted out of the book and grown into a full-screen card.
/// At [progress] 0 it matches the page in the spread exactly, so the handoff
/// is invisible; at 1 it is a flat sheet of paper with ruled lines.
class ExpandedPage extends StatelessWidget {
  const ExpandedPage({super.key, required this.entry, required this.progress});

  final DreamEntry entry;
  final double progress;

  static const _folded = LinearGradient(
    begin: Alignment.topCenter,
    end: Alignment.bottomCenter,
    colors: [DreamJournalColors.page, DreamJournalColors.pageWarm, Color(0xFFADA9AC), DreamJournalColors.crease],
    stops: [0, 0.55, 0.88, 1],
  );
  static const _flat = LinearGradient(
    begin: Alignment.topCenter,
    end: Alignment.bottomCenter,
    colors: [DreamJournalColors.page, DreamJournalColors.page, DreamJournalColors.page, Color(0xFFB4B2B6)],
    stops: [0, 0.55, 0.88, 1],
  );

  @override
  Widget build(BuildContext context) {
    final e = progress;
    final lines = Curves.easeOutCubic.transform(((e - 0.45) / 0.55).clamp(0, 1));
    return DecoratedBox(
      decoration: BoxDecoration(
        borderRadius: BorderRadius.vertical(
          top: Radius.circular(lerpDouble(16, 26, e)!),
          bottom: Radius.circular(lerpDouble(2, 40, e)!),
        ),
        gradient: LinearGradient.lerp(_folded, _flat, e),
        boxShadow: [BoxShadow(color: Color.fromRGBO(0, 0, 0, 0.45 * e), blurRadius: 40, offset: const Offset(0, -6))],
      ),
      child: ClipRect(
        child: Stack(
          children: [
            Positioned.fill(child: CustomPaint(painter: _RuledLines(lines))),
            Padding(
              padding: EdgeInsets.fromLTRB(lerpDouble(26, 22, e)!, lerpDouble(28, 24, e)!, lerpDouble(30, 22, e)!, 0),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Text(entry.date, style: TextStyle.lerp(DreamJournalText.pageDate, DreamJournalText.expandedDate, e)),
                      const Spacer(),
                      Opacity(
                        opacity: Curves.easeIn.transform(e),
                        child: Transform.scale(
                          scale: 0.6 + 0.4 * e,
                          child: Container(
                            width: 26,
                            height: 26,
                            decoration: BoxDecoration(
                              shape: BoxShape.circle,
                              border: Border.all(color: DreamJournalColors.ink, width: 1.4),
                            ),
                            child: const Icon(LucideIcons.ellipsis, size: 15, color: DreamJournalColors.ink),
                          ),
                        ),
                      ),
                    ],
                  ),
                  SizedBox(height: lerpDouble(10, 14, e)),
                  Text(entry.text, style: TextStyle.lerp(DreamJournalText.pageBody, DreamJournalText.expandedBody, e)),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Faint ruled lines, each drawing in left to right just after the one above.
class _RuledLines extends CustomPainter {
  _RuledLines(this.progress);

  final double progress;

  @override
  void paint(Canvas canvas, Size size) {
    if (progress <= 0) return;
    final paint = Paint()
      ..color = const Color(0x12000000)
      ..strokeWidth = 1;
    const gap = 38.0;
    const left = 22.0;
    final count = ((size.height - 150) / gap).floor();
    for (var i = 0; i < count; i++) {
      final t = ((progress * (1 + count * 0.05) - i * 0.05)).clamp(0.0, 1.0);
      if (t == 0) break;
      final y = 150 + i * gap;
      canvas.drawLine(Offset(left, y), Offset(left + (size.width - left * 2) * t, y), paint);
    }
  }

  @override
  bool shouldRepaint(_RuledLines old) => old.progress != progress;
}
