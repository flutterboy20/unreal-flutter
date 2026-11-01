import 'package:flutter/widgets.dart';

import '../../core/design_entry.dart';
import 'bookmark_warp_screen.dart';
import 'showcase.dart';

final entry = DesignEntry(
  slug: 'bookmark-warp',
  title: 'Bookmark Warp',
  accent: const Color(0xFFA57CFF),
  thumbnail: 'assets/designs/bookmark-warp/thumb.jpg',
  builder: (_) => const BookmarkWarpScreen(),
  showcase: showcase,
);
