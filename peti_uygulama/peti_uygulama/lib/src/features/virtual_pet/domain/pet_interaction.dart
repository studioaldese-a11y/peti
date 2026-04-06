/// Pet interaction and animation system

enum PetMood {
  happy,
  excited,
  playful,
  sleepy,
  hungry,
  grumpy,
  loving,
  neutral;

  String get displayName {
    switch (this) {
      case PetMood.happy:
        return 'Mutlu';
      case PetMood.excited:
        return 'Heyecanlı';
      case PetMood.playful:
        return 'Oyuncu';
      case PetMood.sleepy:
        return 'Uykulu';
      case PetMood.hungry:
        return 'Aç';
      case PetMood.grumpy:
        return 'Huysuz';
      case PetMood.loving:
        return 'Sevgi Dolu';
      case PetMood.neutral:
        return 'Normal';
    }
  }

  String get emoji {
    switch (this) {
      case PetMood.happy:
        return '😊';
      case PetMood.excited:
        return '🤩';
      case PetMood.playful:
        return '😸';
      case PetMood.sleepy:
        return '😴';
      case PetMood.hungry:
        return '😿';
      case PetMood.grumpy:
        return '😾';
      case PetMood.loving:
        return '😻';
      case PetMood.neutral:
        return '😺';
    }
  }

  /// Get mood based on pet stats
  static PetMood fromStats({
    required double happiness,
    required double hunger,
    required double energy,
  }) {
    // Hungry takes priority
    if (hunger > 70) return PetMood.hungry;
    if (hunger > 50) return PetMood.grumpy;

    // Sleepy comes next
    if (energy < 20) return PetMood.sleepy;

    // Then happiness-based moods
    if (happiness > 80 && energy > 60) return PetMood.excited;
    if (happiness > 80) return PetMood.happy;
    if (happiness > 60) return PetMood.loving;
    if (happiness < 30) return PetMood.grumpy;

    // Check for playful
    if (energy > 70 && happiness > 50) return PetMood.playful;

    return PetMood.neutral;
  }
}

enum InteractionType {
  tapHead,
  tapBody,
  tapPaw,
  tapTail,
  stroke,
  poke,
  tickle,
  feed,
  talk,
  customize;

  String get displayName {
    switch (this) {
      case InteractionType.tapHead:
        return 'Başına Dokun';
      case InteractionType.tapBody:
        return 'Gövdesine Dokun';
      case InteractionType.tapPaw:
        return 'Patisine Dokun';
      case InteractionType.tapTail:
        return 'Kuyruğuna Dokun';
      case InteractionType.stroke:
        return 'Okşa';
      case InteractionType.poke:
        return 'Dürt';
      case InteractionType.tickle:
        return 'Gıdıkla';
      case InteractionType.feed:
        return 'Besle';
      case InteractionType.talk:
        return 'Konuş';
      case InteractionType.customize:
        return 'Özelleştir';
    }
  }

  /// Get happiness boost from interaction
  double get happinessBoost {
    switch (this) {
      case InteractionType.tapHead:
        return 2.0;
      case InteractionType.tapBody:
        return 1.5;
      case InteractionType.tapPaw:
        return 3.0;
      case InteractionType.tapTail:
        return 1.0;
      case InteractionType.stroke:
        return 5.0;
      case InteractionType.poke:
        return 0.5;
      case InteractionType.tickle:
        return 4.0;
      case InteractionType.feed:
        return 10.0;
      case InteractionType.talk:
        return 8.0;
      case InteractionType.customize:
        return 15.0;
    }
  }
}

enum PetAnimationType {
  idle,
  blink,
  breathe,
  tailSwish,
  happy,
  jump,
  spin,
  headShake,
  pawWave,
  heartEyes,
  sleep,
  yawn,
  eat,
  meow,
  purr;

  String get animationName {
    switch (this) {
      case PetAnimationType.idle:
        return 'idle';
      case PetAnimationType.blink:
        return 'blink';
      case PetAnimationType.breathe:
        return 'breathe';
      case PetAnimationType.tailSwish:
        return 'tail_swish';
      case PetAnimationType.happy:
        return 'happy';
      case PetAnimationType.jump:
        return 'jump';
      case PetAnimationType.spin:
        return 'spin';
      case PetAnimationType.headShake:
        return 'head_shake';
      case PetAnimationType.pawWave:
        return 'paw_wave';
      case PetAnimationType.heartEyes:
        return 'heart_eyes';
      case PetAnimationType.sleep:
        return 'sleep';
      case PetAnimationType.yawn:
        return 'yawn';
      case PetAnimationType.eat:
        return 'eat';
      case PetAnimationType.meow:
        return 'meow';
      case PetAnimationType.purr:
        return 'purr';
    }
  }

  /// Get animation for interaction
  static PetAnimationType fromInteraction(InteractionType interaction) {
    switch (interaction) {
      case InteractionType.tapHead:
        return PetAnimationType.headShake;
      case InteractionType.tapBody:
        return PetAnimationType.happy;
      case InteractionType.tapPaw:
        return PetAnimationType.pawWave;
      case InteractionType.tapTail:
        return PetAnimationType.tailSwish;
      case InteractionType.stroke:
        return PetAnimationType.purr;
      case InteractionType.poke:
        return PetAnimationType.jump;
      case InteractionType.tickle:
        return PetAnimationType.spin;
      case InteractionType.feed:
        return PetAnimationType.eat;
      case InteractionType.talk:
        return PetAnimationType.meow;
      case InteractionType.customize:
        return PetAnimationType.heartEyes;
    }
  }
}

class PetReaction {
  final InteractionType interaction;
  final PetAnimationType animation;
  final DateTime timestamp;
  final double happinessChange;

  const PetReaction({
    required this.interaction,
    required this.animation,
    required this.timestamp,
    required this.happinessChange,
  });

  Map<String, dynamic> toMap() {
    return {
      'interaction': interaction.name,
      'animation': animation.name,
      'timestamp': timestamp.toIso8601String(),
      'happinessChange': happinessChange,
    };
  }

  factory PetReaction.fromMap(Map<String, dynamic> map) {
    return PetReaction(
      interaction: InteractionType.values.firstWhere(
        (e) => e.name == map['interaction']?.toString(),
        orElse: () => InteractionType.tapHead,
      ),
      animation: PetAnimationType.values.firstWhere(
        (e) => e.name == map['animation']?.toString(),
        orElse: () => PetAnimationType.idle,
      ),
      timestamp: DateTime.tryParse(map['timestamp']?.toString() ?? '') ?? DateTime.now(),
      happinessChange: (map['happinessChange'] ?? 0.0).toDouble(),
    );
  }

  factory PetReaction.fromInteraction(InteractionType interaction) {
    return PetReaction(
      interaction: interaction,
      animation: PetAnimationType.fromInteraction(interaction),
      timestamp: DateTime.now(),
      happinessChange: interaction.happinessBoost,
    );
  }
}
