import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../showcase.dart';
import '../theme.dart';

/// Split pill: Record on the left, Type on the right. Each half sinks and
/// glows from where it was pressed.
class RecordTypePill extends StatelessWidget {
  const RecordTypePill({super.key, this.onRecord, this.onType});

  final VoidCallback? onRecord;
  final VoidCallback? onType;

  @override
  Widget build(BuildContext context) {
    final size = DreamJournalSpace.pillSize;
    return Container(
      width: size.width,
      height: size.height,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(size.height / 2),
        gradient: const LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [Color(0xFF68666A), DreamJournalColors.pillTop, DreamJournalColors.pillBottom, Color(0xFF3A383B)],
          stops: [0, 0.3, 0.75, 1],
        ),
        border: Border.all(color: const Color(0x29FFFFFF)),
        boxShadow: const [
          BoxShadow(color: Color(0x80000000), blurRadius: 24, offset: Offset(0, 12)),
          BoxShadow(color: Color(0x33000000), blurRadius: 4, offset: Offset(0, 2)),
        ],
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(size.height / 2),
        child: Row(
          children: [
            Expanded(
              child: _Half(
                key: DreamJournalKeys.record,
                icon: LucideIcons.mic,
                label: 'Record',
                onTap: onRecord,
              ),
            ),
            Container(
              width: 1.5,
              decoration: const BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: [Color(0x00000000), Color(0x8C1E1C1F), Color(0x00000000)],
                ),
              ),
            ),
            Expanded(
              child: _Half(
                key: DreamJournalKeys.type,
                icon: null,
                label: 'Type',
                onTap: onType,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _Half extends StatefulWidget {
  const _Half({super.key, required this.icon, required this.label, this.onTap});

  /// Null draws the "A|" type glyph.
  final IconData? icon;
  final String label;
  final VoidCallback? onTap;

  @override
  State<_Half> createState() => _HalfState();
}

class _HalfState extends State<_Half> {
  bool _down = false;
  Alignment _at = Alignment.center;

  void _press(TapDownDetails d) {
    final box = context.findRenderObject() as RenderBox;
    final p = d.localPosition;
    setState(() {
      _down = true;
      _at = Alignment(p.dx / box.size.width * 2 - 1, p.dy / box.size.height * 2 - 1);
    });
  }

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTapDown: _press,
      onTapUp: (_) => setState(() => _down = false),
      onTapCancel: () => setState(() => _down = false),
      onTap: () {
        HapticFeedback.lightImpact();
        widget.onTap?.call();
      },
      child: AnimatedContainer(
        duration: Duration(milliseconds: _down ? 90 : 420),
        curve: Curves.easeOut,
        decoration: BoxDecoration(
          gradient: RadialGradient(
            center: _at,
            radius: 1.1,
            colors: [
              Color.fromRGBO(255, 255, 255, _down ? 0.16 : 0),
              const Color(0x00FFFFFF),
            ],
          ),
        ),
        child: AnimatedScale(
          scale: _down ? 0.9 : 1,
          duration: Duration(milliseconds: _down ? 90 : 300),
          curve: _down ? Curves.easeOut : Curves.easeOutBack,
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              SizedBox(
                height: 24,
                child: widget.icon != null
                    ? Icon(widget.icon, size: 22, color: DreamJournalColors.textHi)
                    : Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Text('A', style: DreamJournalText.button.copyWith(fontSize: 20, height: 1.1)),
                          const Icon(LucideIcons.textCursor, size: 20, color: DreamJournalColors.textHi),
                        ],
                      ),
              ),
              const SizedBox(height: 4),
              Text(widget.label, style: DreamJournalText.button),
            ],
          ),
        ),
      ),
    );
  }
}
