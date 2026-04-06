import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../domain/user_wallet.dart';
import '../../auth/data/auth_repository.dart';

class WalletRepository {
  final FirebaseFirestore _firestore;

  WalletRepository(this._firestore);

  /// Get wallet collection reference for user
  DocumentReference<Map<String, dynamic>> _walletDoc(String userId) =>
      _firestore.collection('users').doc(userId).collection('game').doc('wallet');

  /// Watch user's wallet
  Stream<UserWallet> watchWallet(String userId) {
    return _walletDoc(userId).snapshots().map((snapshot) {
      if (!snapshot.exists || snapshot.data() == null) {
        // Return initial wallet if doesn't exist
        return UserWallet.initial(userId);
      }
      return UserWallet.fromMap(snapshot.data()!);
    });
  }

  /// Get wallet once
  Future<UserWallet> getWallet(String userId) async {
    final snapshot = await _walletDoc(userId).get();
    if (!snapshot.exists || snapshot.data() == null) {
      // Create and return initial wallet
      final initialWallet = UserWallet.initial(userId);
      await _walletDoc(userId).set(initialWallet.toMap());
      return initialWallet;
    }
    return UserWallet.fromMap(snapshot.data()!);
  }

  /// Add coins to wallet
  Future<UserWallet> addCoins(
    String userId,
    int amount, {
    required TransactionSource source,
    String? description,
  }) async {
    final currentWallet = await getWallet(userId);
    final updatedWallet = currentWallet.addCoins(
      amount,
      source: source,
      description: description,
    );
    await _walletDoc(userId).set(updatedWallet.toMap());
    return updatedWallet;
  }

  /// Spend coins from wallet
  /// Returns null if insufficient balance
  Future<UserWallet?> spendCoins(
    String userId,
    int amount, {
    required TransactionSource source,
    String? description,
  }) async {
    final currentWallet = await getWallet(userId);
    final updatedWallet = currentWallet.spendCoins(
      amount,
      source: source,
      description: description,
    );
    
    if (updatedWallet == null) {
      return null; // Insufficient balance
    }
    
    await _walletDoc(userId).set(updatedWallet.toMap());
    return updatedWallet;
  }

  /// Check if user can afford amount
  Future<bool> canAfford(String userId, int amount) async {
    final wallet = await getWallet(userId);
    return wallet.canAfford(amount);
  }

  /// Get coin balance
  Future<int> getBalance(String userId) async {
    final wallet = await getWallet(userId);
    return wallet.coinBalance;
  }

  /// Initialize wallet for new user
  Future<void> initializeWallet(String userId, {int starterCoins = 500}) async {
    final wallet = UserWallet.initial(userId, starterCoins: starterCoins);
    await _walletDoc(userId).set(wallet.toMap());
  }
}

// Providers
final walletRepositoryProvider = Provider<WalletRepository>((ref) {
  return WalletRepository(FirebaseFirestore.instance);
});

final userWalletProvider = StreamProvider<UserWallet>((ref) {
  final user = ref.watch(authStateChangesProvider).value;
  if (user == null) {
    throw Exception('User not authenticated');
  }
  final repository = ref.watch(walletRepositoryProvider);
  return repository.watchWallet(user.uid);
});
