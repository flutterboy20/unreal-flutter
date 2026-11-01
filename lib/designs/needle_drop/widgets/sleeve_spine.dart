import 'package:flutter/widgets.dart';

import '../albums.dart';
import '../theme.dart';

/// The thin strip with the title and artist that sits on a sleeve's edge.
class SleeveSpine extends StatelessWidget {
  const SleeveSpine({super.key, required this.album});

  final Album album;

  @override
  Widget build(BuildContext context) {
    final ink = spineInkOf(album);
    return Container(
      height: NeedleDropSpace.spine,
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [
            Color.lerp(spineOf(album), const Color(0xFFFFFFFF), 0.08)!,
            spineOf(album),
          ],
        ),
      ),
      alignment: Alignment.center,
      child: Text.rich(
        TextSpan(
          children: [
            TextSpan(text: album.title, style: NeedleDropText.spineTitle.copyWith(color: ink)),
            TextSpan(
              text: '  ${album.artist}',
              style: NeedleDropText.spineArtist.copyWith(color: ink.withValues(alpha: 0.75)),
            ),
          ],
        ),
        maxLines: 1,
        overflow: TextOverflow.clip,
      ),
    );
  }
}
