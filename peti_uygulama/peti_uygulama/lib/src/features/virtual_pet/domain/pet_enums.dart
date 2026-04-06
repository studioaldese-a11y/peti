enum PetType { dog, cat }

enum PetActivityType { feeding, walk, play }

enum PetGender { male, female }

extension PetTypeExtension on PetType {
  String get displayName {
    switch (this) {
      case PetType.dog:
        return 'Köpek';
      case PetType.cat:
        return 'Kedi';
    }
  }
  
  String get emoji {
    switch (this) {
      case PetType.dog:
        return '🐕';
      case PetType.cat:
        return '🐈';
    }
  }
}

extension PetActivityTypeExtension on PetActivityType {
  String get displayName {
    switch (this) {
      case PetActivityType.feeding:
        return 'Yemek';
      case PetActivityType.walk:
        return 'Yürüyüş';
      case PetActivityType.play:
        return 'Oyun';
    }
  }
  
  String get emoji {
    switch (this) {
      case PetActivityType.feeding:
        return '🍖';
      case PetActivityType.walk:
        return '🦴';
      case PetActivityType.play:
        return '🎾';
    }
  }
}

extension PetGenderExtension on PetGender {
  String get displayName {
    switch (this) {
      case PetGender.male:
        return 'Erkek';
      case PetGender.female:
        return 'Dişi';
    }
  }

  String get emoji {
    switch (this) {
      case PetGender.male:
        return '♂️';
      case PetGender.female:
        return '♀️';
    }
  }
}
