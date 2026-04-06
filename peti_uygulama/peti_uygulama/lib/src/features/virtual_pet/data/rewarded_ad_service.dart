// TEMPORARILY DISABLED - Re-enable when adding monetization features
// This file requires google_mobile_ads package which is currently commented out

/*
import 'package:google_mobile_ads/google_mobile_ads.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../core/config/ad_config.dart';

/// Service for managing Google Mobile Ads rewarded ads
class RewardedAdService {
  RewardedAd? _rewardedAd;
  bool _isAdLoaded = false;
  int _adsWatchedToday = 0;
  DateTime _lastAdDate = DateTime.now();

  /// Initialize Mobile Ads SDK
  Future<void> initialize() async {
    await MobileAds.instance.initialize();
  }

  /// Load a rewarded ad
  Future<void> loadRewardedAd() async {
    // Check daily limit
    _checkDailyLimit();
    if (_adsWatchedToday >= AdConfig.maxAdsPerDay) {
      throw Exception('Daily ad limit reached');
    }

    await RewardedAd.load(
      adUnitId: AdConfig.rewardedAdUnitId,
      request: const AdRequest(),
      rewardedAdLoadCallback: RewardedAdLoadCallback(
        onAdLoaded: (ad) {
          _rewardedAd = ad;
          _isAdLoaded = true;
          _setFullScreenContentCallback();
        },
        onAdFailedToLoad: (error) {
          _isAdLoaded = false;
          throw Exception('Failed to load rewarded ad: ${error.message}');
        },
      ),
    );
  }

  /// Set callback for full screen content
  void _setFullScreenContentCallback() {
    _rewardedAd?.fullScreenContentCallback = FullScreenContentCallback(
      onAdDismissedFullScreenContent: (ad) {
        ad.dispose();
        _rewardedAd = null;
        _isAdLoaded = false;
      },
      onAdFailedToShowFullScreenContent: (ad, error) {
        ad.dispose();
        _rewardedAd = null;
        _isAdLoaded = false;
      },
    );
  }

  /// Show the rewarded ad
  /// Returns true if ad was shown and reward should be granted
  Future<bool> showRewardedAd() async {
    if (!_isAdLoaded || _rewardedAd == null) {
      throw Exception('Ad is not loaded');
    }

    bool rewardGranted = false;

    await _rewardedAd!.show(
      onUserEarnedReward: (ad, reward) {
        rewardGranted = true;
        _incrementAdsWatched();
      },
    );

    return rewardGranted;
  }

  /// Check if ad is ready to show
  bool get isAdReady => _isAdLoaded && _rewardedAd != null;

  /// Get remaining ads for today
  int get remainingAdsToday {
    _checkDailyLimit();
    return (AdConfig.maxAdsPerDay - _adsWatchedToday).clamp(0, AdConfig.maxAdsPerDay);
  }

  /// Check and reset daily limit if needed
  void _checkDailyLimit() {
    final now = DateTime.now();
    if (now.year != _lastAdDate.year ||
        now.month != _lastAdDate.month ||
        now.day != _lastAdDate.day) {
      _adsWatchedToday = 0;
      _lastAdDate = now;
    }
  }

  /// Increment ads watched counter
  void _incrementAdsWatched() {
    _checkDailyLimit();
    _adsWatchedToday++;
  }

  /// Dispose the ad
  void dispose() {
    _rewardedAd?.dispose();
    _rewardedAd = null;
    _isAdLoaded = false;
  }
}

// Provider
final rewardedAdServiceProvider = Provider<RewardedAdService>((ref) {
  return RewardedAdService();
});
*/
