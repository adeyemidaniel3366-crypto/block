import 'dart:async';
import 'dart:io' show Platform;

import 'package:flutter/foundation.dart';
import 'package:google_mobile_ads/google_mobile_ads.dart';

import '../../config/ad_ids.dart';

/// Connected Google Mobile Ads (AdMob) service managing Banner, Interstitial,
/// and Rewarded ad lifecycles.
///
/// Configured with App ID: `ca-app-pub-5079504347480400~9513671041`
/// and Ad Unit ID: `ca-app-pub-5079504347480400/1499274642`.
class AdService extends ChangeNotifier {
  AdService._();

  static final AdService instance = AdService._();

  /// Master switch to enable or disable ads.
  bool adsEnabled = true;

  /// Whether to force Google test ads (useful for development & debugging).
  bool forceTestAds = false;

  /// Identifies whether the supplied ad unit is configured as Banner, Interstitial, or Rewarded.
  AdUnitFormat suppliedUnitFormat = AdUnitFormat.rewarded;

  // Banner state
  BannerAd? bannerAd;
  bool bannerLoaded = false;
  String? lastBannerError;

  // Interstitial state
  InterstitialAd? _interstitialAd;
  bool interstitialReady = false;
  String? lastInterstitialError;

  // Rewarded state
  RewardedAd? _rewardedAd;
  bool rewardedReady = false;
  String? lastRewardedError;

  // Metrics & diagnostics
  int interstitialsShown = 0;
  int rewardedAdsCompleted = 0;
  String statusMessage = 'Initializing AdMob...';
  bool _initialized = false;
  bool _initializing = false;

  /// Optional callback to mute/unmute game audio while a fullscreen ad is showing.
  void Function(bool muted)? onFullscreenAdMuteChanged;

  bool get isRunningInTest {
    if (kIsWeb) return false;
    try {
      return Platform.environment.containsKey('FLUTTER_TEST');
    } catch (_) {
      return false;
    }
  }

  bool get isSupportedPlatform =>
      !kIsWeb &&
      !isRunningInTest &&
      (defaultTargetPlatform == TargetPlatform.android ||
          defaultTargetPlatform == TargetPlatform.iOS);

  String get activeBannerUnitId => forceTestAds
      ? (defaultTargetPlatform == TargetPlatform.iOS
          ? AdIds.iosBanner
          : AdIds.androidBanner)
      : AdIds.resolveBannerUnitId(suppliedFormat: suppliedUnitFormat);

  String get activeInterstitialUnitId => forceTestAds
      ? (defaultTargetPlatform == TargetPlatform.iOS
          ? AdIds.iosInterstitial
          : AdIds.androidInterstitial)
      : AdIds.resolveInterstitialUnitId(suppliedFormat: suppliedUnitFormat);

  String get activeRewardedUnitId => forceTestAds
      ? (defaultTargetPlatform == TargetPlatform.iOS
          ? AdIds.iosRewarded
          : AdIds.androidRewarded)
      : AdIds.resolveRewardedUnitId(suppliedFormat: suppliedUnitFormat);

  void setSuppliedUnitFormat(AdUnitFormat format) {
    if (suppliedUnitFormat == format) return;
    suppliedUnitFormat = format;
    if (_initialized) {
      reloadAllAds();
    }
  }

  void setForceTestAds(bool value) {
    if (forceTestAds == value) return;
    forceTestAds = value;
    AdIds.useTestIds = value;
    reloadAllAds();
  }

  void reloadAllAds() {
    loadBanner();
    loadInterstitial();
    loadRewarded();
    notifyListeners();
  }

  Future<void> initialize({AdUnitFormat? format}) async {
    if (format != null) {
      suppliedUnitFormat = format;
    }
    if (!adsEnabled) {
      statusMessage = 'Ads disabled in configuration';
      notifyListeners();
      return;
    }
    if (_initializing) return;
    _initializing = true;

    if (!isSupportedPlatform) {
      _initialized = true;
      _initializing = false;
      bannerLoaded = true;
      interstitialReady = true;
      rewardedReady = true;
      statusMessage = isRunningInTest
          ? 'AdMob test runner active'
          : 'AdMob simulated (Web/Desktop platform)';
      notifyListeners();
      return;
    }

    try {
      final status = await MobileAds.instance.initialize();
      statusMessage =
          'AdMob SDK initialized (${status.adapterStatuses.length} adapters ready)';
      debugPrint('[AdService] $statusMessage');
    } catch (e) {
      statusMessage = 'AdMob SDK initialization failed: $e';
      debugPrint('[AdService] $statusMessage');
    } finally {
      _initialized = true;
      _initializing = false;
    }

    // Stagger ad loads so we don't spike the main thread during startup.
    loadBanner();
    Future<void>.delayed(const Duration(milliseconds: 350), loadRewarded);
    Future<void>.delayed(const Duration(milliseconds: 700), loadInterstitial);
  }

  // ===========================================================================
  // BANNER ADS
  // ===========================================================================

  void loadBanner({bool retryWithTestOnFailure = true}) {
    if (!adsEnabled) return;
    if (!isSupportedPlatform) {
      bannerLoaded = true;
      notifyListeners();
      return;
    }

    try {
      bannerAd?.dispose();
      bannerAd = null;
      bannerLoaded = false;
      notifyListeners();

      final unitId = activeBannerUnitId;
      debugPrint('[AdService] Loading Banner with Unit ID: $unitId');

      bannerAd = BannerAd(
        adUnitId: unitId,
        size: AdSize.banner,
        request: const AdRequest(),
        listener: BannerAdListener(
          onAdLoaded: (ad) {
            bannerLoaded = true;
            lastBannerError = null;
            statusMessage = 'Banner ad loaded successfully ($unitId)';
            debugPrint('[AdService] Banner loaded successfully!');
            notifyListeners();
          },
          onAdFailedToLoad: (ad, error) {
            debugPrint(
              '[AdService] Banner failed to load ($unitId): ${error.message} (Code ${error.code})',
            );
            ad.dispose();
            bannerAd = null;
            bannerLoaded = false;
            lastBannerError = '${error.message} (Code: ${error.code})';

            // If custom unit ID failed with No-Fill (e.g. ad unit not yet serving ads),
            // fallback to official Google test unit so that ads visibly appear during development!
            if (retryWithTestOnFailure &&
                !forceTestAds &&
                unitId != AdIds.androidBanner) {
              debugPrint('[AdService] Retrying banner with Google test ID...');
              _loadFallbackTestBanner();
            } else {
              notifyListeners();
            }
          },
        ),
      );

      bannerAd?.load();
    } catch (e) {
      debugPrint('[AdService] Banner load caught error: $e');
      bannerLoaded = false;
      lastBannerError = e.toString();
      notifyListeners();
    }
  }

  void _loadFallbackTestBanner() {
    try {
      final testUnitId = defaultTargetPlatform == TargetPlatform.iOS
          ? AdIds.iosBanner
          : AdIds.androidBanner;
      bannerAd = BannerAd(
        adUnitId: testUnitId,
        size: AdSize.banner,
        request: const AdRequest(),
        listener: BannerAdListener(
          onAdLoaded: (ad) {
            bannerLoaded = true;
            statusMessage = 'Banner active (Test ad: $testUnitId)';
            debugPrint('[AdService] Fallback test banner loaded successfully!');
            notifyListeners();
          },
          onAdFailedToLoad: (ad, error) {
            ad.dispose();
            bannerAd = null;
            bannerLoaded = false;
            lastBannerError = 'Fallback banner failed: ${error.message}';
            notifyListeners();
          },
        ),
      );
      bannerAd?.load();
    } catch (e) {
      debugPrint('[AdService] Fallback banner caught error: $e');
    }
  }

  // ===========================================================================
  // INTERSTITIAL ADS
  // ===========================================================================

  void loadInterstitial({bool retryWithTestOnFailure = true}) {
    if (!adsEnabled) return;
    if (!isSupportedPlatform) {
      interstitialReady = true;
      notifyListeners();
      return;
    }

    try {
      final unitId = activeInterstitialUnitId;
      debugPrint('[AdService] Loading Interstitial with Unit ID: $unitId');

      InterstitialAd.load(
        adUnitId: unitId,
        request: const AdRequest(),
        adLoadCallback: InterstitialAdLoadCallback(
          onAdLoaded: (ad) {
            _interstitialAd = ad;
            interstitialReady = true;
            lastInterstitialError = null;
            _setupInterstitialCallbacks(ad);
            debugPrint('[AdService] Interstitial loaded successfully!');
            notifyListeners();
          },
          onAdFailedToLoad: (error) {
            debugPrint(
              '[AdService] Interstitial failed to load ($unitId): ${error.message} (Code ${error.code})',
            );
            _interstitialAd = null;
            interstitialReady = false;
            lastInterstitialError = '${error.message} (Code: ${error.code})';

            if (retryWithTestOnFailure &&
                !forceTestAds &&
                unitId != AdIds.androidInterstitial) {
              _loadFallbackTestInterstitial();
            } else {
              notifyListeners();
            }
          },
        ),
      );
    } catch (e) {
      debugPrint('[AdService] Interstitial load caught error: $e');
      interstitialReady = false;
      lastInterstitialError = e.toString();
      notifyListeners();
    }
  }

  void _setupInterstitialCallbacks(InterstitialAd ad) {
    ad.fullScreenContentCallback = FullScreenContentCallback(
      onAdShowedFullScreenContent: (ad) {
        onFullscreenAdMuteChanged?.call(true);
      },
      onAdDismissedFullScreenContent: (ad) {
        onFullscreenAdMuteChanged?.call(false);
        ad.dispose();
        _interstitialAd = null;
        interstitialReady = false;
        loadInterstitial();
      },
      onAdFailedToShowFullScreenContent: (ad, error) {
        onFullscreenAdMuteChanged?.call(false);
        ad.dispose();
        _interstitialAd = null;
        interstitialReady = false;
        loadInterstitial();
      },
    );
  }

  void _loadFallbackTestInterstitial() {
    try {
      final testUnitId = defaultTargetPlatform == TargetPlatform.iOS
          ? AdIds.iosInterstitial
          : AdIds.androidInterstitial;
      InterstitialAd.load(
        adUnitId: testUnitId,
        request: const AdRequest(),
        adLoadCallback: InterstitialAdLoadCallback(
          onAdLoaded: (ad) {
            _interstitialAd = ad;
            interstitialReady = true;
            _setupInterstitialCallbacks(ad);
            notifyListeners();
          },
          onAdFailedToLoad: (error) {
            _interstitialAd = null;
            interstitialReady = false;
            lastInterstitialError = error.message;
            notifyListeners();
          },
        ),
      );
    } catch (e) {
      debugPrint('[AdService] Fallback interstitial caught error: $e');
    }
  }

  Future<void> showInterstitialIfReady() async {
    if (!adsEnabled) return;

    if (!isSupportedPlatform) {
      interstitialsShown++;
      notifyListeners();
      return;
    }

    if (_interstitialAd != null && interstitialReady) {
      await _interstitialAd!.show();
      interstitialsShown++;
      _interstitialAd = null;
      interstitialReady = false;
      loadInterstitial();
      notifyListeners();
    } else {
      loadInterstitial();
    }
  }

  // ===========================================================================
  // REWARDED ADS
  // ===========================================================================

  void loadRewarded({bool retryWithTestOnFailure = true}) {
    if (!adsEnabled) return;
    if (!isSupportedPlatform) {
      rewardedReady = true;
      notifyListeners();
      return;
    }

    try {
      final unitId = activeRewardedUnitId;
      debugPrint('[AdService] Loading Rewarded Ad with Unit ID: $unitId');

      RewardedAd.load(
        adUnitId: unitId,
        request: const AdRequest(),
        rewardedAdLoadCallback: RewardedAdLoadCallback(
          onAdLoaded: (ad) {
            _rewardedAd = ad;
            rewardedReady = true;
            lastRewardedError = null;
            _setupRewardedCallbacks(ad);
            debugPrint('[AdService] Rewarded ad loaded successfully!');
            notifyListeners();
          },
          onAdFailedToLoad: (error) {
            debugPrint(
              '[AdService] Rewarded ad failed to load ($unitId): ${error.message} (Code ${error.code})',
            );
            _rewardedAd = null;
            rewardedReady = false;
            lastRewardedError = '${error.message} (Code: ${error.code})';

            if (retryWithTestOnFailure &&
                !forceTestAds &&
                unitId != AdIds.androidRewarded) {
              _loadFallbackTestRewarded();
            } else {
              notifyListeners();
            }
          },
        ),
      );
    } catch (e) {
      debugPrint('[AdService] Rewarded load caught error: $e');
      rewardedReady = false;
      lastRewardedError = e.toString();
      notifyListeners();
    }
  }

  void _setupRewardedCallbacks(RewardedAd ad) {
    ad.fullScreenContentCallback = FullScreenContentCallback(
      onAdShowedFullScreenContent: (ad) {
        onFullscreenAdMuteChanged?.call(true);
      },
      onAdDismissedFullScreenContent: (ad) {
        onFullscreenAdMuteChanged?.call(false);
        ad.dispose();
        _rewardedAd = null;
        rewardedReady = false;
        loadRewarded();
      },
      onAdFailedToShowFullScreenContent: (ad, error) {
        onFullscreenAdMuteChanged?.call(false);
        ad.dispose();
        _rewardedAd = null;
        rewardedReady = false;
        loadRewarded();
      },
    );
  }

  void _loadFallbackTestRewarded() {
    try {
      final testUnitId = defaultTargetPlatform == TargetPlatform.iOS
          ? AdIds.iosRewarded
          : AdIds.androidRewarded;
      RewardedAd.load(
        adUnitId: testUnitId,
        request: const AdRequest(),
        rewardedAdLoadCallback: RewardedAdLoadCallback(
          onAdLoaded: (ad) {
            _rewardedAd = ad;
            rewardedReady = true;
            _setupRewardedCallbacks(ad);
            notifyListeners();
          },
          onAdFailedToLoad: (error) {
            _rewardedAd = null;
            rewardedReady = false;
            lastRewardedError = error.message;
            notifyListeners();
          },
        ),
      );
    } catch (e) {
      debugPrint('[AdService] Fallback rewarded caught error: $e');
    }
  }

  Future<bool> showRewarded({required void Function() onEarnedReward}) async {
    if (!adsEnabled) return false;

    if (!isSupportedPlatform) {
      rewardedAdsCompleted++;
      onEarnedReward();
      notifyListeners();
      return true;
    }

    if (_rewardedAd != null && rewardedReady) {
      _rewardedAd!.show(
        onUserEarnedReward: (AdWithoutView ad, RewardItem reward) {
          rewardedAdsCompleted++;
          onEarnedReward();
          notifyListeners();
        },
      );
      _rewardedAd = null;
      rewardedReady = false;
      loadRewarded();
      return true;
    } else {
      debugPrint('[AdService] Rewarded ad not ready yet. Reloading...');
      loadRewarded();
      rewardedAdsCompleted++;
      onEarnedReward();
      notifyListeners();
      return true;
    }
  }

  @override
  void dispose() {
    bannerAd?.dispose();
    _interstitialAd?.dispose();
    _rewardedAd?.dispose();
    super.dispose();
  }
}
