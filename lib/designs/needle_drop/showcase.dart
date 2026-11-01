import 'package:flutter/widgets.dart';

import '../../core/showcase/showcase_driver.dart';
import 'albums.dart';

/// Widgets the showcase script targets. Put these keys on them in the screen.
abstract final class NeedleDropKeys {
  static const crate = ValueKey('needle-drop/crate');
  static const armHead = ValueKey('needle-drop/arm-head');
  static const continueButton = ValueKey('needle-drop/continue');
  static const skip = ValueKey('needle-drop/skip');

  static ValueKey<String> face(int album) => ValueKey('needle-drop/face/$album');
}

/// A photo sleeve showing a decent strip of face just above the crate's
/// centre, like the one tapped in the design. Where the fling lands
/// varies a little between runs, so the pick is found rather than fixed.
Key _photoAboveCentre(ShowcaseDriver d) {
  final screen = d.rectOf(NeedleDropKeys.crate);
  Key? best;
  var bestScore = double.infinity;
  for (var i = 0; i < albums.length; i++) {
    final key = NeedleDropKeys.face(i);
    if (albums[i].cover == null || !d.exists(key)) continue;
    final r = d.rectOf(key);
    if (r.height < 18) continue;
    final score = (r.center.dy - screen.height * 0.43).abs();
    if (r.center.dy < screen.height * 0.5 && score < bestScore) {
      bestScore = score;
      best = key;
    }
  }
  return best ?? NeedleDropKeys.face(startAlbum - 1);
}

/// Scripted demo for screen recordings: the gallery's play button, or
/// /d/needle-drop?autoplay=1&loop=1. The crate rises in, is scrolled and
/// flung, a sleeve flips up and gives up its record, then the tonearm is
/// dragged onto the vinyl and it spins up.
Future<void> showcase(ShowcaseDriver d) async {
  await d.wait(1300);
  await d.drag(NeedleDropKeys.crate, const Offset(0, -260), ms: 750);
  await d.wait(500);
  await d.swipe(NeedleDropKeys.crate, const Offset(0, 120));
  await d.wait(1100);
  await d.tap(_photoAboveCentre(d));
  await d.wait(4900);
  await d.drag(NeedleDropKeys.armHead, const Offset(-150, -22), ms: 850);
  await d.wait(3000);
}
