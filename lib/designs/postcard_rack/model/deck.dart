import 'dart:async';
import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter/widgets.dart';
import 'package:google_fonts/google_fonts.dart';

import '../theme.dart';
import 'card_art.dart';
import 'postcard.dart';

/// The printed faces of one card, large enough to hold up to the viewer.
class OpenFaces {
  OpenFaces(this.front, this.blankBack, this.back);

  ui.Image front;

  /// Before the note is written, and after.
  ui.Image blankBack;
  ui.Image back;

  void dispose() {
    front.dispose();
    blankBack.dispose();
    back.dispose();
  }
}

/// Loads the photos and prints every card. Cards are printed with the photo's
/// colors first, and again once the photo itself has arrived.
class Deck {
  Deck({required this.onPhoto, required this.onLargePhoto});

  final void Function(int card) onPhoto;
  final void Function(int card) onLargePhoto;

  static const _rackPhoto = Size(300, 440);
  static const _openPhoto = Size(760, 1116);

  final fronts = List<ui.Image?>.filled(postcards.length, null);

  /// The print a front is fading from, while its photo develops.
  final undeveloped = List<ui.Image?>.filled(postcards.length, null);
  final backs = List<ui.Image?>.filled(postcards.length, null);

  final _photos = List<ui.Image?>.filled(postcards.length, null);
  final _large = List<ui.Image?>.filled(postcards.length, null);
  final _streams = <(ImageStream, ImageStreamListener)>[];
  bool _disposed = false;

  /// The stamp shows another card from the same country, or the place itself.
  static int stampOf(int card) {
    for (var step = 1; step < postcards.length; step++) {
      final other = (card + step) % postcards.length;
      if (postcards[other].country == postcards[card].country) return other;
    }
    return card;
  }

  /// Prints the cards once their fonts are in. Photos follow on their own.
  Future<void> prepare() async {
    final fonts = GoogleFonts.pendingFonts(PostcardRackText.all);
    for (var i = 0; i < postcards.length; i++) {
      _load(postcards[i].photoUrl(_rackPhoto.width.round(), _rackPhoto.height.round()), (photo) {
        _photos[i] = photo;
        if (fronts[i] == null) return;
        undeveloped[i]?.dispose();
        undeveloped[i] = fronts[i];
        fronts[i] = _front(i, 1);
        for (var c = 0; c < postcards.length; c++) {
          if (stampOf(c) == i) _printBack(c);
        }
        onPhoto(i);
      });
    }
    try {
      await fonts.timeout(const Duration(seconds: 4));
    } catch (_) {}
    if (_disposed) return;
    for (var i = 0; i < postcards.length; i++) {
      fronts[i] = _front(i, 1);
      _printBack(i);
    }
  }

  void developed(int card) {
    undeveloped[card]?.dispose();
    undeveloped[card] = null;
  }

  OpenFaces open(int card, double pixelRatio) {
    final ratio = math.min(pixelRatio, 3.0);
    if (_large[card] == null) {
      _load(postcards[card].photoUrl(_openPhoto.width.round(), _openPhoto.height.round()), (photo) {
        _large[card] = photo;
        onLargePhoto(card);
      });
    }
    ui.Image back(bool written) => CardArt.bake(
      ratio,
      (c) => CardArt.paintBack(c, postcards[card], postcards[stampOf(card)], _photos[stampOf(card)], written: written),
    );
    return OpenFaces(_front(card, ratio), back(false), back(true));
  }

  ui.Image largeFront(int card, double pixelRatio) => _front(card, math.min(pixelRatio, 3));

  ui.Image _front(int i, double ratio) =>
      CardArt.bake(ratio, (c) => CardArt.paintFront(c, postcards[i], ratio > 1 ? _large[i] ?? _photos[i] : _photos[i]));

  void _printBack(int i) {
    final old = backs[i];
    backs[i] = CardArt.bake(
      1,
      (c) => CardArt.paintBack(c, postcards[i], postcards[stampOf(i)], _photos[stampOf(i)], written: true),
    );
    old?.dispose();
  }

  void _load(String url, void Function(ui.Image) onImage) {
    final stream = NetworkImage(url).resolve(ImageConfiguration.empty);
    late final ImageStreamListener listener;
    listener = ImageStreamListener(
      (info, _) {
        if (_disposed) return info.dispose();
        onImage(info.image.clone());
        info.dispose();
      },
      // Offline, the card simply keeps its printed colors.
      onError: (_, _) {},
    );
    stream.addListener(listener);
    _streams.add((stream, listener));
  }

  void dispose() {
    _disposed = true;
    for (final (stream, listener) in _streams) {
      stream.removeListener(listener);
    }
    for (final list in [fronts, undeveloped, backs, _photos, _large]) {
      for (final image in list) {
        image?.dispose();
      }
    }
  }
}
