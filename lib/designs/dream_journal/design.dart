import 'package:flutter/widgets.dart';

import '../../core/design_entry.dart';
import 'dream_journal_screen.dart';
import 'showcase.dart';

final entry = DesignEntry(
  slug: 'dream-journal',
  title: 'Dream Journal',
  accent: const Color(0xFF3C3A3D),
  thumbnail: 'assets/designs/dream-journal/thumb.jpg',
  builder: (_) => const DreamJournalScreen(),
  showcase: showcase,
);
