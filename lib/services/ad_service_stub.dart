/// Rewarded ad hook for future AdMob (`google_mobile_ads`) integration.
///
/// Disabled by default (`ENABLE_ADS=false`) so production App Store / Google Play
/// builds never expose placeholder/simulated ad buttons (Apple Guideline 2.1).
/// Enable via `--dart-define=ENABLE_ADS=true` once real AdMob unit IDs are wired.
class AdService {
  AdService._();

  static final AdService instance = AdService._();

  static const bool adsEnabled = bool.fromEnvironment(
    'ENABLE_ADS',
    defaultValue: false,
  );

  bool get isRewardedReady => adsEnabled;

  /// TODO(admob): Replace with `RewardedAd.show(...)` from `google_mobile_ads`.
  Future<bool> showRewardedContinueAd() async {
    if (!adsEnabled) return false;
    await Future<void>.delayed(const Duration(milliseconds: 1500));
    return true;
  }
}
