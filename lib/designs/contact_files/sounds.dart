import 'dart:async';

import 'package:audioplayers/audioplayers.dart';

/// Everything on the table that can be heard, cut from CC0 recordings by
/// Joseph Sardin (bigsoundbank.com). [takes] is the number of versions of a
/// sound, so it never repeats itself exactly.
enum FileSound {
  /// One folder edge running past the finger.
  tick(5),

  /// A folder leaving the drawer, and landing back in it.
  slide(1),
  drop(1),

  /// The letters fanning out, and one sheet on its own.
  fan(1),
  flick(2),

  /// The flap of an envelope, and the note behind it.
  flap(1),
  pen(1),
  stamp(1);

  const FileSound(this.takes);

  final int takes;

  String asset(int take) => 'designs/contact-files/sounds/$name${take + 1}.wav';
}

/// Short, preloaded sounds. Every failure is silent: a browser that blocks
/// audio must never get in the way of the drawer.
class ContactFilesSounds {
  final _players = <FileSound, List<AudioPlayer>>{};
  final _last = <FileSound, int>{};
  bool _disposed = false;

  Future<void> load() async {
    try {
      await AudioPlayer.global.setAudioContext(
        // Media volume, on top of the user's music.
        AudioContextConfig(focus: AudioContextConfigFocus.mixWithOthers).build(),
      );
    } catch (_) {}
    await Future.wait([
      for (final s in FileSound.values)
        for (var take = 0; take < s.takes; take++) _prepare(s, take),
    ]);
  }

  Future<void> _prepare(FileSound sound, int take) async {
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

  void play(FileSound sound, {double volume = 1}) {
    final players = _players[sound];
    if (players == null || players.isEmpty) return;
    final i = ((_last[sound] ?? -1) + 1) % players.length;
    _last[sound] = i;
    unawaited(_start(players[i], volume.clamp(0.0, 1.0)));
  }

  /// Cuts a sound short, such as the pen when the note is put away.
  void stop(FileSound sound) {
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
