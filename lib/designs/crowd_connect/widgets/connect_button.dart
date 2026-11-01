import 'package:flutter/widgets.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../../core/widgets/pressable.dart';
import '../motion.dart';
import '../theme.dart';

/// Round CONNECT / SHARE button. The icon spins and swaps, the label
/// crossfades, and a ring ripples out on every tap.
class ConnectButton extends StatefulWidget {
  const ConnectButton({super.key, this.buttonKey, required this.connected, required this.onTap});

  /// Key for the round tap target, used by the showcase.
  final Key? buttonKey;
  final bool connected;
  final VoidCallback onTap;

  @override
  State<ConnectButton> createState() => _ConnectButtonState();
}

class _ConnectButtonState extends State<ConnectButton> with SingleTickerProviderStateMixin {
  late final _ripple = AnimationController(vsync: this, duration: CrowdConnectMotion.ripple);

  @override
  void dispose() {
    _ripple.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    const size = CrowdConnectSpace.buttonSize;
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Pressable(
          key: widget.buttonKey,
          scale: 0.9,
          onTap: () {
            _ripple.forward(from: 0);
            widget.onTap();
          },
          child: SizedBox.square(
            dimension: size,
            child: Stack(
              clipBehavior: Clip.none,
              alignment: Alignment.center,
              children: [
                CustomPaint(size: const Size.square(size), painter: _RipplePainter(_ripple)),
                Container(
                  width: size,
                  height: size,
                  decoration: const BoxDecoration(
                    color: CrowdConnectColors.button,
                    shape: BoxShape.circle,
                    boxShadow: [
                      BoxShadow(color: CrowdConnectColors.buttonShadow, blurRadius: 18, offset: Offset(0, 6)),
                    ],
                  ),
                  alignment: Alignment.center,
                  child: AnimatedSwitcher(
                    duration: CrowdConnectMotion.swap,
                    switchInCurve: CrowdConnectMotion.swapCurve,
                    switchOutCurve: Curves.easeIn,
                    transitionBuilder: (child, a) => FadeTransition(
                      opacity: a,
                      child: RotationTransition(
                        turns: Tween(begin: -0.25, end: 0.0).animate(a),
                        child: ScaleTransition(scale: Tween(begin: 0.5, end: 1.0).animate(a), child: child),
                      ),
                    ),
                    child: Icon(
                      widget.connected ? LucideIcons.qrCode : LucideIcons.scan,
                      key: ValueKey(widget.connected),
                      size: 24,
                      color: CrowdConnectColors.ink,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: CrowdConnectSpace.labelGap),
        AnimatedSwitcher(
          duration: CrowdConnectMotion.swap,
          switchInCurve: CrowdConnectMotion.swapCurve,
          transitionBuilder: (child, a) => FadeTransition(
            opacity: a,
            child: SlideTransition(
              position: Tween(begin: const Offset(0, 0.5), end: Offset.zero).animate(a),
              child: child,
            ),
          ),
          child: Text(
            widget.connected ? 'SHARE' : 'CONNECT',
            key: ValueKey(widget.connected),
            style: CrowdConnectText.label,
          ),
        ),
      ],
    );
  }
}

class _RipplePainter extends CustomPainter {
  _RipplePainter(this.t) : super(repaint: t);

  final Animation<double> t;

  @override
  void paint(Canvas canvas, Size size) {
    final v = t.value;
    if (v == 0 || v == 1) return;
    final e = Curves.easeOutCubic.transform(v);
    canvas.drawCircle(
      size.center(Offset.zero),
      size.width / 2 * (1 + e * 1.4),
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.6 * (1 - e) + 0.4
        ..color = CrowdConnectColors.ripple.withValues(alpha: 0.55 * (1 - v)),
    );
  }

  @override
  bool shouldRepaint(_RipplePainter old) => old.t != t;
}
