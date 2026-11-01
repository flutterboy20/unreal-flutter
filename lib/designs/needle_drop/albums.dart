import 'package:flutter/painting.dart';

/// One sleeve in the crate. Either a photo cover or a plain colour cover
/// with a single word on it, like the typographic sleeves in the design.
class Album {
  const Album(this.title, this.artist, this.tint, {this.cover, this.word, this.ink});

  final String title;
  final String artist;

  /// Average cover colour; drives the spine, the bottom glow and the record glow.
  final Color tint;
  final String? cover;
  final String? word;
  final Color? ink;
}

const _dir = 'assets/designs/needle-drop';

String _c(int n) => '$_dir/c${n.toString().padLeft(2, '0')}.jpg';

/// Covers are Unsplash photos via Picsum (free licence). Names are invented.
final albums = <Album>[
  Album('Paddle Out', 'Mira Holt', const Color(0xFF626465), cover: _c(1)),
  Album('Fjordlight', 'North Wire', const Color(0xFF2E9DEE), cover: _c(2)),
  const Album('paper moon', 'Lune', Color(0xFFF2F0EA), word: 'paper', ink: Color(0xFF1A1A1A)),
  Album('Blanket Fort', 'Ollie Marsh', const Color(0xFFA0897F), cover: _c(3)),
  Album('Spillway', 'Ines Varga', const Color(0xFFC8ADAC), cover: _c(4)),
  Album('Tall Pines', 'Atlas Kid', const Color(0xFF72644D), cover: _c(5)),
  Album('Cliffside', 'Juno Bay', const Color(0xFF587F92), cover: _c(6)),
  const Album('fizz', 'Lime Club', Color(0xFF8ACE00), word: 'fizz', ink: Color(0xFF111111)),
  Album('Berry Riot', 'Strawberry Coast', const Color(0xFFCA234D), cover: _c(10)),
  Album('Snooze Button', 'Pug Club', const Color(0xFFA7848C), cover: _c(7)),
  Album('Jelly Drift', 'Coral Theory', const Color(0xFF5B4978), cover: _c(8)),
  Album('Lioness', 'Ama Reyes', const Color(0xFF5D4738), cover: _c(9)),
  Album('Walrus Waltz', 'Polar Social', const Color(0xFFC99568), cover: _c(11)),
  const Album('OK!', 'Rosé Garage', Color(0xFFF2669A), word: 'OK!', ink: Color(0xFF151515)),
  Album('Sneaker Sunday', 'Lo-Fi Leo', const Color(0xFF9F8A6B), cover: _c(12)),
  Album('Pink Stems', 'Hana Sato', const Color(0xFF9F94AB), cover: _c(13)),
  Album('Golden Hour', 'Field Notes', const Color(0xFFC6770C), cover: _c(14)),
  Album('Bench Talk', 'Two Strangers', const Color(0xFFD09449), cover: _c(15)),
  Album('Tunnel Vision', 'Echo Park', const Color(0xFFA46338), cover: _c(16)),
  Album('Violet', 'Nadia Bloom', const Color(0xFF8B58A3), cover: _c(17)),
  Album('Canal Street', 'Venice Tapes', const Color(0xFFC3AB73), cover: _c(18)),
  const Album('night drive', 'Blue Hour', Color(0xFF1F3FBF), word: 'night', ink: Color(0xFFEDEDED)),
  Album('Summit Fever', 'Kai Okafor', const Color(0xFFB79C68), cover: _c(19)),
  Album('Dune', 'Sahra', const Color(0xFF712725), cover: _c(20)),
  Album('Highland', 'Moss Cow', const Color(0xFFE6B59B), cover: _c(21)),
  Album('Harbor Lights', 'Ferry Boys', const Color(0xFFC37D5D), cover: _c(22)),
  Album('Steep', 'Teahouse', const Color(0xFFB39A83), cover: _c(23)),
  Album('Good Boy', 'Velvet Dog', const Color(0xFF2C2432), cover: _c(24)),
  Album('Shutter', 'Kodak Hearts', const Color(0xFF7B614B), cover: _c(25)),
  Album('Times Square', 'Neon Saints', const Color(0xFF5E575B), cover: _c(26)),
  Album('Green Valley', 'The Hikers', const Color(0xFF94AB64), cover: _c(27)),
  Album('Avenue', 'City Ghosts', const Color(0xFF725F44), cover: _c(28)),
];

/// The card sitting edge-on at the crate's centre when the screen opens.
const startAlbum = 5;

/// Cover tint pushed to a saturated mid tone so glows read on black.
Color glowOf(Album album) {
  final hsl = HSLColor.fromColor(album.tint);
  return hsl
      .withSaturation((hsl.saturation * 1.4).clamp(0.45, 0.85))
      .withLightness(0.4)
      .toColor();
}

/// Sleeve edge colour for the spine strip: the cover tint, slightly deepened.
Color spineOf(Album album) => Color.lerp(album.tint, const Color(0xFF0A0A0A), 0.22)!;

/// Spine text colour that stays readable on [spineOf].
Color spineInkOf(Album album) =>
    spineOf(album).computeLuminance() > 0.45 ? const Color(0xFF111111) : const Color(0xFFFFFFFF);
