import 'package:audioplayers/audioplayers.dart';

import 'audio_service.dart';

/// Real playback through audioplayers. Effects use a small round-robin pool so
/// overlapping sounds (a pour during a splash) do not cut each other off.
class AudioplayersBackend implements SoundBackend {
  AudioplayersBackend({int effectPlayers = 4})
      : _effects = List<AudioPlayer>.generate(
          effectPlayers,
          (_) => AudioPlayer(playerId: 'sfx-${_nextId++}'),
        ) {
    // Respect the iOS silent switch (ambient session, which mixes with other audio).
    AudioPlayer.global.setAudioContext(AudioContext(
      iOS: AudioContextIOS(
        category: AVAudioSessionCategory.ambient,
      ),
      android: AudioContextAndroid(
        contentType: AndroidContentType.sonification,
        usageType: AndroidUsageType.game,
        audioFocus: AndroidAudioFocus.gainTransientMayDuck,
      ),
    ));
  }

  static int _nextId = 0;

  final List<AudioPlayer> _effects;
  int _nextEffect = 0;
  AudioPlayer? _music;

  @override
  Future<void> playEffect(String file,
      {required double volume, required double rate}) async {
    final p = _effects[_nextEffect];
    _nextEffect = (_nextEffect + 1) % _effects.length;
    await p.setVolume(volume);
    await p.setPlaybackRate(rate);
    await p.play(AssetSource('audio/$file.m4a'), mode: PlayerMode.lowLatency);
  }

  @override
  Future<void> playLoop(String file, {required double volume}) async {
    final p = _music ??= AudioPlayer(playerId: 'music');
    await p.setReleaseMode(ReleaseMode.loop);
    await p.setVolume(volume);
    await p.play(AssetSource('audio/$file.m4a'));
  }

  @override
  Future<void> setLoopVolume(double volume) async {
    await _music?.setVolume(volume);
  }

  @override
  Future<void> stopLoop() async {
    await _music?.stop();
  }

  @override
  Future<void> pauseAll() async {
    for (final p in _effects) {
      await p.pause();
    }
    await _music?.pause();
  }

  @override
  Future<void> resumeAll() async {
    await _music?.resume();
  }
}
