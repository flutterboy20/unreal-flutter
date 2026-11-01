import 'dart:math' as math;

import 'package:flutter/widgets.dart';

/// An image asset that may not exist yet.
///
/// When the file at [path] is missing, a labeled placeholder is drawn in its
/// place, so a design runs before its generated assets are dropped in. Drop
/// the file at [path] and restart the app to see the real asset.
/// Each slot is listed in `designs/<slug>/assets-needed.md` with its prompt.
class AssetSlot extends StatelessWidget {
  const AssetSlot(
    this.path, {
    super.key,
    required this.label,
    this.width,
    this.height,
    this.fit = BoxFit.contain,
    this.borderRadius = BorderRadius.zero,
    this.tint = const Color(0xFF8A8AA0),
  });

  /// Asset path, e.g. `assets/designs/neon-wallet/wallet_3d.png`.
  final String path;

  /// Short name shown on the placeholder, e.g. `3D wallet`.
  final String label;

  final double? width;
  final double? height;
  final BoxFit fit;
  final BorderRadius borderRadius;

  /// Placeholder color. Pick something close to the asset's main color so
  /// the layout reads right before the real file arrives.
  final Color tint;

  @override
  Widget build(BuildContext context) {
    final dpr = MediaQuery.devicePixelRatioOf(context);
    return ClipRRect(
      borderRadius: borderRadius,
      child: Image.asset(
        path,
        width: width,
        height: height,
        fit: fit,
        // Decode near display size; full-size AI renders waste memory.
        cacheWidth: width == null ? null : (width! * dpr).round(),
        gaplessPlayback: true,
        errorBuilder: (_, _, _) => _Placeholder(
          label: label,
          file: path.split('/').last,
          width: width,
          height: height,
          tint: tint,
        ),
      ),
    );
  }
}

class _Placeholder extends StatelessWidget {
  const _Placeholder({
    required this.label,
    required this.file,
    required this.width,
    required this.height,
    required this.tint,
  });

  final String label;
  final String file;
  final double? width;
  final double? height;
  final Color tint;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: width,
      height: height,
      child: CustomPaint(
        painter: _DashedBorder(tint),
        child: DecoratedBox(
          decoration: BoxDecoration(color: tint.withValues(alpha: 0.16)),
          child: Center(
            child: Padding(
              padding: const EdgeInsets.all(6),
              child: FittedBox(
                fit: BoxFit.scaleDown,
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      label,
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w600,
                        color: tint,
                      ),
                    ),
                    Text(
                      file,
                      style: TextStyle(
                        fontSize: 10,
                        color: tint.withValues(alpha: 0.75),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _DashedBorder extends CustomPainter {
  const _DashedBorder(this.color);

  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = color.withValues(alpha: 0.6)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.5;
    final path = Path()..addRect(Offset.zero & size);
    for (final metric in path.computeMetrics()) {
      for (double d = 0; d < metric.length; d += 10) {
        canvas.drawPath(
          metric.extractPath(d, math.min(d + 5, metric.length)),
          paint,
        );
      }
    }
  }

  @override
  bool shouldRepaint(_DashedBorder old) => old.color != color;
}
