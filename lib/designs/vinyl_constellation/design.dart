import 'package:flutter/widgets.dart';

import '../../core/design_entry.dart';
import 'vinyl_constellation_screen.dart';
import 'showcase.dart';

final entry = DesignEntry(
  slug: 'vinyl-constellation',
  title: 'Vinyl Constellation',
  accent: const Color(0xFFC31F35),
  thumbnail: 'assets/designs/vinyl-constellation/thumb.jpg',
  builder: (_) => const VinylConstellationScreen(),
  showcase: showcase,
);
