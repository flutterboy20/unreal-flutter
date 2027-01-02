import 'dart:async';

import 'package:audioplayers/audioplayers.dart';

/// Everything the cards do that can be heard, cut from CC0 recordings by
/// Joseph Sardin (bigsoundbank.com). [takes] is the number of versions of a
/// sound, so it never repeats itself exactly.
enum TossSound {
  /// A card leaving the stack, and landing behind it.
  toss(3),
  land(2),

  /// The front card turned over in place.
  flip(2);

  const TossSound(this.takes);

  final int takes;

  String asset(int take) => 'designs/card-toss/sounds/$name${take + 1}.wav';
}

/// Short, preloaded sounds. Every failure is silent: a browser that blocks
/// audio must never get in the way of the cards.
class CardTossSounds {
  final _players = <TossSound, List<AudioPlayer>>{};
  final _last = <TossSound, int>{};
  bool _disposed = false;

  Future<void> load() async {
    try {
      await AudioPlayer.global.setAudioContext(
        // Media volume, on top of the user's music.
        AudioContextConfig(focus: AudioContextConfigFocus.mixWithOthers).build(),
      );
    } catch (_) {}
    await Future.wait([
      for (final s in TossSound.values)
        for (var take = 0; take < s.takes; take++) _prepare(s, take),
    ]);
  }

  Future<void> _prepare(TossSound sound, int take) async {
    final player = AudioPlayer();
    try {
      await player.setPlayerMode(PlayerMode.lowLatency);
      await player.setReleaseMode(ReleaseMode.stop);
      await player.setSource(AssetSource(sound.asset(take)));
      if (!_disposed) {
        (_players[sound] ??= []).add(player);
        return;
      }
    } catch (_) {}
    unawaited(player.dispose().catchError((_) {}));
  }

  void play(TossSound sound, {double volume = 1}) {
    final players = _players[sound];
    if (players == null || players.isEmpty) return;
    final i = ((_last[sound] ?? -1) + 1) % players.length;
    _last[sound] = i;
    unawaited(_start(players[i], volume.clamp(0.0, 1.0)));
  }

  Future<void> _start(AudioPlayer player, double volume) async {
    try {
      await player.stop();
      await player.setVolume(volume);
      await player.resume();
    } catch (_) {}
  }

  void dispose() {
    _disposed = true;
    for (final players in _players.values) {
      for (final p in players) {
        unawaited(p.dispose().catchError((_) {}));
      }
    }
    _players.clear();
  }
}
