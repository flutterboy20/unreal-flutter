import 'dart:ui' as ui;

import 'package:flutter/painting.dart';

/// Photos from Unsplash, used for the stamps and the polaroids. They are
/// loaded live from Unsplash, and each photographer is named on the polaroid.
enum Photo {
  sunset('1777002330267-2a145a7e4e51', 'Ravishka Samarakoon', Color(0xFF7A2A14), Color(0xFFE0561F)),
  gold('1770662910829-34f9dd88ad2f', 'Alex Safareli', Color(0xFFD98C0C), Color(0xFF6B4106)),
  dusk('1786638191862-198a17017488', 'Marina Baiduk', Color(0xFFC0A68C), Color(0xFFE88A2C)),
  bloom('1464820453369-31d2c0b651af', 'Sharon Pittaway', Color(0xFFFF6FB0), Color(0xFF47B56A)),
  sands('1637534105175-548fe220b11a', 'Manuel Palmeira', Color(0xFF8DB2E8), Color(0xFFA65940)),
  parasols('1786278686870-aa5e112525c7', 'Julien Photo', Color(0xFF5CC3F2), Color(0xFFE5CFA0)),
  greenSea('1793203983530-e507ea3f3a10', 'Nikola Đuza', Color(0xFF9BC93E), Color(0xFF2F5F2C)),
  hut('1754731251804-b3f77146024e', 'Annie Spratt', Color(0xFFB9A7D6), Color(0xFFE5B27A)),
  arch('1792411269447-2fba6a7f2bce', 'Lizgrin F', Color(0xFFD3DCE0), Color(0xFF6FA39C)),
  orange('1532264043222-be99c0b73c8e', 'Photoholgic', Color(0xFFFF7A00), Color(0xFFFF9D0A)),
  lemons('1564769610726-59cead6a6f8f', 'Eunique Deeann', Color(0xFFF3C059), Color(0xFFE8B048)),
  parrot('1759191639191-147030afa1fc', 'Alef Morais', Color(0xFF5E7A1E), Color(0xFF26360C)),
  neon('1639493115941-b269818abfcd', 'Nicholas Ergemla', Color(0xFF26C0F3), Color(0xFFB02CF5)),
  haze('1792200369665-a828e554018e', 'sandeep kumar', Color(0xFFD9598C), Color(0xFF8A62E8)),
  tulips('1775530031180-b5e2dd2968f0', 'ran liwen', Color(0xFFD62F43), Color(0xFF3F6B1C)),
  valley('1789125081099-45dd2d7acae4', 'Syawish Rehman', Color(0xFF73A6D9), Color(0xFFC25A1E)),
  daisies('1709963161116-64e08d0d477b', 'Sardar Faizan', Color(0xFFA9A3E0), Color(0xFFE0B34A)),
  drinks('1643116218883-d5cb85ef840e', 'sq lim', Color(0xFFD9472F), Color(0xFFA6A6A6)),
  latte('1611178238484-722445ac1dcf', 'Daniela Chavez', Color(0xFFE8A53C), Color(0xFFD9D2C6)),
  balloon('1586491157403-f3407cb8ff5b', 'Sneha Cecil', Color(0xFFC0D9F3), Color(0xFFF08A1C)),
  liftOff('1584211554507-ddc9f891e0e8', 'Rusty Watson', Color(0xFF59A6D9), Color(0xFFD9341F)),
  shutters('1790345348398-57f1572e1ca0', 'Chukwuka Ezeoke', Color(0xFF3F8FD0), Color(0xFFE8B66E)),
  facades('1784013587602-23b53ba11fca', 'Jeffrey Zhang', Color(0xFFE79BA6), Color(0xFF2E7F7A)),
  redBoat('1736247150811-689481e7a778', 'Nicola Zhukov', Color(0xFFD9443A), Color(0xFFD9D9D9)),
  harbour('1736247150214-29d7ebf40d81', 'Nicola Zhukov', Color(0xFFE8C04A), Color(0xFF2F5F70));

  const Photo(this._id, this.photographer, this.top, this.bottom);

  final String _id;
  final String photographer;

  /// Shown until the photo has arrived.
  final Color top;
  final Color bottom;

  String url(int size) => 'https://images.unsplash.com/photo-$_id?w=$size&h=$size&fit=crop&q=80&fm=jpg';
}

/// Fetches the photos and fades each one in once it is there. Offline, the
/// stamps and polaroids simply keep their colors.
class PhotoStore {
  PhotoStore(this.onArrive);

  static const _small = 400;
  static const _large = 840;

  /// Called when a photo has arrived, so that something fades it in.
  final VoidCallback onArrive;

  final _images = <Photo, ui.Image>{};
  final _sharp = <Photo, ui.Image>{};
  final _fade = <Photo, double>{};
  final _asked = <String>{};
  final _streams = <(ImageStream, ImageStreamListener)>[];
  bool _disposed = false;

  ui.Image? image(Photo p) => _sharp[p] ?? _images[p];
  double opacity(Photo p) => _fade[p] ?? 0;

  void loadAll() {
    for (final p in Photo.values) {
      _load(p, _small, _images);
    }
  }

  /// A sharper copy, for a polaroid that is held up.
  void sharpen(Photo p) => _load(p, _large, _sharp);

  /// Moves the fades along. Returns whether any is still going.
  bool step(double dt) {
    var busy = false;
    for (final p in _fade.keys) {
      final f = _fade[p]!;
      if (f >= 1) continue;
      _fade[p] = (f + dt * 3).clamp(0.0, 1.0);
      busy = true;
    }
    return busy;
  }

  void _load(Photo p, int size, Map<Photo, ui.Image> into) {
    final url = p.url(size);
    if (!_asked.add(url)) return;
    final stream = NetworkImage(url).resolve(ImageConfiguration.empty);
    final listener = ImageStreamListener((info, _) {
      if (!_disposed) {
        into[p]?.dispose();
        into[p] = info.image.clone();
        _fade.putIfAbsent(p, () => 0);
        onArrive();
      }
      info.dispose();
    }, onError: (_, _) => _asked.remove(url));
    stream.addListener(listener);
    _streams.add((stream, listener));
  }

  void dispose() {
    _disposed = true;
    for (final (stream, listener) in _streams) {
      stream.removeListener(listener);
    }
    for (final image in [..._images.values, ..._sharp.values]) {
      image.dispose();
    }
  }
}
