// Milo Room mood system — defines mood states matching pseudo code.

/// All possible Milo moods (drives sprite selection & behavior)
enum MiloMood {
  happy,
  hungry,
  sleepy,
  sad,
  angry,
  neutral;

  /// Display name (Turkish)
  String get displayName {
    switch (this) {
      case MiloMood.happy:
        return 'Mutlu';
      case MiloMood.hungry:
        return 'Aç';
      case MiloMood.sleepy:
        return 'Uykulu';
      case MiloMood.sad:
        return 'Üzgün';
      case MiloMood.angry:
        return 'Kızgın';
      case MiloMood.neutral:
        return 'Normal';
    }
  }

  /// Emoji representation
  String get emoji {
    switch (this) {
      case MiloMood.happy:
        return '😊';
      case MiloMood.hungry:
        return '😾';
      case MiloMood.sleepy:
        return '😴';
      case MiloMood.sad:
        return '😢';
      case MiloMood.angry:
        return '😡';
      case MiloMood.neutral:
        return '😐';
    }
  }

  /// Which sprite image to show for this mood
  String get spriteAsset {
    switch (this) {
      case MiloMood.happy:
        return 'assets/images/milo_room/milo_happy.png';
      case MiloMood.hungry:
        return 'assets/images/milo_room/milo_angry.png';
      case MiloMood.sleepy:
        return 'assets/images/milo_room/milo_sleeping.png';
      case MiloMood.sad:
        return 'assets/images/milo_room/milo_sad.png';
      case MiloMood.angry:
        return 'assets/images/milo_room/milo_angry.png';
      case MiloMood.neutral:
        return 'assets/images/milo_room/milo_idle.png';
    }
  }
}

/// Scene / room that Milo is currently in
enum MiloScene {
  mainRoom,
  toiletRoom;

  String get displayName {
    switch (this) {
      case MiloScene.mainRoom:
        return 'Milo\'nun Odası';
      case MiloScene.toiletRoom:
        return 'Tuvalet';
    }
  }

  String get backgroundAsset {
    switch (this) {
      case MiloScene.mainRoom:
        return 'assets/images/milo_room/room_night.png';
      case MiloScene.toiletRoom:
        return 'assets/images/milo_room/toilet_room.png';
    }
  }
}
