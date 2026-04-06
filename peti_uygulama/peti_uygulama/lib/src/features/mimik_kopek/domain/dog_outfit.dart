// Mimik Köpek outfit system — wardrobe categories and items.

/// Outfit slot categories
enum OutfitCategory {
  hat,
  glasses,
  costume;

  String get displayName {
    switch (this) {
      case OutfitCategory.hat:
        return 'Şapkalar';
      case OutfitCategory.glasses:
        return 'Gözlükler';
      case OutfitCategory.costume:
        return 'Kostümler';
    }
  }

  String get icon {
    switch (this) {
      case OutfitCategory.hat:
        return '🎩';
      case OutfitCategory.glasses:
        return '🕶️';
      case OutfitCategory.costume:
        return '👔';
    }
  }
}

/// A single outfit item
class OutfitItem {
  final String id;
  final String name;
  final OutfitCategory category;
  final int price;
  final bool isDefault;

  const OutfitItem({
    required this.id,
    required this.name,
    required this.category,
    required this.price,
    this.isDefault = false,
  });
}

/// Currently equipped outfit state
class DogOutfit {
  final String? hatId;
  final String? glassesId;
  final String? costumeId;
  final Set<String> ownedItems;

  const DogOutfit({
    this.hatId,
    this.glassesId,
    this.costumeId,
    this.ownedItems = const {},
  });

  DogOutfit copyWith({
    String? Function()? hatId,
    String? Function()? glassesId,
    String? Function()? costumeId,
    Set<String>? ownedItems,
  }) {
    return DogOutfit(
      hatId: hatId != null ? hatId() : this.hatId,
      glassesId: glassesId != null ? glassesId() : this.glassesId,
      costumeId: costumeId != null ? costumeId() : this.costumeId,
      ownedItems: ownedItems ?? this.ownedItems,
    );
  }

  bool ownsItem(String id) => ownedItems.contains(id);

  String? equippedId(OutfitCategory category) {
    switch (category) {
      case OutfitCategory.hat:
        return hatId;
      case OutfitCategory.glasses:
        return glassesId;
      case OutfitCategory.costume:
        return costumeId;
    }
  }
}

/// All available outfit items in the game
class OutfitCatalog {
  static const List<OutfitItem> allItems = [
    // Hats
    OutfitItem(id: 'hat_cap', name: 'Beyzbol Şapka', category: OutfitCategory.hat, price: 50),
    OutfitItem(id: 'hat_crown', name: 'Kral Tacı', category: OutfitCategory.hat, price: 200),
    OutfitItem(id: 'hat_cowboy', name: 'Kovboy Şapka', category: OutfitCategory.hat, price: 100),
    OutfitItem(id: 'hat_party', name: 'Parti Şapkası', category: OutfitCategory.hat, price: 30),
    OutfitItem(id: 'hat_pirate', name: 'Korsan Şapkası', category: OutfitCategory.hat, price: 150),
    // Glasses
    OutfitItem(id: 'glass_sun', name: 'Güneş Gözlüğü', category: OutfitCategory.glasses, price: 40),
    OutfitItem(id: 'glass_nerd', name: 'İnek Gözlüğü', category: OutfitCategory.glasses, price: 30),
    OutfitItem(id: 'glass_star', name: 'Yıldız Gözlük', category: OutfitCategory.glasses, price: 80),
    OutfitItem(id: 'glass_heart', name: 'Kalp Gözlük', category: OutfitCategory.glasses, price: 60),
    OutfitItem(id: 'glass_pilot', name: 'Pilot Gözlüğü', category: OutfitCategory.glasses, price: 120),
    // Costumes
    OutfitItem(id: 'cost_astro', name: 'Astronot', category: OutfitCategory.costume, price: 300),
    OutfitItem(id: 'cost_hero', name: 'Süper Kahraman', category: OutfitCategory.costume, price: 250),
    OutfitItem(id: 'cost_ninja', name: 'Ninja', category: OutfitCategory.costume, price: 200),
    OutfitItem(id: 'cost_pirate', name: 'Korsan', category: OutfitCategory.costume, price: 180),
    OutfitItem(id: 'cost_robot', name: 'Robot', category: OutfitCategory.costume, price: 350),
  ];

  static List<OutfitItem> byCategory(OutfitCategory cat) =>
      allItems.where((item) => item.category == cat).toList();

  static OutfitItem? findById(String id) {
    try {
      return allItems.firstWhere((item) => item.id == id);
    } catch (_) {
      return null;
    }
  }
}
