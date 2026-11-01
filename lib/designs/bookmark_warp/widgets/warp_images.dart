import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flutter/widgets.dart';

import 'warp_layout.dart';

/// Decoded card and stream images, plus the shaders the painter fills
/// cards with. Notifies when an image arrives so the scene repaints.
class WarpImages extends ChangeNotifier {
  final _infos = <ImageInfo>[];
  final _streams = <(ImageStream, ImageStreamListener)>[];

  /// Cover-cropped to each collage card's aspect, mapped to the unit square.
  final cardShaders = List<ui.ImageShader?>.filled(collage.length, null);

  /// Whole image mapped to the unit square: stream images, then collage images.
  final fullShaders = List<ui.ImageShader?>.filled(streamAssets.length + collage.length, null);

  int get imageCount => fullShaders.length;

  void load(ImageConfiguration config) {
    if (_streams.isNotEmpty) return;
    for (var i = 0; i < streamAssets.length; i++) {
      _resolve(streamAssets[i], config, (img) => fullShaders[i] = _shader(img, null));
    }
    for (var i = 0; i < collage.length; i++) {
      _resolve(collage[i].asset, config, (img) {
        cardShaders[i] = _shader(img, collage[i].aspect);
        fullShaders[streamAssets.length + i] = _shader(img, null);
      });
    }
  }

  void _resolve(String asset, ImageConfiguration config, void Function(ui.Image) onImage) {
    final stream = AssetImage(asset).resolve(config);
    late final ImageStreamListener listener;
    listener = ImageStreamListener((info, _) {
      _infos.add(info);
      onImage(info.image);
      notifyListeners();
    });
    stream.addListener(listener);
    _streams.add((stream, listener));
  }

  /// Maps [img] onto the unit square centered at the origin, cropping to
  /// [aspect] (width / height) like BoxFit.cover when given.
  static ui.ImageShader _shader(ui.Image img, double? aspect) {
    final iw = img.width.toDouble();
    final ih = img.height.toDouble();
    var src = Rect.fromLTWH(0, 0, iw, ih);
    if (aspect != null) {
      if (iw / ih > aspect) {
        final cw = ih * aspect;
        src = Rect.fromLTWH((iw - cw) / 2, 0, cw, ih);
      } else {
        final ch = iw / aspect;
        src = Rect.fromLTWH(0, (ih - ch) / 2, iw, ch);
      }
    }
    final sx = 1 / src.width;
    final sy = 1 / src.height;
    final matrix = Float64List.fromList([
      sx, 0, 0, 0, //
      0, sy, 0, 0,
      0, 0, 1, 0,
      -src.left * sx - 0.5, -src.top * sy - 0.5, 0, 1,
    ]);
    return ui.ImageShader(img, TileMode.clamp, TileMode.clamp, matrix, filterQuality: FilterQuality.medium);
  }

  @override
  void dispose() {
    for (final (stream, listener) in _streams) {
      stream.removeListener(listener);
    }
    for (final info in _infos) {
      info.dispose();
    }
    super.dispose();
  }
}
