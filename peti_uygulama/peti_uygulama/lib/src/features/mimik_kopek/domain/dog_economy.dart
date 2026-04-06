// Mimik Köpek economy system — coins, levels, daily rewards.

/// Player economy state
class PlayerWallet {
  final int coins;
  final int level;
  final int xp;
  final DateTime? lastDailyReward;

  const PlayerWallet({
    this.coins = 100,
    this.level = 1,
    this.xp = 0,
    this.lastDailyReward,
  });

  PlayerWallet copyWith({
    int? coins,
    int? level,
    int? xp,
    DateTime? lastDailyReward,
  }) {
    return PlayerWallet(
      coins: coins ?? this.coins,
      level: level ?? this.level,
      xp: xp ?? this.xp,
      lastDailyReward: lastDailyReward ?? this.lastDailyReward,
    );
  }

  /// XP needed for next level
  int get xpForNextLevel => level * 100;

  /// Progress toward next level (0.0 to 1.0)
  double get levelProgress => (xp / xpForNextLevel).clamp(0.0, 1.0);

  /// Whether the daily reward can be claimed
  bool get canClaimDailyReward {
    if (lastDailyReward == null) return true;
    final now = DateTime.now();
    return now.difference(lastDailyReward!).inHours >= 24;
  }

  /// Daily reward amount (increases with level)
  int get dailyRewardAmount => 25 + level * 5;

  /// Add coins and XP, auto-level-up
  PlayerWallet addReward({int coins = 0, int xp = 0}) {
    var newXp = this.xp + xp;
    var newLevel = level;
    var newCoins = this.coins + coins;

    while (newXp >= newLevel * 100) {
      newXp -= newLevel * 100;
      newLevel++;
      newCoins += 50; // level-up bonus
    }

    return copyWith(
      coins: newCoins,
      level: newLevel,
      xp: newXp,
    );
  }

  /// Attempt to spend coins, returns null if insufficient
  PlayerWallet? spend(int amount) {
    if (coins < amount) return null;
    return copyWith(coins: coins - amount);
  }

  /// Claim daily reward
  PlayerWallet claimDaily() {
    if (!canClaimDailyReward) return this;
    return addReward(coins: dailyRewardAmount, xp: 15).copyWith(
      lastDailyReward: DateTime.now(),
    );
  }
}
