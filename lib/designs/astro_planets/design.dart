import 'package:flutter/widgets.dart';

import '../../core/design_entry.dart';
import 'astro_planets_screen.dart';
import 'showcase.dart';

/// Recreated from: user-supplied image (XORE concept)
final entry = DesignEntry(
  slug: 'astro-planets',
  title: 'Astro Planets',
  accent: const Color(0xFFFC853F),
  thumbnail: 'assets/designs/astro-planets/thumb.jpg',
  builder: (_) => const AstroPlanetsScreen(),
  showcase: showcase,
);
