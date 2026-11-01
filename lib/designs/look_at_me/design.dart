import 'package:flutter/widgets.dart';

import '../../core/design_entry.dart';
import 'look_at_me_screen.dart';
import 'showcase.dart';

final entry = DesignEntry(
  slug: 'look-at-me',
  title: 'Look At Me',
  accent: const Color(0xFF000000),
  thumbnail: 'assets/designs/look-at-me/thumb.jpg',
  builder: (_) => const LookAtMeScreen(),
  showcase: showcase,
);
