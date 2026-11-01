import 'package:flutter/widgets.dart';

import 'showcase/showcase_driver.dart';

/// One design, as listed in the gallery.
class DesignEntry {
  const DesignEntry({
    required this.slug,
    required this.title,
    required this.builder,
    this.accent = const Color(0xFF7C5CFF),
    this.thumbnail,
    this.showcase,
  });

  /// kebab-case id used in the URL: `/d/<slug>`.
  final String slug;
  final String title;

  /// Gallery tile color when there is no [thumbnail].
  final Color accent;

  /// Optional asset path for the gallery tile.
  final String? thumbnail;

  final WidgetBuilder builder;

  /// Scripted demo for screen recordings. See [ShowcaseDriver].
  final ShowcaseScript? showcase;
}
