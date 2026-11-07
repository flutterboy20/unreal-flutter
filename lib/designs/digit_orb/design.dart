import 'package:flutter/widgets.dart';

import '../../core/design_entry.dart';
import 'digit_orb_screen.dart';
import 'showcase.dart';

/// Recreated from: https://www.pinterest.com/pin/1110629958149902755/
final entry = DesignEntry(
  slug: 'digit-orb',
  title: 'Digit Orb',
  accent: const Color(0xFFFFFFFF),
  thumbnail: 'assets/designs/digit-orb/thumb.jpg',
  builder: (_) => const DigitOrbScreen(),
  showcase: showcase,
);
