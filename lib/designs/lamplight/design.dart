import 'package:flutter/widgets.dart';

import '../../core/design_entry.dart';
import 'lamplight_screen.dart';
import 'showcase.dart';

/// Recreated from an intro clip pinned by bankasidra on Pinterest
/// (looks like the iOS app Platen).
final entry = DesignEntry(
  slug: 'lamplight',
  title: 'Lamplight',
  accent: const Color(0xFFEEDAB9),
  thumbnail: 'assets/designs/lamplight/thumb.jpg',
  builder: (_) => const LamplightScreen(),
  showcase: showcase,
);
