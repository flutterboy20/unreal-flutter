import 'package:flutter/widgets.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../../core/widgets/pressable.dart';
import '../showcase.dart';
import '../theme.dart';

/// Week strip that rises from the bottom while the book is open. The marker
/// follows the night on the upper page; swiping the sheet down shuts the book.
class CalendarSheet extends StatefulWidget {
  const CalendarSheet({
    super.key,
    required this.appear,
    required this.selected,
    this.onToday,
    this.onDismiss,
  });

  /// 0 hidden, 1 settled. Drives the staggered dates.
  final double appear;

  /// Highlighted column, 0 = Monday.
  final int selected;
  final VoidCallback? onToday;
  final VoidCallback? onDismiss;

  static const _weekdays = ['Mon', 'Tue', 'Wed', 'Thur', 'Fri', 'Sat', 'Sun'];
  static const _days = ['26', '27', '28', '29', '30', '31', '1'];

  @override
  State<CalendarSheet> createState() => _CalendarSheetState();
}

class _CalendarSheetState extends State<CalendarSheet> {
  double _pull = 0;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      key: DreamJournalKeys.sheet,
      behavior: HitTestBehavior.opaque,
      onVerticalDragStart: (_) => _pull = 0,
      onVerticalDragUpdate: (d) => _pull += d.delta.dy,
      onVerticalDragEnd: (d) {
        if (_pull > 24 || (d.primaryVelocity ?? 0) > 300) widget.onDismiss?.call();
      },
      child: Container(
        margin: const EdgeInsets.symmetric(horizontal: 7),
        height: DreamJournalSpace.sheetHeight,
        decoration: const BoxDecoration(
          color: DreamJournalColors.cover,
          borderRadius: BorderRadius.vertical(top: Radius.circular(26), bottom: Radius.circular(40)),
          boxShadow: [BoxShadow(color: Color(0x66000000), blurRadius: 24, offset: Offset(0, -4))],
        ),
        padding: const EdgeInsets.fromLTRB(18, 10, 18, 0),
        child: Column(
          children: [
            Container(
              width: 36,
              height: 4,
              decoration: BoxDecoration(
                color: DreamJournalColors.textLo,
                borderRadius: BorderRadius.circular(2),
              ),
            ),
            const SizedBox(height: 12),
            Row(
              children: [
                Text('May 2025', style: DreamJournalText.sheetMonth),
                const SizedBox(width: 2),
                const Icon(LucideIcons.chevronRight, size: 18, color: DreamJournalColors.textHi),
                const Spacer(),
                Pressable(
                  key: DreamJournalKeys.today,
                  scale: 0.85,
                  onTap: widget.onToday,
                  child: const Icon(LucideIcons.circleDot, size: 24, color: DreamJournalColors.textHi),
                ),
              ],
            ),
            const SizedBox(height: 14),
            _row((i) => Text(CalendarSheet._weekdays[i], style: DreamJournalText.weekday), 0),
            const SizedBox(height: 6),
            SizedBox(
              height: 34,
              child: Stack(
                children: [
                  AnimatedAlign(
                    duration: const Duration(milliseconds: 420),
                    curve: Curves.easeOutBack,
                    alignment: Alignment(-1 + widget.selected * 2 / 6, 0),
                    child: FractionallySizedBox(
                      widthFactor: 1 / 7,
                      child: Center(
                        child: Container(
                          width: 34,
                          height: 34,
                          decoration: const BoxDecoration(
                            color: Color(0xFF4C4A4E),
                            shape: BoxShape.circle,
                          ),
                        ),
                      ),
                    ),
                  ),
                  _row(
                    (i) => AnimatedDefaultTextStyle(
                      duration: const Duration(milliseconds: 300),
                      style: DreamJournalText.day.copyWith(
                        color: i == widget.selected ? DreamJournalColors.textHi : DreamJournalColors.textLo,
                      ),
                      child: Text(CalendarSheet._days[i]),
                    ),
                    0.25,
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  /// Seven centred cells that drift up one after another as the sheet lands.
  Widget _row(Widget Function(int) cell, double delay) {
    return Row(
      children: [
        for (var i = 0; i < 7; i++)
          Expanded(
            child: Builder(
              builder: (_) {
                final start = delay + i * 0.06;
                final t = Curves.easeOutCubic.transform(
                  ((widget.appear - start) / (1 - start).clamp(0.01, 1)).clamp(0, 1),
                );
                return Opacity(
                  opacity: t,
                  child: Transform.translate(
                    offset: Offset(0, 10 * (1 - t)),
                    child: Center(child: cell(i)),
                  ),
                );
              },
            ),
          ),
      ],
    );
  }
}
