import '../core/design_entry.dart';
import 'card_toss/design.dart' as card_toss;
import 'contact_files/design.dart' as contact_files;
import 'postcard_rack/design.dart' as postcard_rack;
import 'lamplight/design.dart' as lamplight;
import 'habit_fan/design.dart' as habit_fan;
import 'world_dial/design.dart' as world_dial;
import 'pinch_pages/design.dart' as pinch_pages;
import 'receipt_printer/design.dart' as receipt_printer;
import 'digit_orb/design.dart' as digit_orb;
import 'astro_planets/design.dart' as astro_planets;
import 'spiral_showcase/design.dart' as spiral_showcase;
import 'crowd_connect/design.dart' as crowd_connect;
import 'zipper_unlock/design.dart' as zipper_unlock;
import 'bookmark_warp/design.dart' as bookmark_warp;
import 'gyro_portal/design.dart' as gyro_portal;
import 'look_at_me/design.dart' as look_at_me;
import 'dream_journal/design.dart' as dream_journal;
import 'vinyl_constellation/design.dart' as vinyl_constellation;
import 'needle_drop/design.dart' as needle_drop;

/// Every design in the gallery, newest first.
final List<DesignEntry> designs = [
  card_toss.entry,
  contact_files.entry,
  postcard_rack.entry,
  lamplight.entry,
  habit_fan.entry,
  world_dial.entry,
  pinch_pages.entry,
  receipt_printer.entry,
  digit_orb.entry,
  astro_planets.entry,
  spiral_showcase.entry,
  crowd_connect.entry,
  zipper_unlock.entry,
  bookmark_warp.entry,
  gyro_portal.entry,
  look_at_me.entry,
  dream_journal.entry,
  vinyl_constellation.entry,
  needle_drop.entry,
];

DesignEntry? designBySlug(String slug) {
  for (final d in designs) {
    if (d.slug == slug) return d;
  }
  return null;
}
