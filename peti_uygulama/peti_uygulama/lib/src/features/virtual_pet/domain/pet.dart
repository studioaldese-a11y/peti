import 'package:peti_uygulama/src/features/virtual_pet/domain/pet_enums.dart';
import 'pet_schedule.dart';
import 'pet_interaction.dart';


class Pet {
  final String id;
  final String userId;
  final String name;
  final PetType type;
  final String? breed;
  final String? avatarUrl;
  final int? age;
  final double? weight;
  final PetGender? gender;
  
  // Backward compatibility getter for community features
  String? get imageUrl => avatarUrl;

  // Oyunlaştırma İstatistikleri (0-100)
  final double happiness;
  final double hunger;
  final double energy;

  // Programlar
  final List<PetSchedule> feedingSchedules;
  final List<PetSchedule> walkSchedules; // Köpek için
  final List<PetSchedule> playSchedules;

  // Mini-game features
  final List<String> equippedCosmetics; // IDs of equipped cosmetic items
  final PetMood currentMood;

  final int order;
  final DateTime createdAt;
  final DateTime lastInteraction;

  const Pet({
    required this.id,
    required this.userId,
    required this.name,
    required this.type,
    this.breed,
    this.avatarUrl,
    this.age,
    this.weight,
    this.gender,
    this.happiness = 100.0,
    this.hunger = 0.0,
    this.energy = 100.0,
    required this.feedingSchedules,
    this.walkSchedules = const [],
    required this.playSchedules,
    this.equippedCosmetics = const [],
    PetMood? currentMood,
    this.order = 0,
    required this.createdAt,
    required this.lastInteraction,
  }) : currentMood = currentMood ?? PetMood.neutral;

  Pet copyWith({
    String? id,
    String? userId,
    String? name,
    PetType? type,
    String? breed,
    String? avatarUrl,
    int? age,
    double? weight,
    PetGender? gender,
    double? happiness,
    double? hunger,
    double? energy,
    List<PetSchedule>? feedingSchedules,
    List<PetSchedule>? walkSchedules,
    List<PetSchedule>? playSchedules,
    List<String>? equippedCosmetics,
    PetMood? currentMood,
    int? order,
    DateTime? createdAt,
    DateTime? lastInteraction,
  }) {
    return Pet(
      id: id ?? this.id,
      userId: userId ?? this.userId,
      name: name ?? this.name,
      type: type ?? this.type,
      breed: breed ?? this.breed,
      avatarUrl: avatarUrl ?? this.avatarUrl,
      age: age ?? this.age,
      weight: weight ?? this.weight,
      gender: gender ?? this.gender,
      happiness: happiness ?? this.happiness,
      hunger: hunger ?? this.hunger,
      energy: energy ?? this.energy,
      feedingSchedules: feedingSchedules ?? this.feedingSchedules,
      walkSchedules: walkSchedules ?? this.walkSchedules,
      playSchedules: playSchedules ?? this.playSchedules,
      equippedCosmetics: equippedCosmetics ?? this.equippedCosmetics,
      currentMood: currentMood ?? this.currentMood,
      order: order ?? this.order,
      createdAt: createdAt ?? this.createdAt,
      lastInteraction: lastInteraction ?? this.lastInteraction,
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'userId': userId,
      'name': name,
      'type': type.name,
      'breed': breed,
      'avatarUrl': avatarUrl,
      'age': age,
      'weight': weight,
      'gender': gender?.name,
      'happiness': happiness,
      'hunger': hunger,
      'energy': energy,
      'feedingSchedules': feedingSchedules.map((s) => s.toMap()).toList(),
      'walkSchedules': walkSchedules.map((s) => s.toMap()).toList(),
      'playSchedules': playSchedules.map((s) => s.toMap()).toList(),
      'equippedCosmetics': equippedCosmetics,
      'currentMood': currentMood.name,
      'order': order,
      'createdAt': createdAt.toIso8601String(),
      'lastInteraction': lastInteraction.toIso8601String(),
    };
  }

  factory Pet.fromMap(Map<String, dynamic> map) {
    return Pet(
      id: map['id']?.toString() ?? '',
      userId: map['userId']?.toString() ?? '',
      name: map['name']?.toString() ?? '',
      type: PetType.values.firstWhere(
        (e) => e.name == map['type']?.toString(),
        orElse: () => PetType.dog,
      ),
      breed: map['breed']?.toString(),
      avatarUrl: map['avatarUrl']?.toString(),
      age: map['age'] != null ? (map['age'] as num).toInt() : null,
      weight: map['weight'] != null ? (map['weight'] as num).toDouble() : null,
      gender: map['gender'] != null
          ? PetGender.values.firstWhere(
              (e) => e.name == map['gender']?.toString(),
              orElse: () => PetGender.male,
            )
          : null,
      happiness: (map['happiness'] ?? 100.0).toDouble(),
      hunger: (map['hunger'] ?? 0.0).toDouble(),
      energy: (map['energy'] ?? 100.0).toDouble(),
      feedingSchedules: (map['feedingSchedules'] as List<dynamic>?)
              ?.map((s) => PetSchedule.fromMap(s as Map<String, dynamic>))
              .toList() ??
          [],
      walkSchedules: (map['walkSchedules'] as List<dynamic>?)
              ?.map((s) => PetSchedule.fromMap(s as Map<String, dynamic>))
              .toList() ??
          [],
      playSchedules: (map['playSchedules'] as List<dynamic>?)
              ?.map((s) => PetSchedule.fromMap(s as Map<String, dynamic>))
              .toList() ??
          [],
      equippedCosmetics: (map['equippedCosmetics'] as List<dynamic>?)
              ?.map((e) => e.toString())
              .toList() ??
          [],
      order: (map['order'] as num?)?.toInt() ?? 0,
      currentMood: map['currentMood'] != null
          ? PetMood.values.firstWhere(
              (e) => e.name == map['currentMood']?.toString(),
              orElse: () => PetMood.neutral,
            )
          : null,
      createdAt: _parseDateTime(map['createdAt']),
      lastInteraction: _parseDateTime(map['lastInteraction']),
    );
  }

  /// Safe DateTime parsing that handles multiple formats
  static DateTime _parseDateTime(dynamic value) {
    if (value == null) return DateTime.now();
    
    // If it's already a DateTime
    if (value is DateTime) return value;
    
    // If it's a Firestore Timestamp
    if (value.runtimeType.toString() == 'Timestamp') {
      return (value as dynamic).toDate();
    }
    
    // If it's an int (milliseconds since epoch)
    if (value is int) {
      return DateTime.fromMillisecondsSinceEpoch(value);
    }
    
    // If it's a String, try parsing
    if (value is String) {
      try {
        // Try parsing as int first
        final intValue = int.tryParse(value);
        if (intValue != null) {
          return DateTime.fromMillisecondsSinceEpoch(intValue);
        }
        // Otherwise parse as ISO 8601 string
        return DateTime.parse(value);
      } catch (e) {
        return DateTime.now();
      }
    }
    
    return DateTime.now();
  }

  /// Calculate updated stats based on time passed since last interaction
  Pet calculateUpdatedStats() {
    final now = DateTime.now();
    final hoursPassed = now.difference(lastInteraction).inHours;

    if (hoursPassed == 0) return this;

    // Açlık: Her saat +5 artış
    final newHunger = (hunger + (hoursPassed * 5)).clamp(0.0, 100.0);

    // Enerji: Gece saatlerinde dolum (00:00 - 08:00)
    double newEnergy = energy;
    if (now.hour >= 0 && now.hour < 8) {
      newEnergy = (energy + (hoursPassed * 2)).clamp(0.0, 100.0);
    }

    // Mutluluk: Her 6 saatte -10 azalış
    final happinessDecay = (hoursPassed / 6 * 10);
    final newHappiness = (happiness - happinessDecay).clamp(0.0, 100.0);

    return copyWith(
      hunger: newHunger,
      energy: newEnergy,
      happiness: newHappiness,
      lastInteraction: now,
    );
  }

  /// Update stats after feeding
  Pet afterFeeding() {
    return copyWith(
      hunger: (hunger - 40).clamp(0.0, 100.0),
      happiness: (happiness + 10).clamp(0.0, 100.0),
      lastInteraction: DateTime.now(),
    );
  }

  /// Update stats after walk (dog only)
  Pet afterWalk() {
    return copyWith(
      energy: (energy - 20).clamp(0.0, 100.0),
      happiness: (happiness + 15).clamp(0.0, 100.0),
      lastInteraction: DateTime.now(),
    );
  }

  /// Update stats after play
  Pet afterPlay() {
    return copyWith(
      energy: (energy - 20).clamp(0.0, 100.0),
      happiness: (happiness + 15).clamp(0.0, 100.0),
      lastInteraction: DateTime.now(),
    );
  }

  /// Process an interaction and return updated pet
  Pet processInteraction(InteractionType interaction) {
    final happinessBoost = interaction.happinessBoost;
    final newHappiness = (happiness + happinessBoost).clamp(0.0, 100.0);
    
    // Calculate new mood based on updated stats
    final newMood = PetMood.fromStats(
      happiness: newHappiness,
      hunger: hunger,
      energy: energy,
    );

    return copyWith(
      happiness: newHappiness,
      currentMood: newMood,
      lastInteraction: DateTime.now(),
    );
  }

  /// Equip a cosmetic item
  Pet equipCosmetic(String cosmeticId) {
    if (equippedCosmetics.contains(cosmeticId)) {
      return this; // Already equipped
    }
    
    final updatedCosmetics = [...equippedCosmetics, cosmeticId];
    return copyWith(equippedCosmetics: updatedCosmetics);
  }

  /// Unequip a cosmetic item
  Pet unequipCosmetic(String cosmeticId) {
    final updatedCosmetics = equippedCosmetics.where((id) => id != cosmeticId).toList();
    return copyWith(equippedCosmetics: updatedCosmetics);
  }

  /// Get current mood based on stats
  PetMood getMood() {
    return PetMood.fromStats(
      happiness: happiness,
      hunger: hunger,
      energy: energy,
    );
  }
}
