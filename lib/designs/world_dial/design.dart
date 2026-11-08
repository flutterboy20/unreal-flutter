import 'package:flutter/widgets.dart';

import '../../core/design_entry.dart';
import 'showcase.dart';
import 'world_dial_screen.dart';

/// Recreated from a downloaded video (designer unknown).
/// See designs/world-dial/reference/credit.md.
final entry = DesignEntry(
  slug: 'world-dial',
  title: 'World Dial',
  accent: const Color(0xFF864240),
  thumbnail: 'assets/designs/world-dial/thumb.jpg',
  builder: (_) => const WorldDialScreen(),
  showcase: showcase,
);
