import 'package:flutter/widgets.dart';

import '../../core/design_entry.dart';
import 'zipper_unlock_screen.dart';
import 'showcase.dart';

final entry = DesignEntry(
  slug: 'zipper-unlock',
  title: 'Zipper Unlock',
  accent: const Color(0xFF0049E1),
  thumbnail: 'assets/designs/zipper-unlock/thumb.jpg',
  builder: (_) => const ZipperUnlockScreen(),
  showcase: showcase,
);
