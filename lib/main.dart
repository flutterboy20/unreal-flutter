import 'package:flutter/material.dart';
import 'package:flutter_web_plugins/url_strategy.dart';

import 'app.dart';

void main() {
  // Clean URLs on web (/d/<slug>) so capture scripts can deep-link to a design.
  usePathUrlStrategy();
  runApp(const UnrealApp());
}
