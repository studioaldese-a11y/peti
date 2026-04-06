// Milo Room controller — manages all state including needs, mood,
// touch interactions, scene transitions, and the toilet flow.

import 'dart:async';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../domain/milo_needs.dart';
import '../domain/milo_mood.dart';

/// Complete state snapshot for the Milo Room experience
class MiloRoomState {
  final MiloNeeds needs;
  final MiloMood mood;
  final MiloScene currentScene;
  final int tapCount;
  final double tapTimer;
  final bool isHolding;
  final double holdTime;
  final bool isDragging;
  final bool isUsingToilet;
  final bool isPeeing;
  final String currentSprite;
  final DateTime lastInteraction;

  const MiloRoomState({
    this.needs = const MiloNeeds(),
    this.mood = MiloMood.happy,
    this.currentScene = MiloScene.mainRoom,
    this.tapCount = 0,
    this.tapTimer = 0,
    this.isHolding = false,
    this.holdTime = 0,
    this.isDragging = false,
    this.isUsingToilet = false,
    this.isPeeing = false,
    this.currentSprite = 'assets/images/milo_room/milo_idle.png',
    required this.lastInteraction,
  });

  MiloRoomState copyWith({
    MiloNeeds? needs,
    MiloMood? mood,
    MiloScene? currentScene,
    int? tapCount,
    double? tapTimer,
    bool? isHolding,
    double? holdTime,
    bool? isDragging,
    bool? isUsingToilet,
    bool? isPeeing,
    String? currentSprite,
    DateTime? lastInteraction,
  }) {
    return MiloRoomState(
      needs: needs ?? this.needs,
      mood: mood ?? this.mood,
      currentScene: currentScene ?? this.currentScene,
      tapCount: tapCount ?? this.tapCount,
      tapTimer: tapTimer ?? this.tapTimer,
      isHolding: isHolding ?? this.isHolding,
      holdTime: holdTime ?? this.holdTime,
      isDragging: isDragging ?? this.isDragging,
      isUsingToilet: isUsingToilet ?? this.isUsingToilet,
      isPeeing: isPeeing ?? this.isPeeing,
      currentSprite: currentSprite ?? this.currentSprite,
      lastInteraction: lastInteraction ?? this.lastInteraction,
    );
  }
}

/// Riverpod Notifier managing all Milo Room state and timers
class MiloRoomController extends Notifier<MiloRoomState> {
  Timer? _updateTimer;
  Timer? _tapResetTimer;

  @override
  MiloRoomState build() {
    ref.onDispose(_disposeTimers);
    Future.microtask(() {
      _startUpdateLoop();
    });
    return MiloRoomState(lastInteraction: DateTime.now());
  }

  void _disposeTimers() {
    _updateTimer?.cancel();
    _tapResetTimer?.cancel();
  }

  // ── UPDATE LOOP (her 3 saniyede) ────────────────────
  void _startUpdateLoop() {
    _updateTimer = Timer.periodic(const Duration(seconds: 3), (_) {
      _update();
    });
  }

  void _update() {
    // 1. Barlar otomatik değişir
    var newNeeds = state.needs.decay();

    // 2. Mood güncelle (pseudo kod'a göre)
    MiloMood newMood = state.mood;
    String newSprite = state.currentSprite;

    if (newNeeds.bladderFull && state.currentScene != MiloScene.toiletRoom) {
      // Bladder dolmuş → tuvalete git
      _goToToilet();
      return;
    } else if (newNeeds.hunger < 0.3) {
      newMood = MiloMood.hungry;
      newSprite = 'assets/images/milo_room/milo_angry.png';
    } else if (newNeeds.energy < 0.3) {
      newMood = MiloMood.sleepy;
      newSprite = 'assets/images/milo_room/milo_sleeping.png';
    } else if (newNeeds.happiness < 0.3) {
      newMood = MiloMood.sad;
      newSprite = 'assets/images/milo_room/milo_sad.png';
    } else if (newNeeds.happiness > 0.7 &&
        newNeeds.energy > 0.5 &&
        newNeeds.hunger > 0.5) {
      newMood = MiloMood.happy;
      newSprite = 'assets/images/milo_room/milo_happy.png';
    } else {
      newMood = MiloMood.neutral;
      newSprite = 'assets/images/milo_room/milo_idle.png';
    }

    state = state.copyWith(
      needs: newNeeds,
      mood: newMood,
      currentSprite: newSprite,
    );
  }

  // ── DOKUNMA / BASMA / SÜRÜKLEME ───────────────────
  void onTap() {
    final newCount = state.tapCount + 1;

    state = state.copyWith(
      tapCount: newCount,
      lastInteraction: DateTime.now(),
    );

    // Tap timer sıfırla
    _tapResetTimer?.cancel();
    _tapResetTimer = Timer(const Duration(milliseconds: 600), () {
      state = state.copyWith(tapCount: 0);
    });

    // Tap count bazlı animasyon
    if (newCount >= 5) {
      // Hızlı koşma
      state = state.copyWith(
        currentSprite: 'assets/images/milo_room/milo_happy.png',
        tapCount: 0,
        needs: state.needs.copyWith(
          happiness: state.needs.happiness + 0.05,
        ),
      );
    } else if (newCount == 3) {
      // Zıplama
      state = state.copyWith(
        currentSprite: 'assets/images/milo_room/milo_happy.png',
        needs: state.needs.copyWith(
          happiness: state.needs.happiness + 0.03,
        ),
      );
    } else {
      // Normal dokunma — mood'a göre tepki
      switch (state.mood) {
        case MiloMood.happy:
          state = state.copyWith(
            currentSprite: 'assets/images/milo_room/milo_happy.png',
            needs: state.needs.copyWith(
              happiness: state.needs.happiness + 0.02,
            ),
          );
          break;
        case MiloMood.sleepy:
          state = state.copyWith(
            currentSprite: 'assets/images/milo_room/milo_sleeping.png',
          );
          break;
        case MiloMood.angry:
        case MiloMood.hungry:
          state = state.copyWith(
            currentSprite: 'assets/images/milo_room/milo_angry.png',
          );
          break;
        default:
          state = state.copyWith(
            currentSprite: 'assets/images/milo_room/milo_idle.png',
            needs: state.needs.copyWith(
              happiness: state.needs.happiness + 0.01,
            ),
          );
      }
    }
  }

  void onHoldStart() {
    state = state.copyWith(isHolding: true, holdTime: 0);
  }

  void onHoldEnd() {
    if (state.holdTime > 1.2) {
      // Belly roll animation
      state = state.copyWith(
        currentSprite: 'assets/images/milo_room/milo_happy.png',
        needs: state.needs.copyWith(
          happiness: state.needs.happiness + 0.08,
        ),
      );
    }
    state = state.copyWith(isHolding: false, holdTime: 0);
  }

  void onDragStart() {
    state = state.copyWith(isDragging: true);
  }

  void onDragUpdate() {
    // Sürükleme sırasında happiness azalır
    var newNeeds = state.needs.copyWith(
      happiness: state.needs.happiness - 0.002,
    );

    MiloMood newMood = state.mood;
    String newSprite = state.currentSprite;

    if (newNeeds.happiness < 0.4) {
      newMood = MiloMood.angry;
      newSprite = 'assets/images/milo_room/milo_angry.png';
    }

    state = state.copyWith(
      needs: newNeeds,
      mood: newMood,
      currentSprite: newSprite,
    );
  }

  void onDragEnd() {
    state = state.copyWith(isDragging: false);
    if (state.needs.happiness < 0.4) {
      // Kızgınsa yatağa koş
      state = state.copyWith(
        currentSprite: 'assets/images/milo_room/milo_angry.png',
      );
    }
  }

  // ── MAMA VER ───────────────────────────────────────
  void feedMilo() {
    state = state.copyWith(
      needs: state.needs.feed(),
      mood: MiloMood.happy,
      currentSprite: 'assets/images/milo_room/milo_happy.png',
      lastInteraction: DateTime.now(),
    );
  }

  // ── UYUT ───────────────────────────────────────────
  void sleepMilo() {
    state = state.copyWith(
      needs: state.needs.sleep(),
      mood: MiloMood.sleepy,
      currentSprite: 'assets/images/milo_room/milo_sleeping.png',
      lastInteraction: DateTime.now(),
    );
  }

  // ── OYNA ───────────────────────────────────────────
  void playMilo() {
    state = state.copyWith(
      needs: state.needs.play(),
      mood: MiloMood.happy,
      currentSprite: 'assets/images/milo_room/milo_happy.png',
      lastInteraction: DateTime.now(),
    );
  }

  // ── TUVALET ────────────────────────────────────────
  void _goToToilet() {
    state = state.copyWith(
      currentScene: MiloScene.toiletRoom,
      isUsingToilet: true,
      currentSprite: 'assets/images/milo_room/milo_peeing.png',
    );

    // Otomatik iş yap ve geri dön (3 saniye sonra)
    Future.delayed(const Duration(seconds: 3), () {
      state = state.copyWith(
        needs: state.needs.useToilet(),
        isPeeing: false,
        isUsingToilet: false,
      );
      // 2 saniye daha sonra ana odaya dön
      Future.delayed(const Duration(seconds: 2), () {
        returnToMainRoom();
      });
    });
  }

  void goToToiletManual() {
    if (state.currentScene == MiloScene.toiletRoom) return;
    state = state.copyWith(
      currentScene: MiloScene.toiletRoom,
      currentSprite: 'assets/images/milo_room/milo_idle.png',
    );
  }

  void useToilet() {
    if (state.needs.bladder < 0.1) {
      // Tuvalet ihtiyacı yok — kızgın tepki
      state = state.copyWith(
        currentSprite: 'assets/images/milo_room/milo_angry.png',
        needs: state.needs.copyWith(
          happiness: state.needs.happiness - 0.03,
        ),
      );
      return;
    }

    state = state.copyWith(
      isPeeing: true,
      currentSprite: 'assets/images/milo_room/milo_peeing.png',
    );

    Future.delayed(const Duration(seconds: 2), () {
      state = state.copyWith(
        needs: state.needs.useToilet(),
        isPeeing: false,
        currentSprite: 'assets/images/milo_room/milo_happy.png',
        mood: MiloMood.happy,
      );
    });
  }

  void cleanToilet() {
    state = state.copyWith(
      needs: state.needs.copyWith(
        happiness: state.needs.happiness + 0.05,
      ),
      currentSprite: 'assets/images/milo_room/milo_happy.png',
      mood: MiloMood.happy,
    );
  }

  void returnToMainRoom() {
    state = state.copyWith(
      currentScene: MiloScene.mainRoom,
      currentSprite: 'assets/images/milo_room/milo_idle.png',
      mood: MiloMood.neutral,
    );
  }

  void peekToilet() {
    // Tuvalet kirli olduğunda bakma
    state = state.copyWith(
      currentSprite: 'assets/images/milo_room/milo_angry.png',
      needs: state.needs.copyWith(
        happiness: state.needs.happiness - 0.03,
      ),
    );
  }
}

/// Provider for the Milo Room controller
final miloRoomProvider =
    NotifierProvider<MiloRoomController, MiloRoomState>(
  MiloRoomController.new,
);
