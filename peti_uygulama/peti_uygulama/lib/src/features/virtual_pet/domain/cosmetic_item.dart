/// Cosmetic item system for virtual pet customization
/// Supports dual currency (coins and real money) purchases

enum CosmeticCategory {
  hat,
  glasses,
  bow,
  collar,
  shirt,
  background,
  special;

  String get displayName {
    switch (this) {
      case CosmeticCategory.hat:
        return 'Şapkalar';
      case CosmeticCategory.glasses:
        return 'Gözlükler';
      case CosmeticCategory.bow:
        return 'Fiyonklar';
      case CosmeticCategory.collar:
        return 'Tasmalar';
      case CosmeticCategory.shirt:
        return 'Kıyafetler';
      case CosmeticCategory.background:
        return 'Arka Planlar';
      case CosmeticCategory.special:
        return 'Özel';
    }
  }

  String get emoji {
    switch (this) {
      case CosmeticCategory.hat:
        return '🎩';
      case CosmeticCategory.glasses:
        return '👓';
      case CosmeticCategory.bow:
        return '🎀';
      case CosmeticCategory.collar:
        return '📿';
      case CosmeticCategory.shirt:
        return '👕';
      case CosmeticCategory.background:
        return '🖼️';
      case CosmeticCategory.special:
        return '✨';
    }
  }
}

enum CurrencyType {
  coins,
  realMoney;

  String get displayName {
    switch (this) {
      case CurrencyType.coins:
        return 'Coin';
      case CurrencyType.realMoney:
        return 'Gerçek Para';
    }
  }

  String get symbol {
    switch (this) {
      case CurrencyType.coins:
        return '🪙';
      case CurrencyType.realMoney:
        return '₺';
    }
  }
}

enum PurchaseType {
  coins,
  iap,
  ad,
  dailyTask,
  starter;

  String get displayName {
    switch (this) {
      case PurchaseType.coins:
        return 'Coin ile Satın Al';
      case PurchaseType.iap:
        return 'Satın Al';
      case PurchaseType.ad:
        return 'Reklam İzle';
      case PurchaseType.dailyTask:
        return 'Görev Ödülü';
      case PurchaseType.starter:
        return 'Başlangıç';
    }
  }
}

class CosmeticItem {
  final String id;
  final String name;
  final String description;
  final CosmeticCategory category;
  
  // Pricing - null means not purchasable with that currency
  final int? coinPrice;
  final double? realMoneyPrice; // In TRY
  final String? iapProductId; // For in-app purchase
  
  // Alternative unlock methods
  final PurchaseType primaryPurchaseType;
  final bool isStarterItem; // Free for all new users
  
  // Visual representation
  final String? iconAssetPath;
  final String? previewAssetPath;
  
  // Rarity/Premium status
  final bool isPremium;
  final int sortOrder; // For display ordering

  const CosmeticItem({
    required this.id,
    required this.name,
    required this.description,
    required this.category,
    this.coinPrice,
    this.realMoneyPrice,
    this.iapProductId,
    required this.primaryPurchaseType,
    this.isStarterItem = false,
    this.iconAssetPath,
    this.previewAssetPath,
    this.isPremium = false,
    this.sortOrder = 0,
  });

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'name': name,
      'description': description,
      'category': category.name,
      'coinPrice': coinPrice,
      'realMoneyPrice': realMoneyPrice,
      'iapProductId': iapProductId,
      'primaryPurchaseType': primaryPurchaseType.name,
      'isStarterItem': isStarterItem,
      'iconAssetPath': iconAssetPath,
      'previewAssetPath': previewAssetPath,
      'isPremium': isPremium,
      'sortOrder': sortOrder,
    };
  }

  factory CosmeticItem.fromMap(Map<String, dynamic> map) {
    return CosmeticItem(
      id: map['id']?.toString() ?? '',
      name: map['name']?.toString() ?? '',
      description: map['description']?.toString() ?? '',
      category: CosmeticCategory.values.firstWhere(
        (e) => e.name == map['category']?.toString(),
        orElse: () => CosmeticCategory.special,
      ),
      coinPrice: map['coinPrice'] as int?,
      realMoneyPrice: map['realMoneyPrice'] as double?,
      iapProductId: map['iapProductId']?.toString(),
      primaryPurchaseType: PurchaseType.values.firstWhere(
        (e) => e.name == map['primaryPurchaseType']?.toString(),
        orElse: () => PurchaseType.coins,
      ),
      isStarterItem: map['isStarterItem'] as bool? ?? false,
      iconAssetPath: map['iconAssetPath']?.toString(),
      previewAssetPath: map['previewAssetPath']?.toString(),
      isPremium: map['isPremium'] as bool? ?? false,
      sortOrder: map['sortOrder'] as int? ?? 0,
    );
  }

  CosmeticItem copyWith({
    String? id,
    String? name,
    String? description,
    CosmeticCategory? category,
    int? coinPrice,
    double? realMoneyPrice,
    String? iapProductId,
    PurchaseType? primaryPurchaseType,
    bool? isStarterItem,
    String? iconAssetPath,
    String? previewAssetPath,
    bool? isPremium,
    int? sortOrder,
  }) {
    return CosmeticItem(
      id: id ?? this.id,
      name: name ?? this.name,
      description: description ?? this.description,
      category: category ?? this.category,
      coinPrice: coinPrice ?? this.coinPrice,
      realMoneyPrice: realMoneyPrice ?? this.realMoneyPrice,
      iapProductId: iapProductId ?? this.iapProductId,
      primaryPurchaseType: primaryPurchaseType ?? this.primaryPurchaseType,
      isStarterItem: isStarterItem ?? this.isStarterItem,
      iconAssetPath: iconAssetPath ?? this.iconAssetPath,
      previewAssetPath: previewAssetPath ?? this.previewAssetPath,
      isPremium: isPremium ?? this.isPremium,
      sortOrder: sortOrder ?? this.sortOrder,
    );
  }

  /// Check if item can be purchased with coins
  bool get canPurchaseWithCoins => coinPrice != null && coinPrice! > 0;

  /// Check if item can be purchased with real money
  bool get canPurchaseWithRealMoney => 
      realMoneyPrice != null && 
      realMoneyPrice! > 0 && 
      iapProductId != null;

  /// Get display price based on currency type
  String getDisplayPrice(CurrencyType currencyType) {
    switch (currencyType) {
      case CurrencyType.coins:
        return coinPrice != null ? '${coinPrice} Coin' : 'Mevcut Değil';
      case CurrencyType.realMoney:
        return realMoneyPrice != null ? '₺${realMoneyPrice!.toStringAsFixed(2)}' : 'Mevcut Değil';
    }
  }
}
