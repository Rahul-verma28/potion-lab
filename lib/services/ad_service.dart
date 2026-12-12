import 'dart:async';

import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:flutter/foundation.dart';
import 'package:google_mobile_ads/google_mobile_ads.dart';

import '../config/ad_config.dart';
import 'ad_policy.dart';

/// Result of asking for a rewarded ad.
enum RewardOutcome {
  /// The full video played and the reward is granted.
  rewarded,
  /// The player closed the ad early. No reward.
  dismissed,
  /// No ad is loaded yet. Loading has started; try again shortly.
  notReady,
  /// No internet connection. Reward buttons show the offline message.
  offline,
}

/// Ads and connectivity. Gameplay never waits on this: every call returns at
/// once, and ads are only offered when they are ready (spec section 9).
abstract class AdService extends ChangeNotifier {
  /// True when the device has a connection. Ads are only loaded when online.
  bool get online;

  bool get rewardedReady;

  /// Starts loading ads and watching connectivity. Safe to call more than once.
  Future<void> start();

  /// Shows the consent form where it is required (EU, UK, Switzerland, Gibraltar)
  /// and starts AdMob only if the user's choices allow ads. Call after the first
  /// frame, because the form needs an open screen. Never blocks gameplay.
  Future<void> requestConsent() async {}

  /// Opens the privacy options form, so the player can change their choice.
  Future<void> showPrivacyOptions() async {}

  /// Shows a rewarded ad. Grants the reward only after the full video plays.
  Future<RewardOutcome> showRewarded();

  /// Shows an interstitial if the policy allows it. Returns true if one showed.
  Future<bool> maybeShowInterstitial({
    required int completedLevel,
    required DateTime now,
  });
}

/// Google AdMob implementation with mediation-ready unit IDs from [AdConfig].
class GoogleAdService extends AdService {
  GoogleAdService({
    required this.policy,
    required this.clock,
  });

  final AdPolicy policy;
  final DateTime Function() clock;

  bool _online = false;
  RewardedAd? _rewarded;
  InterstitialAd? _interstitial;
  DateTime? _lastInterstitial;
  int _interstitialsToday = 0;
  String _day = '';
  StreamSubscription<List<ConnectivityResult>>? _sub;
  bool _started = false;

  @override
  bool get online => _online;

  @override
  bool get rewardedReady => _rewarded != null;

  bool _initialized = false;

  @override
  Future<void> start() async {
    if (_started) return;
    _started = true;
    final now = await Connectivity().checkConnectivity();
    _setOnline(_isOnline(now));
    // Reconnecting makes ads available again within seconds, without a restart.
    _sub = Connectivity().onConnectivityChanged.listen((results) {
      _setOnline(_isOnline(results));
    });
  }

  @override
  Future<void> requestConsent() async {
    final done = Completer<void>();
    void finish() {
      if (!done.isCompleted) done.complete();
    }

    ConsentInformation.instance.requestConsentInfoUpdate(
      ConsentRequestParameters(),
      () {
        // Shows the form only where the law requires it; otherwise it returns at once.
        ConsentForm.loadAndShowConsentFormIfRequired((FormError? _) async {
          await _initializeIfAllowed();
          finish();
        });
      },
      (FormError _) async {
        // Consent could not be checked. Ads still start in non-personalised mode
        // when Google says that is allowed.
        await _initializeIfAllowed();
        finish();
      },
    );
    return done.future;
  }

  Future<void> _initializeIfAllowed() async {
    if (_initialized) return;
    if (!await ConsentInformation.instance.canRequestAds()) return;
    _initialized = true;
    await MobileAds.instance.initialize();
    if (_online) {
      _preloadRewarded();
      _preloadInterstitial();
    }
  }

  @override
  Future<void> showPrivacyOptions() =>
      ConsentForm.showPrivacyOptionsForm((FormError? _) {});

  bool _isOnline(List<ConnectivityResult> r) =>
      r.any((c) => c != ConnectivityResult.none);

  void _setOnline(bool online) {
    if (_online == online) return;
    _online = online;
    if (online) {
      _preloadRewarded();
      _preloadInterstitial();
    }
    notifyListeners();
  }

  void _preloadRewarded() {
    if (!_online || !_initialized || _rewarded != null) return;
    RewardedAd.load(
      adUnitId: AdConfig.rewardedId,
      request: const AdRequest(),
      rewardedAdLoadCallback: RewardedAdLoadCallback(
        onAdLoaded: (ad) {
          _rewarded = ad;
          notifyListeners();
        },
        onAdFailedToLoad: (_) {
          _rewarded = null;
          // Retry later; the next online change or show attempt triggers it.
        },
      ),
    );
  }

  void _preloadInterstitial() {
    if (!_online || !_initialized || _interstitial != null) return;
    InterstitialAd.load(
      adUnitId: AdConfig.interstitialId,
      request: const AdRequest(),
      adLoadCallback: InterstitialAdLoadCallback(
        onAdLoaded: (ad) => _interstitial = ad,
        onAdFailedToLoad: (_) => _interstitial = null,
      ),
    );
  }

  @override
  Future<RewardOutcome> showRewarded() async {
    if (!_online) return RewardOutcome.offline;
    final ad = _rewarded;
    if (ad == null) {
      _preloadRewarded();
      return RewardOutcome.notReady;
    }
    _rewarded = null;
    final completer = Completer<RewardOutcome>();
    var earned = false;
    ad.fullScreenContentCallback = FullScreenContentCallback(
      onAdDismissedFullScreenContent: (a) {
        a.dispose();
        if (!completer.isCompleted) {
          completer.complete(earned ? RewardOutcome.rewarded : RewardOutcome.dismissed);
        }
        _preloadRewarded();
      },
      onAdFailedToShowFullScreenContent: (a, _) {
        a.dispose();
        if (!completer.isCompleted) completer.complete(RewardOutcome.notReady);
        _preloadRewarded();
      },
    );
    ad.show(onUserEarnedReward: (_, _) => earned = true);
    return completer.future;
  }

  @override
  Future<bool> maybeShowInterstitial({
    required int completedLevel,
    required DateTime now,
  }) async {
    final day = '${now.year}-${now.month}-${now.day}';
    if (day != _day) {
      _day = day;
      _interstitialsToday = 0;
    }
    final allowed = policy.shouldShowInterstitial(
      completedLevel: completedLevel,
      now: now,
      lastShown: _lastInterstitial,
      shownToday: _interstitialsToday,
    );
    final ad = _interstitial;
    if (!allowed || ad == null || !_online) {
      _preloadInterstitial();
      return false;
    }
    _interstitial = null;
    final done = Completer<void>();
    ad.fullScreenContentCallback = FullScreenContentCallback(
      onAdDismissedFullScreenContent: (a) {
        a.dispose();
        done.complete();
        _preloadInterstitial();
      },
      onAdFailedToShowFullScreenContent: (a, _) {
        a.dispose();
        done.complete();
        _preloadInterstitial();
      },
    );
    ad.show();
    _lastInterstitial = clock();
    _interstitialsToday++;
    await done.future;
    return true;
  }

  @override
  void dispose() {
    _sub?.cancel();
    _rewarded?.dispose();
    _interstitial?.dispose();
    super.dispose();
  }
}

/// Test double: the caller decides what the ad does.
class FakeAdService extends AdService {
  FakeAdService({
    this.isOnline = true,
    this.isRewardedReady = true,
    this.rewardOutcome = RewardOutcome.rewarded,
  });

  bool isOnline;
  bool isRewardedReady;
  RewardOutcome rewardOutcome;
  int rewardedShows = 0;
  int interstitialShows = 0;
  final AdPolicy policy = const AdPolicy();

  @override
  bool get online => isOnline;

  @override
  bool get rewardedReady => isRewardedReady;

  @override
  Future<void> start() async {}

  @override
  Future<RewardOutcome> showRewarded() async {
    if (!isOnline) return RewardOutcome.offline;
    if (!isRewardedReady) return RewardOutcome.notReady;
    rewardedShows++;
    return rewardOutcome;
  }

  @override
  Future<bool> maybeShowInterstitial({
    required int completedLevel,
    required DateTime now,
  }) async {
    final allowed = policy.shouldShowInterstitial(
      completedLevel: completedLevel,
      now: now,
      lastShown: null,
      shownToday: interstitialShows,
    );
    if (!allowed || !isOnline) return false;
    interstitialShows++;
    return true;
  }
}
