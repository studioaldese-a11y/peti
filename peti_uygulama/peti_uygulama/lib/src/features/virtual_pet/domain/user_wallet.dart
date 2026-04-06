/// User wallet for managing in-game currency (coins)

enum TransactionType {
  earn,
  spend,
  purchase,
  reward;

  String get displayName {
    switch (this) {
      case TransactionType.earn:
        return 'Kazanıldı';
      case TransactionType.spend:
        return 'Harcandı';
      case TransactionType.purchase:
        return 'Satın Alındı';
      case TransactionType.reward:
        return 'Ödül';
    }
  }
}

enum TransactionSource {
  dailyTask,
  rewardedAd,
  purchase,
  cosmeticShop,
  system;

  String get displayName {
    switch (this) {
      case TransactionSource.dailyTask:
        return 'Günlük Görev';
      case TransactionSource.rewardedAd:
        return 'Reklam İzleme';
      case TransactionSource.purchase:
        return 'Satın Alma';
      case TransactionSource.cosmeticShop:
        return 'Kıyafet Mağazası';
      case TransactionSource.system:
        return 'Sistem';
    }
  }
}

class WalletTransaction {
  final String id;
  final TransactionType type;
  final TransactionSource source;
  final int amount;
  final DateTime timestamp;
  final String? description;

  const WalletTransaction({
    required this.id,
    required this.type,
    required this.source,
    required this.amount,
    required this.timestamp,
    this.description,
  });

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'type': type.name,
      'source': source.name,
      'amount': amount,
      'timestamp': timestamp.toIso8601String(),
      'description': description,
    };
  }

  factory WalletTransaction.fromMap(Map<String, dynamic> map) {
    return WalletTransaction(
      id: map['id']?.toString() ?? '',
      type: TransactionType.values.firstWhere(
        (e) => e.name == map['type']?.toString(),
        orElse: () => TransactionType.earn,
      ),
      source: TransactionSource.values.firstWhere(
        (e) => e.name == map['source']?.toString(),
        orElse: () => TransactionSource.system,
      ),
      amount: map['amount'] as int? ?? 0,
      timestamp: DateTime.tryParse(map['timestamp']?.toString() ?? '') ?? DateTime.now(),
      description: map['description']?.toString(),
    );
  }
}

class UserWallet {
  final String userId;
  final int coinBalance;
  final DateTime lastUpdated;
  final List<WalletTransaction> recentTransactions;

  const UserWallet({
    required this.userId,
    required this.coinBalance,
    required this.lastUpdated,
    this.recentTransactions = const [],
  });

  Map<String, dynamic> toMap() {
    return {
      'userId': userId,
      'coinBalance': coinBalance,
      'lastUpdated': lastUpdated.toIso8601String(),
      'recentTransactions': recentTransactions.map((t) => t.toMap()).toList(),
    };
  }

  factory UserWallet.fromMap(Map<String, dynamic> map) {
    return UserWallet(
      userId: map['userId']?.toString() ?? '',
      coinBalance: map['coinBalance'] as int? ?? 0,
      lastUpdated: DateTime.tryParse(map['lastUpdated']?.toString() ?? '') ?? DateTime.now(),
      recentTransactions: (map['recentTransactions'] as List<dynamic>?)
              ?.map((t) => WalletTransaction.fromMap(t as Map<String, dynamic>))
              .toList() ??
          [],
    );
  }

  UserWallet copyWith({
    String? userId,
    int? coinBalance,
    DateTime? lastUpdated,
    List<WalletTransaction>? recentTransactions,
  }) {
    return UserWallet(
      userId: userId ?? this.userId,
      coinBalance: coinBalance ?? this.coinBalance,
      lastUpdated: lastUpdated ?? this.lastUpdated,
      recentTransactions: recentTransactions ?? this.recentTransactions,
    );
  }

  /// Add coins to wallet
  UserWallet addCoins(
    int amount, {
    required TransactionSource source,
    String? description,
  }) {
    if (amount <= 0) return this;

    final transaction = WalletTransaction(
      id: DateTime.now().millisecondsSinceEpoch.toString(),
      type: TransactionType.earn,
      source: source,
      amount: amount,
      timestamp: DateTime.now(),
      description: description,
    );

    final updatedTransactions = [transaction, ...recentTransactions].take(20).toList();

    return copyWith(
      coinBalance: coinBalance + amount,
      lastUpdated: DateTime.now(),
      recentTransactions: updatedTransactions,
    );
  }

  /// Deduct coins from wallet
  /// Returns null if insufficient balance
  UserWallet? spendCoins(
    int amount, {
    required TransactionSource source,
    String? description,
  }) {
    if (amount <= 0) return this;
    if (coinBalance < amount) return null; // Insufficient balance

    final transaction = WalletTransaction(
      id: DateTime.now().millisecondsSinceEpoch.toString(),
      type: TransactionType.spend,
      source: source,
      amount: amount,
      timestamp: DateTime.now(),
      description: description,
    );

    final updatedTransactions = [transaction, ...recentTransactions].take(20).toList();

    return copyWith(
      coinBalance: coinBalance - amount,
      lastUpdated: DateTime.now(),
      recentTransactions: updatedTransactions,
    );
  }

  /// Check if user can afford an amount
  bool canAfford(int amount) => coinBalance >= amount;

  /// Create initial wallet for new user
  factory UserWallet.initial(String userId, {int starterCoins = 500}) {
    return UserWallet(
      userId: userId,
      coinBalance: starterCoins,
      lastUpdated: DateTime.now(),
      recentTransactions: starterCoins > 0
          ? [
              WalletTransaction(
                id: DateTime.now().millisecondsSinceEpoch.toString(),
                type: TransactionType.reward,
                source: TransactionSource.system,
                amount: starterCoins,
                timestamp: DateTime.now(),
                description: 'Hoş geldin bonusu!',
              ),
            ]
          : [],
    );
  }
}
