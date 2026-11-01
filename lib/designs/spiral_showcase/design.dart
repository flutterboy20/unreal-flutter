import 'package:flutter/widgets.dart';

import '../../core/design_entry.dart';
import 'spiral_showcase_screen.dart';
import 'showcase.dart';

final entry = DesignEntry(
  slug: 'spiral-showcase',
  title: 'Spiral Showcase',
  accent: const Color(0xFFE8513A),
  thumbnail: 'assets/designs/spiral-showcase/thumb.jpg',
  builder: (_) => const SpiralShowcaseScreen(),
  showcase: showcase,
);
