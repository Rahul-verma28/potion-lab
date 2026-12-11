import 'dart:math' as math;

import 'settings.dart';

/// Sound effects (spec section 8). Each maps to `assets/audio/<name>.m4a`.
enum Sfx {
  tap('tap'),
  lift('lift'),
  pour('pour'),
  splash('splash'),
  bonk('bonk'),
  frozenCrack('frozen_crack'),
  thawChime('thaw_chime'),
  winFanfare('win_fanfare'),
  starChime('star_chime'),
  coin('coin'),
  buttonTap('button_tap'),
  undoWhoosh('undo_whoosh'),
  hintSparkle('hint_sparkle'),
  modalOpen('modal_open'),
  modalClose('modal_close');

  const Sfx(this.file);
  final String file;
}

/// Looped background music (spec section 8).
enum Music {
  menu('music_menu'),
  gameplay('music_gameplay'),
  winStinger('music_win_stinger');

  const Music(this.file);
  final String file;
}

/// Playback sink. The app uses [AudioplayersBackend]; tests use a fake.
abstract class SoundBackend {
  /// Plays a one-shot effect at [volume] (0..1) and playback [rate].
  Future<void> playEffect(String file, {required double volume, required double rate});

  /// Starts [file] looping at [volume], replacing any music that was playing.
  Future<void> playLoop(String file, {required double volume});

  /// Changes the music volume without restarting the loop.
  Future<void> setLoopVolume(double volume);

  Future<void> stopLoop();

  Future<void> pauseAll();
  Future<void> resumeAll();
}

/// Sound and music for the whole app. All calls are safe to make at any time:
/// disabled or backgrounded audio is simply skipped.
class AudioService {
  AudioService(this.settings, this.backend, {math.Random? rng})
      : _rng = rng ?? math.Random();

  final AppSettings settings;
  final SoundBackend backend;
  final math.Random _rng;

  bool _ducked = false;
  bool _inBackground = false;
  Music? _currentMusic;

  /// Pitch multiplier for a pour, so each color sounds a little different
  /// (spec section 8: pour pitch varies by color index).
  static double pourRate(int colorIndex) =>
      (0.9 + 0.04 * colorIndex).clamp(0.8, 1.3).toDouble();

  /// Random ±3% pitch jitter so repeated effects do not sound identical.
  double jitter() => 1 + (_rng.nextDouble() * 0.06 - 0.03);

  double get _musicVolume =>
      settings.musicVolume * (_ducked ? 0.5 : 1.0);

  Future<void> playSfx(Sfx sfx, {int colorIndex = 0}) async {
    if (!settings.sfxEnabled || _inBackground) return;
    final base = sfx == Sfx.pour ? pourRate(colorIndex) : 1.0;
    await backend.playEffect(
      sfx.file,
      volume: settings.sfxVolume,
      rate: base * jitter(),
    );
  }

  Future<void> playMusic(Music track) async {
    _currentMusic = track;
    if (!settings.musicEnabled || _inBackground) {
      await backend.stopLoop();
      return;
    }
    await backend.playLoop(track.file, volume: _musicVolume);
  }

  /// Plays the win stinger once (spec section 8). It does not loop.
  Future<void> playStinger() async {
    if (!settings.musicEnabled || _inBackground) return;
    await backend.playEffect(Music.winStinger.file,
        volume: _musicVolume, rate: 1);
  }

  Future<void> stopMusic() async {
    _currentMusic = null;
    await backend.stopLoop();
  }

  /// Lowers music by half while a rewarded ad or a dialog is up (spec section 8).
  Future<void> setDucked(bool ducked) async {
    if (_ducked == ducked) return;
    _ducked = ducked;
    if (settings.musicEnabled && _currentMusic != null) {
      await backend.setLoopVolume(_musicVolume);
    }
  }

  /// Applies the latest settings. Call after the player changes a toggle.
  Future<void> applySettings() async {
    if (!settings.musicEnabled) {
      await backend.stopLoop();
      return;
    }
    final track = _currentMusic;
    if (track != null) {
      await backend.playLoop(track.file, volume: _musicVolume);
    }
  }

  /// App moved to the background: pause everything.
  Future<void> onBackground() async {
    _inBackground = true;
    await backend.pauseAll();
  }

  /// App came back: resume music if it was playing.
  Future<void> onForeground() async {
    _inBackground = false;
    await backend.resumeAll();
  }

  bool get isInBackground => _inBackground;
  bool get isDucked => _ducked;
}
