import 'package:flutter/foundation.dart';

/// Identifies the format of the developer-supplied AdMob unit ID
/// (`ca-app-pub-5079504347480400/1499274642`).
enum AdUnitFormat {
  banner('Banner'),
  interstitial('Interstitial'),
  rewarded('Rewarded');

  const AdUnitFormat(this.label);
  final String label;

  static AdUnitFormat fromName(String? name) {
    for (final format in AdUnitFormat.values) {
      if (format.name == name) return format;
    }
    return AdUnitFormat.rewarded;
  }
}

/// Centralized AdMob IDs and format routing.
class AdIds {
  const AdIds._();

  static bool useTestIds = false;

  // Official Google sample test IDs for safe development fallback.
  static const androidApp = 'ca-app-pub-3940256099942544~3347511713';
  static const iosApp = 'ca-app-pub-3940256099942544~1458002511';
  static const androidBanner = 'ca-app-pub-3940256099942544/9214589741';
  static const iosBanner = 'ca-app-pub-3940256099942544/2435281174';
  static const androidInterstitial = 'ca-app-pub-3940256099942544/1033173712';
  static const iosInterstitial = 'ca-app-pub-3940256099942544/4411468910';
  static const androidRewarded = 'ca-app-pub-3940256099942544/5224354917';
  static const iosRewarded = 'ca-app-pub-3940256099942544/1712485313';

  // Production values supplied by the developer.
  static const productionAndroidApp = 'ca-app-pub-5079504347480400~9513671041';
  static const productionAdUnit = 'ca-app-pub-5079504347480400/1499274642';
  static const productionAndroidInterstitial =
      'ca-app-pub-5079504347480400/1499274642';
  static const productionAndroidRewarded =
      'ca-app-pub-5079504347480400/1499274642';
  static const productionIosApp = iosApp;
  static const productionIosBanner = iosBanner;
  static const productionIosInterstitial = iosInterstitial;
  static const productionIosRewarded = iosRewarded;

  /// Resolves the active Banner Ad Unit ID based on platform and identified format.
  static String resolveBannerUnitId({
    required AdUnitFormat suppliedFormat,
    TargetPlatform? platform,
  }) {
    final target = platform ?? defaultTargetPlatform;
    if (useTestIds) {
      return target == TargetPlatform.iOS ? iosBanner : androidBanner;
    }
    if (target == TargetPlatform.iOS) return productionIosBanner;
    return suppliedFormat == AdUnitFormat.banner
        ? productionAdUnit
        : androidBanner;
  }

  /// Resolves the active Interstitial Ad Unit ID based on platform and identified format.
  static String resolveInterstitialUnitId({
    required AdUnitFormat suppliedFormat,
    TargetPlatform? platform,
  }) {
    final target = platform ?? defaultTargetPlatform;
    if (useTestIds) {
      return target == TargetPlatform.iOS
          ? iosInterstitial
          : androidInterstitial;
    }
    if (target == TargetPlatform.iOS) return productionIosInterstitial;
    return suppliedFormat == AdUnitFormat.interstitial
        ? productionAdUnit
        : androidInterstitial;
  }

  /// Resolves the active Rewarded Ad Unit ID based on platform and identified format.
  static String resolveRewardedUnitId({
    required AdUnitFormat suppliedFormat,
    TargetPlatform? platform,
  }) {
    final target = platform ?? defaultTargetPlatform;
    if (useTestIds) {
      return target == TargetPlatform.iOS ? iosRewarded : androidRewarded;
    }
    if (target == TargetPlatform.iOS) return productionIosRewarded;
    return suppliedFormat == AdUnitFormat.rewarded
        ? productionAdUnit
        : androidRewarded;
  }
}
