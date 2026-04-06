// Mimik Kedi controller — manages all cat state including emotions,
// gestures, room, mood, needs, outfits, and economy.

import 'dart:async';
import 'dart:math' as math;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../domain/cat_emotion.dart';
import '../domain/cat_room.dart';
import '../domain/cat_needs.dart';
import '../domain/cat_outfit.dart';
import '../domain/cat_economy.dart';
import '../../shared/domain/food_item.dart';
import '../../shared/domain/food_inventory.dart';
import '../../shared/domain/feeding_schedule.dart';

/// Complete state snapshot for the Mimik Kedi experience
class MimikKediState {
  final CatEmotion emotion;
  final CatEmotion previousEmotion;
  final double mood; // 0.0 to 1.0
  final CatRoom currentRoom;
  final int rapidTapCount;
  final DateTime lastInteraction;
  final CatNeeds needs;
  final CatOutfit outfit;
  final CatWallet wallet;
  final FoodInventory foodInventory;
  final FeedingSchedule feedingSchedule;

  const MimikKediState({
    this.emotion = CatEmotion.idle,
    this.previousEmotion = CatEmotion.idle,
    this.mood = 0.7,
    this.currentRoom = CatRoom.livingRoom,
    this.rapidTapCount = 0,
    required this.lastInteraction,
    this.needs = const CatNeeds(),
    this.outfit = const CatOutfit(),
    this.wallet = const CatWallet(),
    this.foodInventory = const FoodInventory(),
    this.feedingSchedule = const FeedingSchedule(),
  });

  MimikKediState copyWith({
    CatEmotion? emotion,
    CatEmotion? previousEmotion,
    double? mood,
    CatRoom? currentRoom,
    int? rapidTapCount,
    DateTime? lastInteraction,
    CatNeeds? needs,
    CatOutfit? outfit,
    CatWallet? wallet,
    FoodInventory? foodInventory,
    FeedingSchedule? feedingSchedule,
  }) {
    return MimikKediState(
      emotion: emotion ?? this.emotion,
      previousEmotion: previousEmotion ?? this.previousEmotion,
      mood: mood ?? this.mood,
      currentRoom: currentRoom ?? this.currentRoom,
      rapidTapCount: rapidTapCount ?? this.rapidTapCount,
      lastInteraction: lastInteraction ?? this.lastInteraction,
      needs: needs ?? this.needs,
      outfit: outfit ?? this.outfit,
      wallet: wallet ?? this.wallet,
      foodInventory: foodInventory ?? this.foodInventory,
      feedingSchedule: feedingSchedule ?? this.feedingSchedule,
    );
  }
}

/// Riverpod Notifier managing all Mimik Kedi state and timers
class MimikKediController extends Notifier<MimikKediState> {
  Timer? _moodTimer;
  Timer? _needsTimer;
  Timer? _inactivityTimer;
  Timer? _emotionResetTimer;

  @override
  MimikKediState build() {
    ref.onDispose(_disposeTimers);
    // Schedule timer starts after state is initialized
    Future.microtask(() {
      _startMoodDecay();
      _startNeedsDecay();
      _resetInactivityTimer();
    });
    return MimikKediState(lastInteraction: DateTime.now());
  }

  void _disposeTimers() {
    _moodTimer?.cancel();
    _needsTimer?.cancel();
    _inactivityTimer?.cancel();
    _emotionResetTimer?.cancel();
  }

  // ── Room Management ──────────────────────────────

  void switchRoom(CatRoom room) {
    if (room == state.currentRoom) return;

    // Wake up if sleeping
    final newEmotion = state.emotion == CatEmotion.sleeping ||
            state.emotion == CatEmotion.bored
        ? CatEmotion.idle
        : state.emotion;

    state = state.copyWith(
      currentRoom: room,
      emotion: newEmotion,
      previousEmotion: state.emotion,
      lastInteraction: DateTime.now(),
    );
    _resetInactivityTimer();
  }

  // ── Touch-Zone Gesture Handlers ───────────────────

  /// Head tap → happy
  void onTapHead() {
    _recordInteraction();
    if (state.emotion == CatEmotion.sleeping) {
      _setEmotion(CatEmotion.surprised);
      return;
    }
    _setEmotion(CatEmotion.happy);
    state = state.copyWith(
      needs: state.needs.copyWith(
        happiness: state.needs.happiness + 0.03,
      ),
    );
  }

  /// Belly tap → laughing
  void onTapBelly() {
    _recordInteraction();
    if (state.emotion == CatEmotion.sleeping) {
      _setEmotion(CatEmotion.annoyed);
      return;
    }
    _setEmotion(CatEmotion.laughing);
    state = state.copyWith(
      needs: state.needs.copyWith(
        happiness: state.needs.happiness + 0.05,
      ),
    );
  }

  /// Tail tap → annoyed
  void onTapTail() {
    _recordInteraction();
    if (state.emotion == CatEmotion.sleeping) {
      _setEmotion(CatEmotion.annoyed);
      return;
    }
    _setEmotion(CatEmotion.annoyed);
  }

  /// Swipe → dizzy
  void onSwipe() {
    _recordInteraction();
    if (state.emotion == CatEmotion.sleeping) {
      _setEmotion(CatEmotion.shocked);
      return;
    }
    _setEmotion(CatEmotion.dizzy);
  }

  /// Long press → confused
  void onLongPress() {
    _recordInteraction();
    if (state.emotion == CatEmotion.sleeping) {
      _setEmotion(CatEmotion.annoyed);
      return;
    }
    _setEmotion(CatEmotion.confused);
  }

  // Legacy gestures for backward compatibility
  void onTap() => onTapHead();
  void onDoubleTap() {
    _recordInteraction();
    if (state.emotion == CatEmotion.sleeping) {
      _setEmotion(CatEmotion.annoyed);
      return;
    }
    if (state.currentRoom == CatRoom.kitchen) {
      _setEmotion(CatEmotion.hungryHappy);
    } else {
      _setEmotion(CatEmotion.laughing);
    }
  }
  void onDragUpdate() => onSwipe();

  // ── Needs Actions ────────────────────────────────

  void feedCat() {
    state = state.copyWith(
      needs: state.needs.feed(),
      wallet: state.wallet.addReward(xp: 5),
    );
    _setEmotion(CatEmotion.hungryHappy);
  }

  /// Feed with a specific food item (with bonuses)
  bool feedCatWithItem(FoodItem food) {
    // Check inventory
    final newInv = state.foodInventory.useItem(food.id);
    if (newInv == null) return false;

    // Calculate multiplier from schedule
    final schedule = state.feedingSchedule;
    final multiplier = schedule.totalMultiplier(food.id);

    // Apply boosted stats
    final newNeeds = state.needs.copyWith(
      hunger: state.needs.hunger + food.hungerBoost * multiplier,
      happiness: state.needs.happiness + food.happinessBoost * multiplier,
      energy: state.needs.energy + food.energyBoost * multiplier,
    );

    // Record feeding in schedule
    final newSchedule = schedule.recordFeeding();

    // Streak reward coins
    final streakCoins = newSchedule.streakRewardCoins;

    state = state.copyWith(
      needs: newNeeds,
      foodInventory: newInv,
      feedingSchedule: newSchedule,
      wallet: state.wallet.addReward(xp: 8, coins: streakCoins),
    );
    _setEmotion(CatEmotion.hungryHappy);
    return true;
  }

  /// Buy a food item from shop
  bool buyFood(String foodId) {
    final food = CatFoodCatalog.getById(foodId);
    if (food == null) return false;
    if (food.requiredLevel > state.wallet.level) return false;

    final newWallet = state.wallet.spend(food.price);
    if (newWallet == null) return false;

    state = state.copyWith(
      wallet: newWallet,
      foodInventory: state.foodInventory.addItem(foodId),
    );
    return true;
  }

  /// Initialize favorite food (called once on first build)
  void initFavoriteFood() {
    if (state.feedingSchedule.favoriteFoodId != null) return;
    final rng = math.Random();
    final foods = CatFoodCatalog.allItems;
    final fav = foods[rng.nextInt(foods.length)];
    state = state.copyWith(
      feedingSchedule: state.feedingSchedule.copyWith(
        favoriteFoodId: fav.id,
      ),
    );
  }

  void playCat() {
    state = state.copyWith(
      needs: state.needs.play(),
      wallet: state.wallet.addReward(xp: 8),
    );
    _setEmotion(CatEmotion.happy);
  }

  void sleepCat() {
    state = state.copyWith(
      needs: state.needs.sleep(),
      wallet: state.wallet.addReward(xp: 3),
    );
    _setEmotion(CatEmotion.sleeping);
  }

  void groomCat() {
    state = state.copyWith(
      needs: state.needs.groom(),
      wallet: state.wallet.addReward(xp: 4),
    );
    _setEmotion(CatEmotion.happy);
  }

  // ── Outfit Management ─────────────────────────────

  void buyOutfit(String itemId) {
    final item = CatOutfitCatalog.findById(itemId);
    if (item == null || state.outfit.ownsItem(itemId)) return;

    final newWallet = state.wallet.spend(item.price);
    if (newWallet == null) return; // not enough coins

    state = state.copyWith(
      wallet: newWallet.addReward(xp: 10),
      outfit: state.outfit.copyWith(
        ownedItems: {...state.outfit.ownedItems, itemId},
      ),
    );
    _setEmotion(CatEmotion.happy);
  }

  void equipOutfit(String itemId, CatOutfitCategory category) {
    if (!state.outfit.ownsItem(itemId)) return;
    switch (category) {
      case CatOutfitCategory.hat:
        state = state.copyWith(
          outfit: state.outfit.copyWith(hatId: () => itemId),
        );
        break;
      case CatOutfitCategory.glasses:
        state = state.copyWith(
          outfit: state.outfit.copyWith(glassesId: () => itemId),
        );
        break;
      case CatOutfitCategory.costume:
        state = state.copyWith(
          outfit: state.outfit.copyWith(costumeId: () => itemId),
        );
        break;
    }
  }

  void unequipOutfit(CatOutfitCategory category) {
    switch (category) {
      case CatOutfitCategory.hat:
        state = state.copyWith(
          outfit: state.outfit.copyWith(hatId: () => null),
        );
        break;
      case CatOutfitCategory.glasses:
        state = state.copyWith(
          outfit: state.outfit.copyWith(glassesId: () => null),
        );
        break;
      case CatOutfitCategory.costume:
        state = state.copyWith(
          outfit: state.outfit.copyWith(costumeId: () => null),
        );
        break;
    }
  }

  // ── Economy ──────────────────────────────────────

  void claimDailyReward() {
    state = state.copyWith(wallet: state.wallet.claimDaily());
    _setEmotion(CatEmotion.happy);
  }

  void addCoins(int amount) {
    state = state.copyWith(
      wallet: state.wallet.addReward(coins: amount, xp: 5),
    );
  }

  // ── Internal Logic ───────────────────────────────

  void _setEmotion(CatEmotion emotion) {
    final moodDelta = emotion.moodDelta;
    final newMood = (state.mood + moodDelta).clamp(0.0, 1.0);

    state = state.copyWith(
      emotion: emotion,
      previousEmotion: state.emotion,
      mood: newMood,
    );

    // Auto-reset to idle after emotion duration
    _emotionResetTimer?.cancel();
    final duration = emotion.autoResetDuration;

    if (duration != null) {
      _emotionResetTimer = Timer(duration, () {
        if (state.emotion == emotion) {
          state = state.copyWith(
            emotion: CatEmotion.idle,
            previousEmotion: emotion,
          );
        }
      });
    }
  }

  void _recordInteraction() {
    state = state.copyWith(lastInteraction: DateTime.now());
    _resetInactivityTimer();
  }

  // ── Mood Decay ───────────────────────────────────

  void _startMoodDecay() {
    _moodTimer = Timer.periodic(const Duration(seconds: 3), (_) {
      double decay = -0.005; // base decay

      // Room modifier
      final roomMod = state.currentRoom.moodModifier;

      // Sleeping in bedroom = extra recovery
      if (state.emotion == CatEmotion.sleeping &&
          state.currentRoom == CatRoom.bedroom) {
        decay = 0.008; // significant recovery
      } else if (state.emotion == CatEmotion.sleeping) {
        decay = state.emotion.moodDelta; // normal sleep recovery
      }

      final newMood = (state.mood + decay + roomMod).clamp(0.0, 1.0);
      state = state.copyWith(mood: newMood);
    });
  }

  // ── Needs Decay ──────────────────────────────────

  void _startNeedsDecay() {
    _needsTimer = Timer.periodic(const Duration(seconds: 5), (_) {
      var newNeeds = state.needs.decay();

      // Room bonuses
      if (state.currentRoom == CatRoom.kitchen) {
        newNeeds = newNeeds.copyWith(hunger: newNeeds.hunger + 0.001);
      } else if (state.currentRoom == CatRoom.bedroom &&
          state.emotion == CatEmotion.sleeping) {
        newNeeds = newNeeds.copyWith(energy: newNeeds.energy + 0.005);
      }

      state = state.copyWith(needs: newNeeds);

      // Trigger sad emotion if needs are critically low
      if (newNeeds.hasCriticalNeed &&
          state.emotion == CatEmotion.idle) {
        _setEmotion(CatEmotion.sad);
      }
    });
  }

  // ── Inactivity ───────────────────────────────────

  void _resetInactivityTimer() {
    _inactivityTimer?.cancel();

    final room = state.currentRoom;
    final boredomDelay = room.boredomDelay;
    final sleepDelay = room.sleepDelay;

    // Stage 1: Bored
    _inactivityTimer = Timer(Duration(seconds: boredomDelay), () {
      if (state.emotion == CatEmotion.idle) {
        state = state.copyWith(
          emotion: CatEmotion.bored,
          previousEmotion: CatEmotion.idle,
        );

        // Stage 2: Sleeping
        _inactivityTimer = Timer(
          Duration(seconds: sleepDelay - boredomDelay),
          () {
            if (state.emotion == CatEmotion.bored) {
              state = state.copyWith(
                emotion: CatEmotion.sleeping,
                previousEmotion: CatEmotion.bored,
              );
            }
          },
        );
      }
    });
  }
}

/// Provider for the Mimik Kedi controller
final mimikKediProvider =
    NotifierProvider<MimikKediController, MimikKediState>(
  MimikKediController.new,
);
