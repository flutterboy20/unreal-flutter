import 'package:flutter/painting.dart';

class Track {
  const Track(this.title, this.artist, this.tint);

  final String title;
  final String artist;

  /// Average cover colour, sampled from the image at asset-prep time.
  final Color tint;
}

const _dir = 'assets/designs/vinyl-constellation';

String coverPath(int track) => '$_dir/c${(track + 1).toString().padLeft(2, '0')}.jpg';

/// Covers are Unsplash photos via Picsum (free licence). Names are invented.
const tracks = <Track>[
  Track('Paddle Out', 'Mira Holt', Color(0xFF626465)),
  Track('Fjordlight', 'North Wire', Color(0xFF2E9DEE)),
  Track('Blanket Fort', 'Ollie Marsh', Color(0xFFA0897F)),
  Track('Spillway', 'Ines Varga', Color(0xFFC8ADAC)),
  Track('Tall Pines', 'Atlas Kid', Color(0xFF72644D)),
  Track('Cliffside', 'Juno Bay', Color(0xFF587F92)),
  Track('Snooze Button', 'Pug Club', Color(0xFFA7848C)),
  Track('Jelly Drift', 'Coral Theory', Color(0xFF5B4978)),
  Track('Lioness', 'Ama Reyes', Color(0xFF5D4738)),
  Track('Berry Riot', 'Strawberry Coast', Color(0xFFCA234D)),
  Track('Walrus Waltz', 'Polar Social', Color(0xFFC99568)),
  Track('Sneaker Sunday', 'Lo-Fi Leo', Color(0xFF9F8A6B)),
  Track('Pink Stems', 'Hana Sato', Color(0xFF9F94AB)),
  Track('Golden Hour', 'Field Notes', Color(0xFFC6770C)),
  Track('Bench Talk', 'Two Strangers', Color(0xFFD09449)),
  Track('Tunnel Vision', 'Echo Park', Color(0xFFA46338)),
  Track('Violet', 'Nadia Bloom', Color(0xFF8B58A3)),
  Track('Canal Street', 'Venice Tapes', Color(0xFFC3AB73)),
  Track('Summit Fever', 'Kai Okafor', Color(0xFFB79C68)),
  Track('Dune', 'Sahra', Color(0xFF712725)),
  Track('Highland', 'Moss Cow', Color(0xFFE6B59B)),
  Track('Harbor Lights', 'Ferry Boys', Color(0xFFC37D5D)),
  Track('Steep', 'Teahouse', Color(0xFFB39A83)),
  Track('Good Boy', 'Velvet Dog', Color(0xFF2C2432)),
  Track('Shutter', 'Kodak Hearts', Color(0xFF7B614B)),
  Track('Times Square', 'Neon Saints', Color(0xFF5E575B)),
  Track('Green Valley', 'The Hikers', Color(0xFF94AB64)),
  Track('Avenue', 'City Ghosts', Color(0xFF725F44)),
];

int wrapTrack(int i) => i % tracks.length;

/// Cover tint pushed toward a saturated mid tone so the ambient glow reads.
Color glowOf(int track) {
  final hsl = HSLColor.fromColor(tracks[track].tint);
  return hsl
      .withSaturation((hsl.saturation * 1.4).clamp(0.45, 0.85))
      .withLightness(0.42)
      .toColor();
}
