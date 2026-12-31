import 'package:flutter/widgets.dart';

import '../../core/showcase/showcase_driver.dart';

/// Widgets the showcase script targets.
abstract final class ContactFilesKeys {
  static const stage = ValueKey('contact-files/stage');
  static const pocket = ValueKey('contact-files/pocket');
  static const envelope = ValueKey('contact-files/envelope');
  static const polaroid = ValueKey('contact-files/polaroid');
  static const sunk = ValueKey('contact-files/sunk');
  static const action = ValueKey('contact-files/action');

  static ValueKey<String> folder(int i) => ValueKey('contact-files/folder-$i');
}

/// Scripted demo for screen recordings: run through the drawer, take out a
/// folder, spread the letters, read one, write back, and put it all away.
Future<void> showcase(ShowcaseDriver d) async {
  await d.wait(1350);
  await d.swipe(ContactFilesKeys.stage, const Offset(0, -230), ms: 220);
  await d.wait(1050);
  await d.swipe(ContactFilesKeys.stage, const Offset(0, 260), ms: 220);
  await d.wait(1350);
  // Ben.
  await d.tap(ContactFilesKeys.folder(4), at: const Alignment(0.1, 0.95));
  await d.wait(850);
  await d.tap(ContactFilesKeys.pocket, at: const Alignment(0.1, 0.2));
  await d.wait(1150);
  await d.tap(ContactFilesKeys.envelope, at: const Alignment(0.1, 0.2));
  await d.wait(3700);
  await d.tapAt(d.rectOf(ContactFilesKeys.stage).center + const Offset(0, 330));
  await d.wait(1000);
  await d.tap(ContactFilesKeys.action, at: const Alignment(0.1, 0));
  await d.wait(800);
  await d.tap(ContactFilesKeys.action, at: const Alignment(0.1, 0));
  await d.wait(3000);
  await d.drag(ContactFilesKeys.envelope, const Offset(40, 330), ms: 620, curve: Curves.easeInOutCubic);
  await d.wait(1300);
}
