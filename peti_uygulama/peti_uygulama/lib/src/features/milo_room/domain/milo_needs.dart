// Milo Room needs system — 4 stat bars matching pseudo code.

/// Milo's 4 core needs.
/// hunger, energy, happiness: 0.0 (empty/bad) → 1.0 (full/good)
/// bladder: 0.0 (empty/good) → 1.0 (full/urgent)
class MiloNeeds {
  final double hunger;
  final double energy;
  final double happiness;
  final double bladder;

  const MiloNeeds({
    this.hunger = 0.7,
    this.energy = 0.8,
    this.happiness = 0.6,
    this.bladder = 0.0,
  });

  MiloNeeds copyWith({
    double? hunger,
    double? energy,
    double? happiness,
    double? bladder,
  }) {
    return MiloNeeds(
      hunger: (hunger ?? this.hunger).clamp(0.0, 1.0),
      energy: (energy ?? this.energy).clamp(0.0, 1.0),
      happiness: (happiness ?? this.happiness).clamp(0.0, 1.0),
      bladder: (bladder ?? this.bladder).clamp(0.0, 1.0),
    );
  }

  /// Apply natural decay over time (matches pseudo code rates)
  /// hunger   -= delta * 0.2  (decreases)
  /// energy   -= delta * 0.1  (decreases)
  /// bladder  += delta * 0.5  (increases — fills up)
  MiloNeeds decay() {
    return copyWith(
      hunger: hunger - 0.004,
      energy: energy - 0.002,
      bladder: bladder + 0.008,
      // happiness decays slower naturally
      happiness: happiness - 0.002,
    );
  }

  /// Feed Milo
  MiloNeeds feed() {
    return copyWith(
      hunger: hunger + 0.25,
      happiness: happiness + 0.05,
    );
  }

  /// Play with Milo
  MiloNeeds play() {
    return copyWith(
      happiness: happiness + 0.20,
      energy: energy - 0.10,
      hunger: hunger - 0.05,
    );
  }

  /// Put Milo to sleep
  MiloNeeds sleep() {
    return copyWith(
      energy: energy + 0.30,
      happiness: happiness + 0.05,
    );
  }

  /// Use the toilet — resets bladder to 0
  MiloNeeds useToilet() {
    return copyWith(
      bladder: 0.0,
      happiness: happiness - 0.02,
    );
  }

  /// Overall wellbeing score (bladder is inverted)
  double get overall =>
      (hunger + energy + happiness + (1.0 - bladder)) / 4.0;

  /// Whether any need is critically low / high
  bool get hasCriticalNeed =>
      hunger < 0.2 || energy < 0.2 || happiness < 0.2 || bladder > 0.8;

  /// Whether bladder is full (needs to go NOW)
  bool get bladderFull => bladder >= 1.0;
}
