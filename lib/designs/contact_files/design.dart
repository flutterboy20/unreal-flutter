import 'package:flutter/widgets.dart';

import '../../core/design_entry.dart';
import 'contact_files_screen.dart';
import 'showcase.dart';

/// Recreated from a clip shared by 共感 | UX有Chill (designer unknown), in color.
final entry = DesignEntry(
  slug: 'contact-files',
  title: 'Contact Files',
  accent: const Color(0xFFFF6A4D),
  thumbnail: 'assets/designs/contact-files/thumb.jpg',
  builder: (_) => const ContactFilesScreen(),
  showcase: showcase,
);
