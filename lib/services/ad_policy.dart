import '../config/ad_config.dart';

/// Decides when an interstitial may show (spec section 9). Pure logic, so the
/// frequency caps can be tested without an ad SDK.
///
/// Rules: only after a level is completed; from level 6 on, every 3rd level;
/// at least 90 seconds since the last one; at most 10 per day; never when the
/// player removed ads.
class AdPolicy {
  const AdPolicy({this.adsRemoved = false});

  final bool adsRemoved;

  bool shouldShowInterstitial({
    required int completedLevel,
    required DateTime now,
    required DateTime? lastShown,
    required int shownToday,
  }) {
    if (adsRemoved) return false;
    if (completedLevel < AdConfig.interstitialStartLevel) return false;
    if (completedLevel < AdConfig.interstitialFirstEligible) return false;
    if (completedLevel % AdConfig.interstitialEveryNth != 0) return false;
    if (shownToday >= AdConfig.interstitialMaxPerDay) return false;
    if (lastShown != null &&
        now.difference(lastShown).inSeconds < AdConfig.interstitialMinGapSeconds) {
      return false;
    }
    return true;
  }
}
