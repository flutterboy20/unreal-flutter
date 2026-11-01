import 'package:flutter/widgets.dart';
import 'package:google_fonts/google_fonts.dart';

import '../albums.dart';

/// Square album art: the photo cover, or a plain colour sleeve with one
/// soft, stretched word on it.
class SleeveArt extends StatelessWidget {
  const SleeveArt({super.key, required this.album, this.cacheSize = 640});

  final Album album;
  final int cacheSize;

  @override
  Widget build(BuildContext context) {
    final cover = album.cover;
    if (cover != null) {
      return Image.asset(
        cover,
        fit: BoxFit.cover,
        cacheWidth: cacheSize,
        gaplessPlayback: true,
        filterQuality: FilterQuality.medium,
      );
    }
    return ColoredBox(
      color: album.tint,
      child: LayoutBuilder(
        builder: (context, c) => Center(
          child: Transform.scale(
            scaleX: 0.78,
            child: Text(
              album.word ?? '',
              style: GoogleFonts.archivoNarrow(
                fontSize: c.maxWidth * 0.2,
                fontWeight: FontWeight.w500,
                letterSpacing: -c.maxWidth * 0.008,
                color: album.ink,
                shadows: [Shadow(color: album.ink!.withValues(alpha: 0.5), blurRadius: c.maxWidth * 0.012)],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
