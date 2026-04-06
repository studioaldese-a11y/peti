// Shared feeding schedule — meal times, streaks, and favorite food.

/// Which meal period is active
enum MealType {
  breakfast, // 07:00 – 09:00
  lunch,     // 12:00 – 14:00
  dinner;    // 18:00 – 20:00

  String get displayName => switch (this) {
        breakfast => 'Kahvaltı',
        lunch => 'Öğle Yemeği',
        dinner => 'Akşam Yemeği',
      };

  String get emoji => switch (this) {
        breakfast => '🌅',
        lunch => '☀️',
        dinner => '🌙',
      };
}

/// Tracks feeding schedule state
class FeedingSchedule {
  final DateTime? lastBreakfast;
  final DateTime? lastLunch;
  final DateTime? lastDinner;
  final int streak; // consecutive days with all 3 meals
  final String? favoriteFoodId;
  final DateTime? lastFeedDate; // for tracking daily streak

  const FeedingSchedule({
    this.lastBreakfast,
    this.lastLunch,
    this.lastDinner,
    this.streak = 0,
    this.favoriteFoodId,
    this.lastFeedDate,
  });

  FeedingSchedule copyWith({
    DateTime? lastBreakfast,
    DateTime? lastLunch,
    DateTime? lastDinner,
    int? streak,
    String? favoriteFoodId,
    DateTime? lastFeedDate,
  }) {
    return FeedingSchedule(
      lastBreakfast: lastBreakfast ?? this.lastBreakfast,
      lastLunch: lastLunch ?? this.lastLunch,
      lastDinner: lastDinner ?? this.lastDinner,
      streak: streak ?? this.streak,
      favoriteFoodId: favoriteFoodId ?? this.favoriteFoodId,
      lastFeedDate: lastFeedDate ?? this.lastFeedDate,
    );
  }

  /// Current meal type based on time of day, null if not meal time
  static MealType? currentMealType([DateTime? now]) {
    final t = now ?? DateTime.now();
    final hour = t.hour;
    if (hour >= 7 && hour < 9) return MealType.breakfast;
    if (hour >= 12 && hour < 14) return MealType.lunch;
    if (hour >= 18 && hour < 20) return MealType.dinner;
    return null;
  }

  /// Whether it's currently a meal time
  bool get isMealTime => currentMealType() != null;

  /// Meal-time bonus multiplier: 1.5x during meal time
  double get mealTimeMultiplier => isMealTime ? 1.5 : 1.0;

  /// Whether a specific food is the pet's favorite
  bool isFavorite(String foodId) => favoriteFoodId == foodId;

  /// Favorite food bonus multiplier: 1.3x if favorite
  double favoriteFoodMultiplier(String foodId) =>
      isFavorite(foodId) ? 1.3 : 1.0;

  /// Combined bonus multiplier for a food at current time
  double totalMultiplier(String foodId) =>
      mealTimeMultiplier * favoriteFoodMultiplier(foodId);

  /// Whether this meal was already fed today
  bool _isFedToday(DateTime? lastFed) {
    if (lastFed == null) return false;
    final now = DateTime.now();
    return lastFed.year == now.year &&
        lastFed.month == now.month &&
        lastFed.day == now.day;
  }

  /// Whether the current meal has already been fed today
  bool get currentMealFedToday {
    final meal = currentMealType();
    if (meal == null) return false;
    return switch (meal) {
      MealType.breakfast => _isFedToday(lastBreakfast),
      MealType.lunch => _isFedToday(lastLunch),
      MealType.dinner => _isFedToday(lastDinner),
    };
  }

  /// Record a feeding, updating the appropriate meal slot and streak
  FeedingSchedule recordFeeding() {
    final now = DateTime.now();
    final meal = currentMealType(now);
    var updated = this;

    if (meal != null) {
      updated = switch (meal) {
        MealType.breakfast => updated.copyWith(lastBreakfast: now),
        MealType.lunch => updated.copyWith(lastLunch: now),
        MealType.dinner => updated.copyWith(lastDinner: now),
      };
    }

    // Update streak: if last feed was yesterday or today, continue streak
    if (lastFeedDate != null) {
      final daysDiff = now.difference(lastFeedDate!).inDays;
      if (daysDiff == 0) {
        // same day, no streak change
        updated = updated.copyWith(lastFeedDate: now);
      } else if (daysDiff == 1) {
        // next day → increment streak
        updated = updated.copyWith(
          streak: streak + 1,
          lastFeedDate: now,
        );
      } else {
        // missed days → reset streak
        updated = updated.copyWith(streak: 1, lastFeedDate: now);
      }
    } else {
      updated = updated.copyWith(streak: 1, lastFeedDate: now);
    }

    return updated;
  }

  /// Streak reward coins
  int get streakRewardCoins {
    if (streak >= 30) return 100;
    if (streak >= 7) return 25;
    if (streak >= 3) return 10;
    return 0;
  }

  /// Next streak milestone
  int get nextMilestone {
    if (streak < 3) return 3;
    if (streak < 7) return 7;
    if (streak < 30) return 30;
    return 30;
  }
}
