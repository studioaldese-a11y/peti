class PetStats {
  final int hunger; // 0-100, 100 is full
  final int happiness; // 0-100, 100 is very happy
  final int energy; // 0-100, 100 is fully rested
  final String status; // Normal, Hungry, Sleepy, Sad

  const PetStats({
    this.hunger = 80,
    this.happiness = 80,
    this.energy = 80,
    this.status = 'Happy',
  });

  PetStats copyWith({
    int? hunger,
    int? happiness,
    int? energy,
    String? status,
  }) {
    return PetStats(
      hunger: hunger ?? this.hunger,
      happiness: happiness ?? this.happiness,
      energy: energy ?? this.energy,
      status: status ?? this.status,
    );
  }
}
