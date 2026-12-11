import 'dart:math' as math;

import 'package:flutter_test/flutter_test.dart';
import 'package:potion_lab/services/audio_service.dart';
import 'package:potion_lab/services/settings.dart';

import '../helpers/fake_audio.dart';

void main() {
  late FakeBackend backend;
  late AppSettings settings;
  late AudioService audio;

  setUp(() {
    backend = FakeBackend();
    settings = AppSettings();
    audio = AudioService(settings, backend, rng: math.Random(3));
  });

  test('defaults follow spec section 8: music 40%, effects 80%, all on', () {
    final s = AppSettings();
    expect(s.musicVolume, 0.4);
    expect(s.sfxVolume, 0.8);
    expect(s.sfxEnabled && s.musicEnabled && s.hapticsEnabled, isTrue);
  });

  test('effects play at the sound effects volume', () async {
    await audio.playSfx(Sfx.tap);
    expect(backend.calls, ['effect:tap']);
    expect(backend.effectVolumes.single, 0.8);
  });

  test('disabled effects make no calls', () async {
    settings.update(sfxEnabled: false);
    await audio.playSfx(Sfx.tap);
    expect(backend.calls, isEmpty);
  });

  test('pour pitch rises with the color index', () {
    expect(AudioService.pourRate(0), closeTo(0.9, 1e-9));
    expect(AudioService.pourRate(5), closeTo(1.1, 1e-9));
    expect(AudioService.pourRate(0) < AudioService.pourRate(5), isTrue);
  });

  test('pitch jitter stays within ±3% of the base rate', () async {
    for (var i = 0; i < 200; i++) {
      await audio.playSfx(Sfx.tap);
    }
    for (final rate in backend.effectRates) {
      expect(rate, inInclusiveRange(0.97, 1.03));
    }
    // Repeats are not all identical.
    expect(backend.effectRates.toSet().length, greaterThan(1));
  });

  test('music loops at the music volume', () async {
    await audio.playMusic(Music.gameplay);
    expect(backend.loopFile, 'music_gameplay');
    expect(backend.loopVolume, 0.4);
  });

  test('ducking halves the music volume and restores it', () async {
    await audio.playMusic(Music.gameplay);
    await audio.setDucked(true);
    expect(backend.loopVolume, closeTo(0.2, 1e-9));
    await audio.setDucked(false);
    expect(backend.loopVolume, closeTo(0.4, 1e-9));
  });

  test('turning music off stops the loop and playing music does nothing', () async {
    await audio.playMusic(Music.menu);
    settings.update(musicEnabled: false);
    await audio.applySettings();
    expect(backend.loopStopped, isTrue);

    backend.calls.clear();
    await audio.playMusic(Music.gameplay);
    expect(backend.calls, ['stopLoop']);
  });

  test('going to the background pauses audio and skips new sounds', () async {
    await audio.playMusic(Music.gameplay);
    await audio.onBackground();
    expect(backend.paused, isTrue);

    backend.calls.clear();
    await audio.playSfx(Sfx.tap);
    expect(backend.calls, isEmpty);

    await audio.onForeground();
    expect(backend.paused, isFalse);
  });

  test('the win stinger plays once as an effect, not as a loop', () async {
    await audio.playStinger();
    expect(backend.calls, ['effect:music_win_stinger']);
  });
}
