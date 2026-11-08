import 'package:flutter/widgets.dart';

import '../../core/design_entry.dart';
import 'pinch_pages_screen.dart';
import 'showcase.dart';

/// Recreated from a Pinterest video (designer unknown; UI in the style of the
/// Dot app by New Computer). See designs/pinch-pages/reference/credit.md.
final entry = DesignEntry(
  slug: 'pinch-pages',
  title: 'Pinch Pages',
  accent: const Color(0xFF9A6B7C),
  thumbnail: 'assets/designs/pinch-pages/thumb.jpg',
  builder: (_) => const PinchPagesScreen(),
  showcase: showcase,
);
