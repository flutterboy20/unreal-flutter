import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';

import 'showcase_driver.dart';

/// Soft circle that follows the scripted finger. Assumes it fills the screen,
/// so global and local positions match.
class TouchIndicator extends StatefulWidget {
  const TouchIndicator({super.key, required this.pointer});

  final ValueListenable<ShowcasePointer?> pointer;

  @override
  State<TouchIndicator> createState() => _TouchIndicatorState();
}

class _TouchIndicatorState extends State<TouchIndicator> {
  static const _size = 46.0;

  /// Kept after the finger lifts so the circle fades out in place.
  ShowcasePointer? _last;

  @override
  void initState() {
    super.initState();
    widget.pointer.addListener(_onPointer);
  }

  @override
  void dispose() {
    widget.pointer.removeListener(_onPointer);
    super.dispose();
  }

  void _onPointer() {
    setState(() => _last = widget.pointer.value ?? _last);
  }

  @override
  Widget build(BuildContext context) {
    final last = _last;
    if (last == null) return const SizedBox.shrink();
    final current = widget.pointer.value;

    return Stack(
      children: [
        Positioned(
          left: last.position.dx - _size / 2,
          top: last.position.dy - _size / 2,
          child: AnimatedOpacity(
            opacity: current == null ? 0 : 1,
            duration: const Duration(milliseconds: 160),
            child: AnimatedScale(
              scale: current == null ? 1.3 : (current.down ? 0.8 : 1),
              duration: const Duration(milliseconds: 140),
              curve: Curves.easeOut,
              child: Container(
                width: _size,
                height: _size,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: const Color(0x47FFFFFF),
                  border: Border.all(color: const Color(0xB3FFFFFF), width: 1.5),
                  boxShadow: const [
                    BoxShadow(color: Color(0x40000000), blurRadius: 12),
                  ],
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }
}
