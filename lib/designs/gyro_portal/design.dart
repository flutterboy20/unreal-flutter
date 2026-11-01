import 'package:flutter/widgets.dart';

import '../../core/design_entry.dart';
import 'gyro_portal_screen.dart';
import 'showcase.dart';

final entry = DesignEntry(
  slug: 'gyro-portal',
  title: 'Gyro Portal',
  accent: const Color(0xFF6B4CA8),
  builder: (_) => const GyroPortalScreen(),
  thumbnail: 'assets/designs/gyro-portal/thumb.jpg',
  showcase: showcase,
);
