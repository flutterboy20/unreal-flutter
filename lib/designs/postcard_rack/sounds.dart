import 'dart:async';

import 'package:audioplayers/audioplayers.dart';

/// Everything the rack does that can be heard, cut from CC0 recordings by
/// Joseph Sardin (bigsoundbank.com). [takes] is the number of versions of a
/// sound, so it never repeats itself exactly.
enum RackSound {
  /// The bearing, one click at a time.
  tick(5),

  /// Cards and wire shaking when the rack is stopped by hand.
  rattle(2),

  /// A card sliding out of its basket.
  pull(2),
  flip(2),

  /// A card landing back in its basket.
  drop(1),
  write(1),
  stamp(1);

  const RackSound(this.takes);

  final int takes;

  String asset(int take) => 'designs/postcard-rack/sounds/$name${take + 1}.wav';
}

/// Short, preloaded sounds. Every failure is silent: a browser that blocks
/// audio must never get in the way of the rack.
class PostcardRackSounds {
  final _players = <RackSound, List<AudioPlayer>>{};
  final _last = <RackSound, int>{};
  bool _disposed = false;

  Future<void> load() async {
    try {
      await AudioPlayer.global.setAudioContext(
        // Media volume, on top of the user's music.
        AudioContextConfig(focus: AudioContextConfigFocus.mixWithOthers).build(),
      );
    } catch (_) {}
    await Future.wait([
      for (final s in RackSound.values)
        for (var take = 0; take < s.takes; take++) _prepare(s, take),
    ]);
  }

  Future<void> _prepare(RackSound sound, int take) async {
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

  void play(RackSound sound, {double volume = 1}) {
    final players = _players[sound];
    if (players == null || players.isEmpty) return;
    final i = ((_last[sound] ?? -1) + 1) % players.length;
    _last[sound] = i;
    unawaited(_start(players[i], volume.clamp(0.0, 1.0)));
  }

  /// Cuts a sound short, such as the pen when the card is turned away.
  void stop(RackSound sound) {
    for (final p in _players[sound] ?? const <AudioPlayer>[]) {
      unawaited(p.stop().catchError((_) {}));
    }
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
