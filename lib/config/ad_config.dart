import 'dart:io' show Platform;

import 'package:flutter/foundation.dart';

/// All ad unit IDs and frequency caps in one place, so they can be A/B tested
/// or updated easily.
///
/// Debug builds automatically use Google's safe test ad unit IDs to protect
/// your AdMob account during development; release builds use your live IDs.
class AdConfig {
  AdConfig._();

  // Interstitial and rewarded timing.
  static const int interstitialStartLevel = 5; // no ads in levels 1 to 5
  static const int interstitialEveryNth = 3; // every 3rd level...
  static const int interstitialFirstEligible = 6; // ...from level 6 on
  static const int interstitialMinGapSeconds = 90;
  static const int interstitialMaxPerDay = 10;

  // Rewards.
  static const int rewardedUndos = 3;
  static const int rewardedHints = 1;

  static const String androidBannerLive =
      'ca-app-pub-9206798746776764/4619295375';
  static const String androidInterstitialLive =
      'ca-app-pub-9206798746776764/9026665437';
  static const String androidRewardedLive =
      'ca-app-pub-9206798746776764/1753458880';

  static String get bannerId => _pick(
        android: kDebugMode
            ? 'ca-app-pub-3940256099942544/6300978111'
            : androidBannerLive,
        ios: 'ca-app-pub-3940256099942544/2934735716',
      );

  static String get interstitialId => _pick(
        android: kDebugMode
            ? 'ca-app-pub-3940256099942544/1033173712'
            : androidInterstitialLive,
        ios: 'ca-app-pub-3940256099942544/4411468910',
      );

  static String get rewardedId => _pick(
        android: kDebugMode
            ? 'ca-app-pub-3940256099942544/5224354917'
            : androidRewardedLive,
        ios: 'ca-app-pub-3940256099942544/1712485313',
      );

  static String _pick({required String android, required String ios}) {
    if (Platform.isIOS) return ios;
    return android;
  }
}
