import 'package:flutter/widgets.dart';

import '../../../core/widgets/asset_slot.dart';
import '../theme.dart';
import 'globe_card.dart';
import 'ho_card.dart';
import 'restart_card.dart';

/// Deck order, front (the hero) to back. Index 0 rests at the spiral's
/// center and the last card on its outermost turn.
abstract final class SpiralFaces {
  static const _dir = 'assets/designs/spiral-showcase';

  static const photos = <(String, String, Color)>[
    ('hero', 'Bald man portrait', Color(0xFF353535)),
    ('beige', 'Beige 3D form', Color(0xFFD9D0C2)),
    ('coral', 'Iridescent ribbon', Color(0xFFE8513A)),
    ('green', 'Green 3D form', Color(0xFF2E6B3F)),
    ('oo', 'Yellow poster', Color(0xFFFFCC00)),
    ('boot', 'White boot', Color(0xFFE6E6E6)),
    ('ho', '', Color(0x00000000)),
    ('profile', 'Profile portrait', Color(0xFFBDBDBD)),
    ('chair', 'Red lattice chair', Color(0xFFE0E0E0)),
    ('restart', '', Color(0x00000000)),
    ('fog', 'Figure in fog', Color(0xFFD5D5D5)),
    ('boy', '3D boy', Color(0xFF1E4FE0)),
    ('globe', '', Color(0x00000000)),
    ('mouth', 'Mouth close-up', Color(0xFF6B4632)),
    ('vase', 'Stacked vase', Color(0xFF9AA69B)),
    ('hood', 'Neon hood', Color(0xFF3A3A3A)),
    ('cushion', 'Red leather', Color(0xFF7A1010)),
    ('callas', 'Calla lilies', Color(0xFFBDBDBD)),
    ('striped', 'Striped knit', Color(0xFFC81E1E)),
    ('lips', 'Red lips', Color(0xFFE8D7CF)),
  ];

  static int get count => photos.length;

  /// Index of the chair card, which the showcase taps.
  static const chair = 8;

  static Widget build(int i) => switch (photos[i].$1) {
    'ho' => const HoCard(),
    'restart' => const RestartCard(),
    'globe' => const GlobeCard(),
    final name => AssetSlot(
      '$_dir/$name.png',
      label: photos[i].$2,
      width: SpiralShowcaseSpace.cardWidth * 1.6,
      height: SpiralShowcaseSpace.cardHeight * 1.6,
      fit: BoxFit.cover,
      tint: photos[i].$3,
    ),
  };

  static Iterable<String> get assetPaths => photos
      .where((p) => p.$2.isNotEmpty)
      .map((p) => '$_dir/${p.$1}.png');
}
