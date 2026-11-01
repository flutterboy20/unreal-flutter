import 'package:flutter/material.dart';

import '../motion.dart';
import '../theme.dart';
import '../tracks.dart';
import 'waveform_pill.dart';

/// Title ↗ and artist ↗ over the waveform pill.
class NowPlayingBar extends StatelessWidget {
  const NowPlayingBar({
    super.key,
    required this.track,
    required this.graph,
    required this.onSkip,
  });

  final int track;
  final bool graph;
  final VoidCallback onSkip;

  @override
  Widget build(BuildContext context) {
    final t = tracks[track];
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 6),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Flexible(
                child: _Swap(
                  id: track,
                  alignment: Alignment.centerLeft,
                  child: _Label(text: t.title, style: VinylConstellationText.title),
                ),
              ),
              const SizedBox(width: VinylConstellationSpace.m),
              Flexible(
                child: _Swap(
                  id: track,
                  delay: true,
                  alignment: Alignment.centerRight,
                  child: Padding(
                    padding: const EdgeInsets.only(bottom: 1),
                    child: _Label(text: t.artist, style: VinylConstellationText.artist),
                  ),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 10),
        WaveformPill(track: track, showHeart: graph, onSkip: onSkip),
      ],
    );
  }
}

class _Label extends StatelessWidget {
  const _Label({required this.text, required this.style});

  final String text;
  final TextStyle style;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Flexible(child: Text(text, style: style, maxLines: 1, overflow: TextOverflow.ellipsis)),
        const SizedBox(width: 6),
        const Icon(Icons.open_in_new_rounded, size: 14, color: VinylConstellationColors.icon),
      ],
    );
  }
}

/// Old label drops away, new one rises in, with a light blur-free stagger.
class _Swap extends StatelessWidget {
  const _Swap({required this.id, required this.child, required this.alignment, this.delay = false});

  final int id;
  final Widget child;
  final Alignment alignment;
  final bool delay;

  @override
  Widget build(BuildContext context) {
    return AnimatedSwitcher(
      duration: VinylConstellationMotion.label,
      switchInCurve: delay ? const Interval(0.25, 1, curve: Curves.easeOutCubic) : Curves.easeOutCubic,
      switchOutCurve: Curves.easeInCubic,
      layoutBuilder: (current, previous) => Stack(
        alignment: alignment,
        children: [...previous, ?current],
      ),
      transitionBuilder: (child, a) => FadeTransition(
        opacity: a,
        child: SlideTransition(
          position: Tween(begin: const Offset(0, 0.45), end: Offset.zero).animate(a),
          child: child,
        ),
      ),
      child: KeyedSubtree(key: ValueKey(id), child: Align(alignment: alignment, child: child)),
    );
  }
}
