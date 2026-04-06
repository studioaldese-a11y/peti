/// Google AdMob configuration for rewarded ads

class AdConfig {
  // Test Ad Units (use during development)
  static const String _testRewardedAdUnitAndroid = 
      'ca-app-pub-3940256099942544/5224354917';
  static const String _testRewardedAdUnitIOS = 
      'ca-app-pub-3940256099942544/1712485313';

  // Production Ad Units (replace with your actual Ad Unit IDs)
  static const String _prodRewardedAdUnitAndroid = 
      'ca-app-pub-XXXXXXXXXXXXXXXX/XXXXXXXXXX'; // TODO: Replace with production ID
  static const String _prodRewardedAdUnitIOS = 
      'ca-app-pub-XXXXXXXXXXXXXXXX/XXXXXXXXXX'; // TODO: Replace with production ID

  // Flag to switch between test and production
  static const bool _useTestAds = true; // Set to false for production

  /// Get rewarded ad unit ID for current platform
  static String get rewardedAdUnitId {
    if (_useTestAds) {
      return _getTestAdUnitId();
    }
    return _getProdAdUnitId();
  }

  static String _getTestAdUnitId() {
    // Platform detection (simplified)
    // In real app, use Platform.isAndroid / Platform.isIOS
    return _testRewardedAdUnitAndroid; // Default to Android test
  }

  static String _getProdAdUnitId() {
    // Platform detection (simplified)
    return _prodRewardedAdUnitAndroid; // Default to Android prod
  }

  /// Coin reward for watching an ad
  static const int coinRewardPerAd = 100;

  /// Maximum ads per day
  static const int maxAdsPerDay = 10;
}
