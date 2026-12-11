import 'dart:math' as math;

import 'package:potion_lab/services/ad_service.dart';
import 'package:potion_lab/services/app_services.dart';
import 'package:potion_lab/services/purchases.dart';
import 'package:potion_lab/services/audio_service.dart';
import 'package:potion_lab/services/game_state.dart';
import 'package:potion_lab/services/progress.dart';
import 'package:potion_lab/services/settings.dart';

/// Records every playback call instead of making sound.
class FakeBackend implements SoundBackend {
  final List<String> calls = [];
  final List<double> effectRates = [];
  final List<double> effectVolumes = [];
  double? loopVolume;
  String? loopFile;
  bool loopStopped = false;
  bool paused = false;

  @override
  Future<void> playEffect(String file,
      {required double volume, required double rate}) async {
    calls.add('effect:$file');
    effectVolumes.add(volume);
    effectRates.add(rate);
  }

  @override
  Future<void> playLoop(String file, {required double volume}) async {
    calls.add('loop:$file');
    loopFile = file;
    loopVolume = volume;
    loopStopped = false;
  }

  @override
  Future<void> setLoopVolume(double volume) async {
    calls.add('loopVolume');
    loopVolume = volume;
  }

  @override
  Future<void> stopLoop() async {
    calls.add('stopLoop');
    loopStopped = true;
  }

  @override
  Future<void> pauseAll() async {
    calls.add('pauseAll');
    paused = true;
  }

  @override
  Future<void> resumeAll() async {
    calls.add('resumeAll');
    paused = false;
  }
}

/// Installs a silent audio service so widgets that read AppServices.instance
/// can run in tests. Returns the fake so tests can inspect it.
FakeBackend installFakeServices({AppSettings? settings, Progress? progress}) {
  final backend = FakeBackend();
  final s = settings ?? AppSettings();
  final store = MemoryProgressStore();
  AppServices.instance = AppServices(
    settings: s,
    audio: AudioService(s, backend, rng: math.Random(1)),
    game: GameState(store, progress ?? Progress(), rng: math.Random(2)),
    ads: FakeAdService(),
    purchases: FakePurchaseService(),
  );
  return backend;
}
