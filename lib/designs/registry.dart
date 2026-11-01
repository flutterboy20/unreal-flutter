import '../core/design_entry.dart';
import 'needle_drop/design.dart' as needle_drop;

/// Every design in the gallery, newest first.
final List<DesignEntry> designs = [
  needle_drop.entry,
];

DesignEntry? designBySlug(String slug) {
  for (final d in designs) {
    if (d.slug == slug) return d;
  }
  return null;
}
