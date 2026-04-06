// Shared food item model and catalogs for Kedi & Köpek.

/// Food categories
enum FoodCategory {
  fish,
  meat,
  dairy,
  treat,
  premium;

  String get displayName => switch (this) {
        fish => 'Balık',
        meat => 'Et',
        dairy => 'Süt Ürünü',
        treat => 'Atıştırmalık',
        premium => 'Premium',
      };
}

/// A single food item that can be bought and fed.
class FoodItem {
  final String id;
  final String name;
  final String emoji;
  final int price;
  final double hungerBoost;
  final double happinessBoost;
  final double energyBoost;
  final int requiredLevel;
  final FoodCategory category;

  const FoodItem({
    required this.id,
    required this.name,
    required this.emoji,
    required this.price,
    required this.hungerBoost,
    required this.happinessBoost,
    this.energyBoost = 0.0,
    this.requiredLevel = 1,
    required this.category,
  });
}

/// Catalog of cat foods
class CatFoodCatalog {
  static const allItems = <FoodItem>[
    FoodItem(
      id: 'cat_fish',
      name: 'Balık',
      emoji: '🐟',
      price: 10,
      hungerBoost: 0.20,
      happinessBoost: 0.08,
      category: FoodCategory.fish,
    ),
    FoodItem(
      id: 'cat_milk',
      name: 'Süt',
      emoji: '🥛',
      price: 5,
      hungerBoost: 0.10,
      happinessBoost: 0.10,
      category: FoodCategory.dairy,
    ),
    FoodItem(
      id: 'cat_chicken',
      name: 'Tavuk',
      emoji: '🍗',
      price: 12,
      hungerBoost: 0.25,
      happinessBoost: 0.06,
      energyBoost: 0.03,
      category: FoodCategory.meat,
    ),
    FoodItem(
      id: 'cat_meat',
      name: 'Et',
      emoji: '🥩',
      price: 15,
      hungerBoost: 0.30,
      happinessBoost: 0.05,
      energyBoost: 0.05,
      requiredLevel: 2,
      category: FoodCategory.meat,
    ),
    FoodItem(
      id: 'cat_cheese',
      name: 'Peynir',
      emoji: '🧀',
      price: 8,
      hungerBoost: 0.15,
      happinessBoost: 0.12,
      requiredLevel: 2,
      category: FoodCategory.dairy,
    ),
    FoodItem(
      id: 'cat_sushi',
      name: 'Sushi',
      emoji: '🍣',
      price: 20,
      hungerBoost: 0.28,
      happinessBoost: 0.15,
      energyBoost: 0.05,
      requiredLevel: 3,
      category: FoodCategory.fish,
    ),
    FoodItem(
      id: 'cat_cake',
      name: 'Pasta',
      emoji: '🎂',
      price: 25,
      hungerBoost: 0.15,
      happinessBoost: 0.25,
      requiredLevel: 4,
      category: FoodCategory.treat,
    ),
    FoodItem(
      id: 'cat_premium',
      name: 'Premium Mama',
      emoji: '🧪',
      price: 30,
      hungerBoost: 0.40,
      happinessBoost: 0.10,
      energyBoost: 0.10,
      requiredLevel: 5,
      category: FoodCategory.premium,
    ),
  ];

  static FoodItem? getById(String id) {
    try {
      return allItems.firstWhere((f) => f.id == id);
    } catch (_) {
      return null;
    }
  }
}

/// Catalog of dog foods
class DogFoodCatalog {
  static const allItems = <FoodItem>[
    FoodItem(
      id: 'dog_bone',
      name: 'Kemik',
      emoji: '🦴',
      price: 8,
      hungerBoost: 0.18,
      happinessBoost: 0.10,
      category: FoodCategory.treat,
    ),
    FoodItem(
      id: 'dog_kibble',
      name: 'Mama',
      emoji: '🥣',
      price: 5,
      hungerBoost: 0.15,
      happinessBoost: 0.05,
      category: FoodCategory.premium,
    ),
    FoodItem(
      id: 'dog_sausage',
      name: 'Sosis',
      emoji: '🌭',
      price: 12,
      hungerBoost: 0.25,
      happinessBoost: 0.08,
      energyBoost: 0.03,
      category: FoodCategory.meat,
    ),
    FoodItem(
      id: 'dog_steak',
      name: 'Biftek',
      emoji: '🥩',
      price: 18,
      hungerBoost: 0.32,
      happinessBoost: 0.06,
      energyBoost: 0.05,
      requiredLevel: 2,
      category: FoodCategory.meat,
    ),
    FoodItem(
      id: 'dog_chicken',
      name: 'Tavuk Budu',
      emoji: '🍗',
      price: 14,
      hungerBoost: 0.28,
      happinessBoost: 0.07,
      energyBoost: 0.04,
      requiredLevel: 2,
      category: FoodCategory.meat,
    ),
    FoodItem(
      id: 'dog_fish',
      name: 'Somon',
      emoji: '🐟',
      price: 20,
      hungerBoost: 0.30,
      happinessBoost: 0.12,
      energyBoost: 0.05,
      requiredLevel: 3,
      category: FoodCategory.fish,
    ),
    FoodItem(
      id: 'dog_treat',
      name: 'Ödül Maması',
      emoji: '🍖',
      price: 22,
      hungerBoost: 0.18,
      happinessBoost: 0.22,
      requiredLevel: 4,
      category: FoodCategory.treat,
    ),
    FoodItem(
      id: 'dog_premium',
      name: 'Premium Mama',
      emoji: '⭐',
      price: 30,
      hungerBoost: 0.40,
      happinessBoost: 0.10,
      energyBoost: 0.10,
      requiredLevel: 5,
      category: FoodCategory.premium,
    ),
  ];

  static FoodItem? getById(String id) {
    try {
      return allItems.firstWhere((f) => f.id == id);
    } catch (_) {
      return null;
    }
  }
}
