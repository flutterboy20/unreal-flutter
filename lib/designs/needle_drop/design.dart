import 'package:flutter/widgets.dart';

import '../../core/design_entry.dart';
import 'needle_drop_screen.dart';
import 'showcase.dart';

final entry = DesignEntry(
  slug: 'needle-drop',
  title: 'Needle Drop',
  accent: const Color(0xFF592736),
  thumbnail: 'assets/designs/needle-drop/thumb.jpg',
  builder: (_) => const NeedleDropScreen(),
  showcase: showcase,
);
