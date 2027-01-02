import 'package:flutter/widgets.dart';

import '../../core/design_entry.dart';
import 'card_toss_screen.dart';
import 'showcase.dart';

/// Recreated from https://github.com/Roaa94/flutter_cool_card_swiper by Roaa
/// Khaddam, after a SwiftUI original by Philip Davis, with bank cards.
final entry = DesignEntry(
  slug: 'card-toss',
  title: 'Card Toss',
  accent: const Color(0xFFFF4B2E),
  thumbnail: 'assets/designs/card-toss/thumb.jpg',
  builder: (_) => const CardTossScreen(),
  showcase: showcase,
);
