// Mimik Köpek controller — manages all state: emotion, needs, room, outfit, economy.

import 'dart:async';
import 'dart:math' as math;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../domain/dog_emotion.dart';
import '../domain/dog_room.dart';
import '../domain/dog_needs.dart';
import '../domain/dog_outfit.dart';
import '../domain/dog_economy.dart';
import '../../shared/domain/food_item.dart';
import '../../shared/domain/food_inventory.dart';
import '../../shared/domain/feeding_schedule.dart';

/// Complete state for the Mimik Köpek experience
class MimikKopekState {
  final DogEmotion emotion;
  final DogEmotion previousEmotion;
  final DogNeeds needs;
  final DogRoom currentRoom;
  final DogOutfit outfit;
  final PlayerWallet wallet;
  final FoodInventory foodInventory;
  final FeedingSchedule feedingSchedule;
  final int rapidTapCount;
  final DateTime lastInteraction;

  const MimikKopekState({
    this.emotion = DogEmotion.idle,
    this.previousEmotion = DogEmotion.idle,
    this.needs = const DogNeeds(),
    this.currentRoom = DogRoom.livingRoom,
    this.outfit = const DogOutfit(),
    this.wallet = const PlayerWallet(),
    this.foodInventory = const FoodInventory(),
    this.feedingSchedule = const FeedingSchedule(),
    this.rapidTapCount = 0,
    required this.lastInteraction,
  });

  MimikKopekState copyWith({
    DogEmotion? emotion,
    DogEmotion? previousEmotion,
    DogNeeds? needs,
    DogRoom? currentRoom,
    DogOutfit? outfit,
    PlayerWallet? wallet,
    FoodInventory? foodInventory,
    FeedingSchedule? feedingSchedule,
    int? rapidTapCount,
    DateTime? lastInteraction,
  }) {
    return MimikKopekState(
      emotion: emotion ?? this.emotion,
      previousEmotion: previousEmotion ?? this.previousEmotion,
      needs: needs ?? this.needs,
      currentRoom: currentRoom ?? this.currentRoom,
      outfit: outfit ?? this.outfit,
      wallet: wallet ?? this.wallet,
      foodInventory: foodInventory ?? this.foodInventory,
      feedingSchedule: feedingSchedule ?? this.feedingSchedule,
      rapidTapCount: rapidTapCount ?? this.rapidTapCount,
      lastInteraction: lastInteraction ?? this.lastInteraction,
    );
  }
}

/// Riverpod Notifier for Mimik Köpek
class MimikKopekController extends Notifier<MimikKopekState> {
  Timer? _needsTimer;
  Timer? _inactivityTimer;
  Timer? _emotionResetTimer;

  @override
  MimikKopekState build() {
    ref.onDispose(_disposeTimers);
    Future.microtask(() {
      _startNeedsDecay();
      _resetInactivityTimer();
    });
    return MimikKopekState(lastInteraction: DateTime.now());
  }

  void _disposeTimers() {
    _needsTimer?.cancel();
    _inactivityTimer?.cancel();
    _emotionResetTimer?.cancel();
  }

  // ── Room ──────────────────────────────────────────

  void switchRoom(DogRoom room) {
    if (room == state.currentRoom) return;
    final wakeUp = state.emotion == DogEmotion.sleepy;
    state = state.copyWith(
      currentRoom: room,
      emotion: wakeUp ? DogEmotion.idle : null,
      previousEmotion: state.emotion,
      lastInteraction: DateTime.now(),
    );
    _resetInactivityTimer();
  }

  // ── Touch Gestures ────────────────────────────────
  // Hit zones: head=top 30%, belly=middle 40%, tail=bottom 30%

  void onTapAt(double relativeY) {
    _recordInteraction();

    if (state.emotion == DogEmotion.sleepy) {
      _setEmotion(DogEmotion.confused);
      return;
    }

    if (relativeY < 0.3) {
      // Head tap → happy
      _setEmotion(DogEmotion.happy);
      _addXp(2);
    } else if (relativeY < 0.7) {
      // Belly tap → laughing
      _setEmotion(DogEmotion.laughing);
      _addXp(3);
    } else {
      // Tail tap → angry
      _setEmotion(DogEmotion.angry);
    }
  }

  void onDoubleTap() {
    _recordInteraction();
    if (state.emotion == DogEmotion.sleepy) {
      _setEmotion(DogEmotion.shocked);
      return;
    }
    _setEmotion(DogEmotion.happy);
    _addXp(5);
  }

  void onLongPress() {
    _recordInteraction();
    _setEmotion(DogEmotion.confused);
  }

  void onSwipe() {
    _recordInteraction();

    final newCount = state.rapidTapCount + 1;
    state = state.copyWith(rapidTapCount: newCount);

    if (newCount >= 3) {
      _setEmotion(DogEmotion.dizzy);
      state = state.copyWith(rapidTapCount: 0);
    } else {
      _setEmotion(DogEmotion.shocked);
    }
  }

  // ── Needs Actions ─────────────────────────────────

  void feedDog() {
    _recordInteraction();
    state = state.copyWith(needs: state.needs.feed());
    _setEmotion(DogEmotion.happy);
    _addXp(5);
  }

  /// Feed with a specific food item (with bonuses)
  bool feedDogWithItem(FoodItem food) {
    _recordInteraction();
    final newInv = state.foodInventory.useItem(food.id);
    if (newInv == null) return false;

    final schedule = state.feedingSchedule;
    final multiplier = schedule.totalMultiplier(food.id);

    final newNeeds = state.needs.copyWith(
      hunger: state.needs.hunger + food.hungerBoost * multiplier,
      happiness: state.needs.happiness + food.happinessBoost * multiplier,
      energy: state.needs.energy + food.energyBoost * multiplier,
    );

    final newSchedule = schedule.recordFeeding();
    final streakCoins = newSchedule.streakRewardCoins;

    state = state.copyWith(
      needs: newNeeds,
      foodInventory: newInv,
      feedingSchedule: newSchedule,
      wallet: state.wallet.addReward(xp: 8, coins: streakCoins),
    );
    _setEmotion(DogEmotion.happy);
    return true;
  }

  /// Buy a food item from shop
  bool buyFood(String foodId) {
    final food = DogFoodCatalog.getById(foodId);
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

  /// Initialize favorite food
  void initFavoriteFood() {
    if (state.feedingSchedule.favoriteFoodId != null) return;
    final rng = math.Random();
    final foods = DogFoodCatalog.allItems;
    final fav = foods[rng.nextInt(foods.length)];
    state = state.copyWith(
      feedingSchedule: state.feedingSchedule.copyWith(
        favoriteFoodId: fav.id,
      ),
    );
  }

  void playWithDog() {
    _recordInteraction();
    state = state.copyWith(needs: state.needs.play());
    _setEmotion(DogEmotion.laughing);
    _addXp(8);
  }

  void putToSleep() {
    _recordInteraction();
    state = state.copyWith(needs: state.needs.sleep());
    _setEmotion(DogEmotion.sleepy);
  }

  void washDog() {
    _recordInteraction();
    state = state.copyWith(needs: state.needs.wash());
    _setEmotion(DogEmotion.shocked); // initially surprised by water
    Future.delayed(const Duration(milliseconds: 800), () {
      if (state.emotion == DogEmotion.shocked) {
        _setEmotion(DogEmotion.happy);
      }
    });
    _addXp(5);
  }

  // ── Outfit ────────────────────────────────────────

  bool buyItem(OutfitItem item) {
    if (state.outfit.ownsItem(item.id)) return true;

    final newWallet = state.wallet.spend(item.price);
    if (newWallet == null) return false;

    state = state.copyWith(
      wallet: newWallet,
      outfit: state.outfit.copyWith(
        ownedItems: {...state.outfit.ownedItems, item.id},
      ),
    );
    return true;
  }

  void equipItem(OutfitItem item) {
    if (!state.outfit.ownsItem(item.id)) return;

    switch (item.category) {
      case OutfitCategory.hat:
        state = state.copyWith(
          outfit: state.outfit.copyWith(hatId: () => item.id),
        );
        break;
      case OutfitCategory.glasses:
        state = state.copyWith(
          outfit: state.outfit.copyWith(glassesId: () => item.id),
        );
        break;
      case OutfitCategory.costume:
        state = state.copyWith(
          outfit: state.outfit.copyWith(costumeId: () => item.id),
        );
        break;
    }
  }

  void unequipSlot(OutfitCategory category) {
    switch (category) {
      case OutfitCategory.hat:
        state = state.copyWith(
          outfit: state.outfit.copyWith(hatId: () => null),
        );
        break;
      case OutfitCategory.glasses:
        state = state.copyWith(
          outfit: state.outfit.copyWith(glassesId: () => null),
        );
        break;
      case OutfitCategory.costume:
        state = state.copyWith(
          outfit: state.outfit.copyWith(costumeId: () => null),
        );
        break;
    }
  }

  // ── Economy ───────────────────────────────────────

  void claimDailyReward() {
    if (!state.wallet.canClaimDailyReward) return;
    state = state.copyWith(wallet: state.wallet.claimDaily());
    _setEmotion(DogEmotion.happy);
  }

  void addCoins(int amount) {
    state = state.copyWith(
      wallet: state.wallet.addReward(coins: amount),
    );
  }

  void _addXp(int amount) {
    state = state.copyWith(
      wallet: state.wallet.addReward(xp: amount),
    );
  }

  // ── Internal ──────────────────────────────────────

  void _setEmotion(DogEmotion emotion) {
    state = state.copyWith(
      emotion: emotion,
      previousEmotion: state.emotion,
    );

    _emotionResetTimer?.cancel();
    final resetDuration = emotion.autoResetDuration;
    if (resetDuration != null) {
      _emotionResetTimer = Timer(resetDuration, () {
        if (state.emotion == emotion) {
          state = state.copyWith(
            emotion: DogEmotion.idle,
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

  void _startNeedsDecay() {
    _needsTimer = Timer.periodic(const Duration(seconds: 5), (_) {
      // Apply base decay
      var newNeeds = state.needs.decay();

      // Room bonuses
      switch (state.currentRoom) {
        case DogRoom.livingRoom:
          newNeeds = newNeeds.copyWith(happiness: newNeeds.happiness + 0.002);
          break;
        case DogRoom.kitchen:
          newNeeds = newNeeds.copyWith(hunger: newNeeds.hunger + 0.002);
          break;
        case DogRoom.bedroom:
          newNeeds = newNeeds.copyWith(energy: newNeeds.energy + 0.003);
          break;
        case DogRoom.garden:
          newNeeds = newNeeds.copyWith(
            happiness: newNeeds.happiness + 0.001,
            cleanliness: newNeeds.cleanliness + 0.001,
          );
          break;
      }

      // Sleeping boosts energy
      if (state.emotion == DogEmotion.sleepy) {
        newNeeds = newNeeds.copyWith(energy: newNeeds.energy + 0.005);
      }

      state = state.copyWith(needs: newNeeds);

      // Critical needs affect emotion
      if (state.emotion == DogEmotion.idle && state.needs.hasCriticalNeed) {
        if (state.needs.hunger < 0.2) {
          _setEmotion(DogEmotion.sad);
        } else if (state.needs.energy < 0.2) {
          _setEmotion(DogEmotion.sleepy);
        }
      }
    });
  }

  void _resetInactivityTimer() {
    _inactivityTimer?.cancel();
    final boredom = state.currentRoom.boredomDelaySec;
    final sleepSec = state.currentRoom.sleepDelaySec;

    _inactivityTimer = Timer(Duration(seconds: boredom), () {
      if (state.emotion == DogEmotion.idle) {
        _setEmotion(DogEmotion.sad); // gets sad when ignored

        _inactivityTimer = Timer(Duration(seconds: sleepSec - boredom), () {
          if (state.emotion == DogEmotion.sad) {
            _setEmotion(DogEmotion.sleepy);
          }
        });
      }
    });
  }
}

/// Provider
final mimikKopekProvider =
    NotifierProvider<MimikKopekController, MimikKopekState>(
  MimikKopekController.new,
);
