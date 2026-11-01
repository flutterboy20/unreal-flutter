import 'dart:ui' show ImageFilter;

import 'package:flutter/material.dart';

import '../layout.dart';
import '../theme.dart';
import '../tracks.dart';

final _covers = List<ImageProvider>.generate(
  tracks.length,
  (i) => ResizeImage(AssetImage(coverPath(i)), width: 360),
);

ImageProvider coverImage(int track) => _covers[track];

/// One album cover drawn as a coin: an elliptical face (squashed to fake the
/// tilt), a thick pale edge on the side facing the viewer, a rim and a
/// specular streak that slides as the coin turns.
class CoverDisc extends StatelessWidget {
  const CoverDisc({super.key, required this.spec});

  final DiscSpec spec;

  @override
  Widget build(BuildContext context) {
    final w = spec.width;
    final h = w * spec.squash;
    final band = spec.band.abs();
    final tint = tracks[spec.track].tint;
    final faceRadius = BorderRadius.all(Radius.elliptical(w / 2, h / 2));
    final sheen = 0.5 + spec.sheen * 0.38;

    Widget face = ClipOval(
      child: Stack(
        fit: StackFit.expand,
        children: [
          Image(
            image: coverImage(spec.track),
            fit: BoxFit.fill,
            gaplessPlayback: true,
            filterQuality: FilterQuality.medium,
          ),
          DecoratedBox(
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: const [
                  Color(0x00FFFFFF),
                  Color(0x33FFFFFF),
                  Color(0x00FFFFFF),
                  Color(0x26000000),
                ],
                stops: [
                  (sheen - 0.18).clamp(0.0, 1.0),
                  sheen.clamp(0.0, 1.0),
                  (sheen + 0.18).clamp(0.0, 1.0),
                  1,
                ],
              ),
            ),
          ),
          const DecoratedBox(
            decoration: ShapeDecoration(
              shape: OvalBorder(
                side: BorderSide(color: VinylConstellationColors.rim, width: 1.2),
              ),
            ),
          ),
        ],
      ),
    );

    Widget disc = SizedBox(
      width: w,
      height: h + band,
      child: Stack(
        children: [
          if (band > 0.3)
            Positioned.fill(
              child: DecoratedBox(
                decoration: BoxDecoration(
                  borderRadius: faceRadius,
                  gradient: LinearGradient(
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                    colors: [
                      Color.lerp(tint, const Color(0xFFF4ECF0), 0.7)!,
                      Color.lerp(tint, const Color(0xFF8A8088), 0.55)!,
                    ],
                  ),
                ),
              ),
            ),
          Positioned(
            left: 0,
            top: spec.band >= 0 ? 0 : band,
            width: w,
            height: h,
            child: face,
          ),
        ],
      ),
    );

    if (spec.blur > 0.3) {
      disc = ImageFiltered(
        imageFilter: ImageFilter.blur(sigmaX: spec.blur, sigmaY: spec.blur),
        child: disc,
      );
    }
    if (spec.opacity < 0.99) {
      disc = Opacity(opacity: spec.opacity.clamp(0.0, 1.0), child: disc);
    }
    return disc;
  }
}
