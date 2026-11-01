import 'package:flutter/widgets.dart';

import '../../core/design_entry.dart';
import 'crowd_connect_screen.dart';
import 'showcase.dart';

final entry = DesignEntry(
  slug: 'crowd-connect',
  title: 'Crowd Connect',
  accent: const Color(0xFF5B7FE0),
  thumbnail: 'assets/designs/crowd-connect/thumb.jpg',
  builder: (_) => const CrowdConnectScreen(),
  showcase: showcase,
);
