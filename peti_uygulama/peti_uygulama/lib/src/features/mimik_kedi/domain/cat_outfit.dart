// Mimik Kedi outfit system — wardrobe categories and cat-themed items.

/// Outfit slot categories
enum CatOutfitCategory {
  hat,
  glasses,
  costume;

  String get displayName {
    switch (this) {
      case CatOutfitCategory.hat:
        return 'Şapkalar';
      case CatOutfitCategory.glasses:
        return 'Gözlükler';
      case CatOutfitCategory.costume:
        return 'Kostümler';
    }
  }

  String get icon {
    switch (this) {
      case CatOutfitCategory.hat:
        return '🎀';
      case CatOutfitCategory.glasses:
        return '🕶️';
      case CatOutfitCategory.costume:
        return '👗';
    }
  }
}

/// A single outfit item
class CatOutfitItem {
  final String id;
  final String name;
  final CatOutfitCategory category;
  final int price;

  const CatOutfitItem({
    required this.id,
    required this.name,
    required this.category,
    required this.price,
  });
}

/// Currently equipped outfit state
class CatOutfit {
  final String? hatId;
  final String? glassesId;
  final String? costumeId;
  final Set<String> ownedItems;

  const CatOutfit({
    this.hatId,
    this.glassesId,
    this.costumeId,
    this.ownedItems = const {},
  });

  CatOutfit copyWith({
    String? Function()? hatId,
    String? Function()? glassesId,
    String? Function()? costumeId,
    Set<String>? ownedItems,
  }) {
    return CatOutfit(
      hatId: hatId != null ? hatId() : this.hatId,
      glassesId: glassesId != null ? glassesId() : this.glassesId,
      costumeId: costumeId != null ? costumeId() : this.costumeId,
      ownedItems: ownedItems ?? this.ownedItems,
    );
  }

  bool ownsItem(String id) => ownedItems.contains(id);

  String? equippedId(CatOutfitCategory category) {
    switch (category) {
      case CatOutfitCategory.hat:
        return hatId;
      case CatOutfitCategory.glasses:
        return glassesId;
      case CatOutfitCategory.costume:
        return costumeId;
    }
  }
}

/// All available cat outfit items
class CatOutfitCatalog {
  static const List<CatOutfitItem> allItems = [
    // Hats
    CatOutfitItem(id: 'cat_hat_bow', name: 'Fiyonk', category: CatOutfitCategory.hat, price: 30),
    CatOutfitItem(id: 'cat_hat_tiara', name: 'Prenses Tacı', category: CatOutfitCategory.hat, price: 200),
    CatOutfitItem(id: 'cat_hat_beret', name: 'Bere', category: CatOutfitCategory.hat, price: 60),
    CatOutfitItem(id: 'cat_hat_witch', name: 'Cadı Şapkası', category: CatOutfitCategory.hat, price: 120),
    CatOutfitItem(id: 'cat_hat_flower', name: 'Çiçek Taç', category: CatOutfitCategory.hat, price: 80),
    // Glasses
    CatOutfitItem(id: 'cat_glass_round', name: 'Yuvarlak Gözlük', category: CatOutfitCategory.glasses, price: 40),
    CatOutfitItem(id: 'cat_glass_cat_eye', name: 'Kedi Gözü', category: CatOutfitCategory.glasses, price: 70),
    CatOutfitItem(id: 'cat_glass_star', name: 'Yıldız Gözlük', category: CatOutfitCategory.glasses, price: 80),
    CatOutfitItem(id: 'cat_glass_heart', name: 'Kalp Gözlük', category: CatOutfitCategory.glasses, price: 60),
    CatOutfitItem(id: 'cat_glass_monocle', name: 'Monokl', category: CatOutfitCategory.glasses, price: 150),
    // Costumes
    CatOutfitItem(id: 'cat_cost_princess', name: 'Prenses', category: CatOutfitCategory.costume, price: 300),
    CatOutfitItem(id: 'cat_cost_wizard', name: 'Büyücü', category: CatOutfitCategory.costume, price: 250),
    CatOutfitItem(id: 'cat_cost_sailor', name: 'Denizci', category: CatOutfitCategory.costume, price: 180),
    CatOutfitItem(id: 'cat_cost_detective', name: 'Dedektif', category: CatOutfitCategory.costume, price: 200),
    CatOutfitItem(id: 'cat_cost_fairy', name: 'Peri', category: CatOutfitCategory.costume, price: 350),
  ];

  static List<CatOutfitItem> byCategory(CatOutfitCategory cat) =>
      allItems.where((item) => item.category == cat).toList();

  static CatOutfitItem? findById(String id) {
    try {
      return allItems.firstWhere((item) => item.id == id);
    } catch (_) {
      return null;
    }
  }
}
