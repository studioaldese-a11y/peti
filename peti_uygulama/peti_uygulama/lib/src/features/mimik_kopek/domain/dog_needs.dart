// Mimik Köpek needs system — 4 stat bars that affect behavior.

/// The dog's 4 core needs, each ranging from 0.0 (empty) to 1.0 (full)
class DogNeeds {
  final double happiness;
  final double hunger;     // 1.0 = full, 0.0 = starving
  final double energy;
  final double cleanliness;

  const DogNeeds({
    this.happiness = 0.7,
    this.hunger = 0.8,
    this.energy = 0.9,
    this.cleanliness = 0.7,
  });

  DogNeeds copyWith({
    double? happiness,
    double? hunger,
    double? energy,
    double? cleanliness,
  }) {
    return DogNeeds(
      happiness: (happiness ?? this.happiness).clamp(0.0, 1.0),
      hunger: (hunger ?? this.hunger).clamp(0.0, 1.0),
      energy: (energy ?? this.energy).clamp(0.0, 1.0),
      cleanliness: (cleanliness ?? this.cleanliness).clamp(0.0, 1.0),
    );
  }

  /// Apply natural decay over time
  DogNeeds decay() {
    return copyWith(
      happiness: happiness - 0.003,
      hunger: hunger - 0.004,
      energy: energy - 0.002,
      cleanliness: cleanliness - 0.002,
    );
  }

  /// Feed the dog
  DogNeeds feed() {
    return copyWith(
      hunger: hunger + 0.25,
      happiness: happiness + 0.05,
    );
  }

  /// Play with the dog
  DogNeeds play() {
    return copyWith(
      happiness: happiness + 0.20,
      energy: energy - 0.10,
      hunger: hunger - 0.05,
    );
  }

  /// Put the dog to sleep
  DogNeeds sleep() {
    return copyWith(
      energy: energy + 0.30,
      happiness: happiness + 0.05,
    );
  }

  /// Wash the dog
  DogNeeds wash() {
    return copyWith(
      cleanliness: cleanliness + 0.30,
      happiness: happiness + 0.03,
    );
  }

  /// Overall wellbeing score
  double get overall =>
      (happiness + hunger + energy + cleanliness) / 4.0;

  /// Whether any need is critically low
  bool get hasCriticalNeed =>
      happiness < 0.2 || hunger < 0.2 || energy < 0.2 || cleanliness < 0.2;

  /// Which need is lowest
  String get lowestNeedName {
    final map = {
      'Mutluluk': happiness,
      'Açlık': hunger,
      'Enerji': energy,
      'Temizlik': cleanliness,
    };
    return map.entries.reduce((a, b) => a.value < b.value ? a : b).key;
  }
}
