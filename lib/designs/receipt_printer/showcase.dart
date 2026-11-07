import 'package:flutter/widgets.dart';

import '../../core/showcase/showcase_driver.dart';

/// Widgets the showcase script targets.
abstract final class ReceiptPrinterKeys {
  static const button = ValueKey('receipt-printer/button');
  static const paper = ValueKey('receipt-printer/paper');
}

/// Scripted demo for screen recordings: the gallery's play button, or
/// /d/receipt-printer?autoplay=1&loop=1.
/// Warm-up → print → count-up + stamp → tug → tear-off → back to start.
Future<void> showcase(ShowcaseDriver d) async {
  await d.wait(1500);
  await d.tap(ReceiptPrinterKeys.button);
  await d.wait(4600);
  // A gentle tug that springs back, then a real tear.
  await d.drag(ReceiptPrinterKeys.paper, const Offset(0, 46), ms: 380, from: const Alignment(0, 0.6));
  await d.wait(700);
  await d.drag(ReceiptPrinterKeys.paper, const Offset(0, 170), ms: 420, curve: Curves.easeIn, from: const Alignment(0, 0.6));
  await d.wait(1900);
}
