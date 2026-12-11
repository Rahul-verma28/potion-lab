import 'dart:async';

import '../game/motion.dart';
import 'ad_policy.dart';
import 'ad_service.dart';
import 'audio_service.dart';
import 'audioplayers_backend.dart';
import 'game_state.dart';
import 'hive_progress_store.dart';
import 'purchases.dart';
import 'settings.dart';

/// Shared app services. Created once in main() before the first frame.
class AppServices {
  AppServices({
    required this.settings,
    required this.audio,
    required this.game,
    required this.ads,
    required this.purchases,
  });

  final AppSettings settings;
  final AudioService audio;
  final GameState game;
  final AdService ads;
  final PurchaseService purchases;

  static late AppServices instance;

  /// Loads saved settings and progress and builds the real services.
  static Future<AppServices> create() async {
    await HiveProgressStore.init();
    final settings = await AppSettings.load();
    final audio = AudioService(settings, AudioplayersBackend());
    final store = HiveProgressStore();
    final game = GameState(store, await store.load());
    // Reduce Motion from Settings drives the board animations too.
    Motion.reduce = settings.reduceMotion;
    settings.addListener(() => Motion.reduce = settings.reduceMotion);

    final purchases = StorePurchaseService();
    purchases.onGrant = (grant, _) {
      game.applyGrant(coins: grant.coins, theme: grant.theme);
    };
    await purchases.start();
    final ads = GoogleAdService(
      policy: AdPolicy(adsRemoved: purchases.removeAdsOwned),
      clock: DateTime.now,
    );
    // Start ad initialization in the background so app launch stays instant.
    unawaited(ads.start().catchError((Object _) {}));
    return AppServices(
      settings: settings,
      audio: audio,
      game: game,
      ads: ads,
      purchases: purchases,
    );
  }
}
