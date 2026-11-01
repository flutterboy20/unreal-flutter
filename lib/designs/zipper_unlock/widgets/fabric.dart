import 'dart:ui' as ui;

import 'package:flutter/widgets.dart';

/// Materials the zipper cover can be made of, in fan order (front first).
enum Fabric {
  denim('assets/designs/zipper-unlock/denim.jpg', 1.05),
  leather('assets/designs/zipper-unlock/leather.jpg', 0.62),
  velvet('assets/designs/zipper-unlock/velvet.jpg', 0.55),
  suede('assets/designs/zipper-unlock/suede.jpg', 0.55);

  const Fabric(this.asset, this.scale);

  final String asset;

  /// Logical pixels per texture pixel when tiled over the screen.
  final double scale;

  Fabric get next => values[(index + 1) % values.length];
}

/// Decoded fabric textures. Notifies when one arrives so the cover repaints.
class FabricTextures extends ChangeNotifier {
  final _images = <Fabric, ImageInfo>{};
  final _streams = <(ImageStream, ImageStreamListener)>[];

  ui.Image? operator [](Fabric fabric) => _images[fabric]?.image;

  void load(ImageConfiguration config) {
    if (_streams.isNotEmpty) return;
    for (final fabric in Fabric.values) {
      final stream = AssetImage(fabric.asset).resolve(config);
      final listener = ImageStreamListener((info, _) {
        _images[fabric] = info;
        notifyListeners();
      });
      stream.addListener(listener);
      _streams.add((stream, listener));
    }
  }

  @override
  void dispose() {
    for (final (stream, listener) in _streams) {
      stream.removeListener(listener);
    }
    for (final info in _images.values) {
      info.dispose();
    }
    super.dispose();
  }
}
