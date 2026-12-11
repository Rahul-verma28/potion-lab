import 'dart:io' show Platform;

/// All ad unit IDs and frequency caps in one place (spec section 9), so they
/// can be A/B tested by country later.
///
/// These are Google's published TEST IDs. Replace them with your real AdMob
/// unit IDs before release (and set the App IDs in AndroidManifest.xml and
/// Info.plist). Never ship test IDs.
class AdConfig {
  AdConfig._();

  // Interstitial and rewarded timing (section 9).
  static const int interstitialStartLevel = 5; // no ads in levels 1 to 5
  static const int interstitialEveryNth = 3; // every 3rd level...
  static const int interstitialFirstEligible = 6; // ...from level 6 on
  static const int interstitialMinGapSeconds = 90;
  static const int interstitialMaxPerDay = 10;

  // Rewards.
  static const int rewardedUndos = 3;
  static const int rewardedHints = 1;

  static String get bannerId => _pick(
        android: 'ca-app-pub-3940256099942544/6300978111',
        ios: 'ca-app-pub-3940256099942544/2934735716',
      );

  static String get interstitialId => _pick(
        android: 'ca-app-pub-3940256099942544/1033173712',
        ios: 'ca-app-pub-3940256099942544/4411468910',
      );

  static String get rewardedId => _pick(
        android: 'ca-app-pub-3940256099942544/5224354917',
        ios: 'ca-app-pub-3940256099942544/1712485313',
      );

  static String _pick({required String android, required String ios}) {
    // Tests run on the host, where dart:io Platform is still available.
    if (Platform.isIOS) return ios;
    return android;
  }
}
