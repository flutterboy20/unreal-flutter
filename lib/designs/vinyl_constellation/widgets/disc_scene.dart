import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../../core/widgets/pressable.dart';
import '../layout.dart';
import '../motion.dart';
import '../showcase.dart';
import 'cover_disc.dart';
import 'links_painter.dart';

/// Lays out every cover for the current frame: the coin stack, the
/// constellation, or a blend of both while morphing between them.
class DiscScene extends StatelessWidget {
  const DiscScene({
    super.key,
    required this.position,
    required this.enter,
    required this.morph,
    required this.refocus,
    required this.drift,
    required this.model,
    required this.glow,
    required this.onTap,
  });

  final Animation<double> position;
  final Animation<double> enter;
  final Animation<double> morph;
  final Animation<double> refocus;
  final Animation<double> drift;
  final ConstellationModel model;
  final Color glow;
  final ValueChanged<DiscSpec> onTap;

  /// Vertical centre of the scene as a fraction of the screen height.
  static const anchorY = 0.45;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, box) {
        final anchor = Offset(box.maxWidth / 2, box.maxHeight * anchorY);
        return AnimatedBuilder(
          animation: Listenable.merge([position, enter, morph, refocus, drift]),
          builder: (context, _) {
            final m = morph.value;
            final stack = m < 1 ? stackLayout(position.value, anchor, enter.value) : const <DiscSpec>[];
            final graph = m > 0 ? model.layout(anchor, drift.value) : const <DiscSpec>[];
            final specs = _compose(stack, graph, m)..sort((a, b) => a.z.compareTo(b.z));
            final byTrack = {for (final s in specs) s.track: s};
            final settled = m >= 1 && !model.busy;
            return Stack(
              clipBehavior: Clip.none,
              children: [
                Positioned.fill(
                  child: CustomPaint(
                    painter: LinksPainter(
                      discs: byTrack,
                      center: model.center,
                      satellites: model.satellites,
                      far: model.far,
                      trail: model.trail,
                      visibility: Curves.easeIn.transform(m),
                      glow: glow,
                    ),
                  ),
                ),
                for (final s in specs)
                  if (s.opacity > 0.01)
                    Positioned(
                      key: ValueKey(s.track),
                      left: s.center.dx - s.width / 2,
                      top: s.center.dy - (s.width * s.squash + s.band.abs()) / 2,
                      child: Pressable(
                        key: settled && s.role == DiscRole.satellite ? VinylConstellationKeys.slot(s.slot) : null,
                        scale: 0.9,
                        onTap: () => onTap(s),
                        child: CoverDisc(spec: s),
                      ),
                    ),
              ],
            );
          },
        );
      },
    );
  }

  /// Blends the two layouts. Covers in both fly between their spots; covers
  /// in only one fade and shrink. Coins nearest the focus move first.
  static List<DiscSpec> _compose(List<DiscSpec> stack, List<DiscSpec> graph, double m) {
    if (m <= 0) return stack;
    if (m >= 1) return graph;
    final s = {for (final d in stack) d.track: d};
    final g = {for (final d in graph) d.track: d};
    final out = <DiscSpec>[];
    for (final track in {...s.keys, ...g.keys}) {
      final a = s[track];
      final b = g[track];
      final lead = a != null ? math.min(-a.z, 8) * 0.045 : 0.3;
      final t = VinylConstellationMotion.morphCurve.transform(
        Interval(lead, math.min(1, lead + 0.62)).transform(m),
      );
      if (a != null && b != null) {
        out.add(DiscSpec.lerp(a, b, t));
      } else if (a != null) {
        out.add(a.copyWith(opacity: a.opacity * (1 - t), width: a.width * (1 - 0.35 * t)));
      } else {
        out.add(b!.copyWith(opacity: b.opacity * t, width: b.width * (0.5 + 0.5 * t)));
      }
    }
    return out;
  }
}
