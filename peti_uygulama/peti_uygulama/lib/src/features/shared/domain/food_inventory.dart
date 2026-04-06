// Shared food inventory — tracks owned food items by count.

/// Immutable inventory of food items.
class FoodInventory {
  final Map<String, int> _items;

  const FoodInventory([Map<String, int>? items])
      : _items = items ?? const {};

  /// Number of a specific food owned
  int countOf(String foodId) => _items[foodId] ?? 0;

  /// Whether the player has at least one of a food
  bool has(String foodId) => countOf(foodId) > 0;

  /// Total number of food items across all types
  int get totalCount => _items.values.fold(0, (a, b) => a + b);

  /// All food IDs that have at least 1 in stock
  List<String> get availableIds =>
      _items.entries.where((e) => e.value > 0).map((e) => e.key).toList();

  /// Add items to inventory
  FoodInventory addItem(String foodId, [int count = 1]) {
    final updated = Map<String, int>.from(_items);
    updated[foodId] = (updated[foodId] ?? 0) + count;
    return FoodInventory(updated);
  }

  /// Use one item from inventory (returns null if none available)
  FoodInventory? useItem(String foodId) {
    final current = countOf(foodId);
    if (current <= 0) return null;
    final updated = Map<String, int>.from(_items);
    updated[foodId] = current - 1;
    if (updated[foodId] == 0) updated.remove(foodId);
    return FoodInventory(updated);
  }
}
