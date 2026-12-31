import 'dart:async';
import 'dart:math' as math;

import 'package:audioplayers/audioplayers.dart';

/// Every sound the machine makes, cut from CC0 recordings: an Olivetti Lettera 22
/// by keithpeter (freesound.org/s/123344), and the bell of a Hermes Precisa 305 by
/// Joseph Sardin (bigsoundbank.com). [flip], [slide] and [tear] are synthesized.
/// [takes] is the number of versions of a sound: real type bars never land the
/// same way twice.
enum LampSound {
  key(8),
  space(3),
  erase(3),

  /// Paper roller clicking over by one line.
  roller(2),
  bell(1),

  /// Carriage return, with the thud at the stop.
  carriageReturn(1, 'return'),
  lamp(1),

  /// Page pulled out of the machine.
  pull(1),

  /// Page wound into the machine.
  feed(1),

  /// One card flicked past in the box.
  flip(3),

  /// Stack of paper sliding.
  slide(1),

  /// Page torn up.
  tear(1);

  const LampSound(this.takes, [this._file]);

  final int takes;
  final String? _file;

  String asset(int take) => 'designs/lamplight/sounds/${_file ?? name}${take + 1}.wav';
}

/// Short, preloaded typewriter sounds. Every failure is silent: a browser that
/// blocks audio or a phone without it must never break typing.
class LamplightSounds {
  bool muted = false;

  final _players = <LampSound, List<AudioPlayer>>{};
  final _last = <LampSound, int>{};
  final _random = math.Random();
  bool _disposed = false;

  Future<void> load() async {
    try {
      await AudioPlayer.global.setAudioContext(
        // Media volume, on top of the user's music. Following the ringer
        // instead would silence typing on a muted phone, and Android's screen
        // recorder leaves ringer sounds out of the video.
        AudioContextConfig(focus: AudioContextConfigFocus.mixWithOthers).build(),
      );
    } catch (_) {}
    await Future.wait([
      for (final s in LampSound.values)
        for (var take = 0; take < s.takes; take++) _prepare(s, take),
    ]);
  }

  Future<void> _prepare(LampSound sound, int take) async {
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

  void play(LampSound sound, {double volume = 1}) {
    final players = _players[sound];
    if (muted || players == null || players.isEmpty) return;
    // Moves on by one or two takes, so the order isn't heard but a take has
    // time to ring out before it is needed again.
    final skip = players.length > 3 ? _random.nextInt(2) : 0;
    final i = ((_last[sound] ?? -1) + 1 + skip) % players.length;
    _last[sound] = i;
    unawaited(_start(players[i], volume));
  }

  /// A letter, struck a little harder or softer each time.
  void key() => play(LampSound.key, volume: 0.84 + _random.nextDouble() * 0.16);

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
