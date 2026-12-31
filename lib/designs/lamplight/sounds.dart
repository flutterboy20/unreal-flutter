import 'dart:async';
import 'dart:math' as math;

import 'package:audioplayers/audioplayers.dart';

enum LampSound {
  key1('key1', 3),
  key2('key2', 3),
  key3('key3', 3),
  space('space', 2),
  bell('bell', 1),
  carriageReturn('return', 1),
  lamp('lamp', 2),
  paper('paper', 1);

  const LampSound(this.file, this.voices);

  final String file;

  /// Players kept ready, so fast repeats overlap instead of cutting off.
  final int voices;
}

/// Short, preloaded typewriter sounds. Every failure is silent: a browser that
/// blocks audio or a phone without it must never break typing.
class LamplightSounds {
  bool muted = false;

  final _voices = <LampSound, List<AudioPlayer>>{};
  final _next = <LampSound, int>{};
  final _random = math.Random();
  bool _disposed = false;

  Future<void> load() async {
    try {
      await AudioPlayer.global.setAudioContext(
        // Keep the user's music playing, and stay quiet in silent mode.
        AudioContextConfig(
          focus: AudioContextConfigFocus.mixWithOthers,
          respectSilence: true,
        ).build(),
      );
    } catch (_) {}
    await Future.wait([for (final s in LampSound.values) _prepare(s)]);
  }

  Future<void> _prepare(LampSound sound) async {
    for (var i = 0; i < sound.voices; i++) {
      if (_disposed) return;
      final player = AudioPlayer();
      try {
        await player.setPlayerMode(PlayerMode.lowLatency);
        await player.setReleaseMode(ReleaseMode.stop);
        await player.setSource(AssetSource('designs/lamplight/sounds/${sound.file}.wav'));
        if (_disposed) {
          unawaited(player.dispose());
          return;
        }
        (_voices[sound] ??= []).add(player);
      } catch (_) {
        unawaited(player.dispose().catchError((_) {}));
      }
    }
  }

  void key() => play(
    const [LampSound.key1, LampSound.key2, LampSound.key3][_random.nextInt(3)],
    volume: 0.7 + _random.nextDouble() * 0.3,
  );

  void play(LampSound sound, {double volume = 1}) {
    final voices = _voices[sound];
    if (muted || voices == null || voices.isEmpty) return;
    final i = _next[sound] ?? 0;
    _next[sound] = i + 1;
    unawaited(_start(voices[i % voices.length], volume));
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
    for (final voices in _voices.values) {
      for (final p in voices) {
        unawaited(p.dispose().catchError((_) {}));
      }
    }
    _voices.clear();
  }
}
