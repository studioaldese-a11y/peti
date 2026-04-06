/// In-app purchase configuration

class IAPConfig {
  // Product IDs for coin packs
  static const String coinPack100 = 'coins_100';
  static const String coinPack500 = 'coins_500';
  static const String coinPack1000 = 'coins_1000';
  static const String coinPack5000 = 'coins_5000';

  // Product IDs for premium cosmetics
  static const String cosmeticHatCrown = 'cosmetic_hat_crown';
  static const String cosmeticCollarDiamond = 'cosmetic_collar_diamond';
  static const String cosmeticShirtTuxedo = 'cosmetic_shirt_tuxedo';
  static const String cosmeticBgBeach = 'cosmetic_bg_beach';
  static const String cosmeticSpecialWings = 'cosmetic_special_wings';
  static const String cosmeticSpecialUnicorn = 'cosmetic_special_unicorn';

  /// All available product IDs
  static const List<String> allProductIds = [
    // Coin packs
    coinPack100,
    coinPack500,
    coinPack1000,
    coinPack5000,
    // Premium cosmetics
    cosmeticHatCrown,
    cosmeticCollarDiamond,
    cosmeticShirtTuxedo,
    cosmeticBgBeach,
    cosmeticSpecialWings,
    cosmeticSpecialUnicorn,
  ];

  /// Get coin amount for product ID
  static int getCoinAmount(String productId) {
    switch (productId) {
      case coinPack100:
        return 100;
      case coinPack500:
        return 500;
      case coinPack1000:
        return 1000;
      case coinPack5000:
        return 5000;
      default:
        return 0;
    }
  }

  /// Check if product is a coin pack
  static bool isCoinPack(String productId) {
    return productId.startsWith('coins_');
  }

  /// Check if product is a cosmetic
  static bool isCosmetic(String productId) {
    return productId.startsWith('cosmetic_');
  }
}
