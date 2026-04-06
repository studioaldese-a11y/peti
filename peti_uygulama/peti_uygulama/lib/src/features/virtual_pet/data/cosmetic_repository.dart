import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../domain/cosmetic_item.dart';

class CosmeticRepository {
  final FirebaseFirestore _firestore;

  CosmeticRepository(this._firestore);

  /// Collection reference for user's owned cosmetics
  CollectionReference<Map<String, dynamic>> _ownedCosmeticsCollection(String userId) =>
      _firestore.collection('users').doc(userId).collection('ownedCosmetics');

  /// Get all available cosmetic items (from catalog)
  List<CosmeticItem> getAllCosmetics() {
    return _cosmeticCatalog;
  }

  /// Get cosmetics by category
  List<CosmeticItem> getCosmeticsByCategory(CosmeticCategory category) {
    return _cosmeticCatalog.where((item) => item.category == category).toList()
      ..sort((a, b) => a.sortOrder.compareTo(b.sortOrder));
  }

  /// Watch user's owned cosmetics
  Stream<List<String>> watchOwnedCosmetics(String userId) {
    return _ownedCosmeticsCollection(userId).snapshots().map((snapshot) {
      return snapshot.docs.map((doc) => doc.id).toList();
    });
  }

  /// Get user's owned cosmetics once
  Future<List<String>> getOwnedCosmetics(String userId) async {
    final snapshot = await _ownedCosmeticsCollection(userId).get();
    return snapshot.docs.map((doc) => doc.id).toList();
  }

  /// Check if user owns a cosmetic
  Future<bool> ownsCosmetic(String userId, String cosmeticId) async {
    final doc = await _ownedCosmeticsCollection(userId).doc(cosmeticId).get();
    return doc.exists;
  }

  /// Unlock cosmetic for user
  Future<void> unlockCosmetic(String userId, String cosmeticId) async {
    await _ownedCosmeticsCollection(userId).doc(cosmeticId).set({
      'unlockedAt': DateTime.now().toIso8601String(),
      'purchaseType': 'coins', // or 'iap', 'ad', etc.
    });
  }

  /// Initialize starter cosmetics for new user
  Future<void> initializeStarterCosmetics(String userId) async {
    final starterItems = _cosmeticCatalog.where((item) => item.isStarterItem);
    
    final batch = _firestore.batch();
    for (final item in starterItems) {
      final docRef = _ownedCosmeticsCollection(userId).doc(item.id);
      batch.set(docRef, {
        'unlockedAt': DateTime.now().toIso8601String(),
        'purchaseType': 'starter',
      });
    }
    await batch.commit();
  }
}

// Hardcoded cosmetic catalog
// In a real app, this could be fetched from a remote config or backend
final _cosmeticCatalog = <CosmeticItem>[
  // Starter items (free for all users)
  CosmeticItem(
    id: 'collar_basic',
    name: 'Basit Tasma',
    description: 'Klasik kırmızı tasma',
    category: CosmeticCategory.collar,
    primaryPurchaseType: PurchaseType.starter,
    isStarterItem: true,
    sortOrder: 0,
  ),

  // Hats
  CosmeticItem(
    id: 'hat_party',
    name: 'Parti Şapkası',
    description: 'Renkli parti şapkası',
    category: CosmeticCategory.hat,
    coinPrice: 100,
    primaryPurchaseType: PurchaseType.coins,
    sortOrder: 1,
  ),
  CosmeticItem(
    id: 'hat_wizard',
    name: 'Büyücü Şapkası',
    description: 'Gizemli büyücü şapkası',
    category: CosmeticCategory.hat,
    coinPrice: 250,
    primaryPurchaseType: PurchaseType.coins,
    sortOrder: 2,
  ),
  CosmeticItem(
    id: 'hat_crown',
    name: 'Altın Taç',
    description: 'Kraliyet tacı',
    category: CosmeticCategory.hat,
    coinPrice: 500,
    realMoneyPrice: 4.99,
    iapProductId: 'cosmetic_hat_crown',
    primaryPurchaseType: PurchaseType.iap,
    isPremium: true,
    sortOrder: 3,
  ),

  // Glasses
  CosmeticItem(
    id: 'glasses_cool',
    name: 'Havalı Gözlük',
    description: 'Siyah güneş gözlüğü',
    category: CosmeticCategory.glasses,
    coinPrice: 150,
    primaryPurchaseType: PurchaseType.coins,
    sortOrder: 4,
  ),
  CosmeticItem(
    id: 'glasses_nerd',
    name: 'İnek Gözlük',
    description: 'Kalın çerçeveli gözlük',
    category: CosmeticCategory.glasses,
    coinPrice: 120,
    primaryPurchaseType: PurchaseType.coins,
    sortOrder: 5,
  ),
  CosmeticItem(
    id: 'glasses_heart',
    name: 'Kalp Gözlük',
    description: 'Pembe kalp şeklinde gözlük',
    category: CosmeticCategory.glasses,
    coinPrice: 200,
    primaryPurchaseType: PurchaseType.coins,
    sortOrder: 6,
  ),

  // Bows
  CosmeticItem(
    id: 'bow_pink',
    name: 'Pembe Fiyonk',
    description: 'Sevimli pembe fiyonk',
    category: CosmeticCategory.bow,
    coinPrice: 80,
    primaryPurchaseType: PurchaseType.coins,
    sortOrder: 7,
  ),
  CosmeticItem(
    id: 'bow_rainbow',
    name: 'Gökkuşağı Fiyonk',
    description: 'Renkli gökkuşağı fiyonk',
    category: CosmeticCategory.bow,
    coinPrice: 180,
    primaryPurchaseType: PurchaseType.coins,
    sortOrder: 8,
  ),

  // Collars
  CosmeticItem(
    id: 'collar_studded',
    name: 'Zımbalı Tasma',
    description: 'Havalı zımbalı tasma',
    category: CosmeticCategory.collar,
    coinPrice: 150,
    primaryPurchaseType: PurchaseType.coins,
    sortOrder: 9,
  ),
  CosmeticItem(
    id: 'collar_diamond',
    name: 'Elmas Tasma',
    description: 'Lüks elmas süslemeli tasma',
    category: CosmeticCategory.collar,
    coinPrice: 600,
    realMoneyPrice: 6.99,
    iapProductId: 'cosmetic_collar_diamond',
    primaryPurchaseType: PurchaseType.iap,
    isPremium: true,
    sortOrder: 10,
  ),

  // Shirts
  CosmeticItem(
    id: 'shirt_superhero',
    name: 'Süper Kahraman Pelerini',
    description: 'Kırmızı süper kahraman pelerini',
    category: CosmeticCategory.shirt,
    coinPrice: 300,
    primaryPurchaseType: PurchaseType.coins,
    sortOrder: 11,
  ),
  CosmeticItem(
    id: 'shirt_tuxedo',
    name: 'Smokin',
    description: 'Şık siyah smokin',
    category: CosmeticCategory.shirt,
    coinPrice: 400,
    realMoneyPrice: 5.99,
    iapProductId: 'cosmetic_shirt_tuxedo',
    primaryPurchaseType: PurchaseType.iap,
    isPremium: true,
    sortOrder: 12,
  ),
  CosmeticItem(
    id: 'shirt_hoodie',
    name: 'Kapüşonlu Üst',
    description: 'Rahat kapüşonlu sweatshirt',
    category: CosmeticCategory.shirt,
    coinPrice: 250,
    primaryPurchaseType: PurchaseType.coins,
    sortOrder: 13,
  ),

  // Backgrounds
  CosmeticItem(
    id: 'bg_rainbow',
    name: 'Gökkuşağı Arka Plan',
    description: 'Renkli gökkuşağı arka planı',
    category: CosmeticCategory.background,
    coinPrice: 200,
    primaryPurchaseType: PurchaseType.coins,
    sortOrder: 14,
  ),
  CosmeticItem(
    id: 'bg_space',
    name: 'Uzay Arka Planı',
    description: 'Yıldızlı uzay arka planı',
    category: CosmeticCategory.background,
    coinPrice: 350,
    primaryPurchaseType: PurchaseType.coins,
    sortOrder: 15,
  ),
  CosmeticItem(
    id: 'bg_beach',
    name: 'Plaj Arka Planı',
    description: 'Güneşli plaj arka planı',
    category: CosmeticCategory.background,
    coinPrice: 300,
    realMoneyPrice: 3.99,
    iapProductId: 'cosmetic_bg_beach',
    primaryPurchaseType: PurchaseType.coins,
    sortOrder: 16,
  ),

  // Special items
  CosmeticItem(
    id: 'special_wings',
    name: 'Melek Kanatları',
    description: 'Parlayan melek kanatları',
    category: CosmeticCategory.special,
    coinPrice: 800,
    realMoneyPrice: 9.99,
    iapProductId: 'cosmetic_special_wings',
    primaryPurchaseType: PurchaseType.iap,
    isPremium: true,
    sortOrder: 17,
  ),
  CosmeticItem(
    id: 'special_unicorn_horn',
    name: 'Unicorn Boynuzu',
    description: 'Sihirli unicorn boynuzu',
    category: CosmeticCategory.special,
    coinPrice: 700,
    realMoneyPrice: 7.99,
    iapProductId: 'cosmetic_special_unicorn',
    primaryPurchaseType: PurchaseType.iap,
    isPremium: true,
    sortOrder: 18,
  ),
];

// Providers
final cosmeticRepositoryProvider = Provider<CosmeticRepository>((ref) {
  return CosmeticRepository(FirebaseFirestore.instance);
});

final ownedCosmeticsProvider = StreamProvider.family<List<String>, String>((ref, userId) {
  final repository = ref.watch(cosmeticRepositoryProvider);
  return repository.watchOwnedCosmetics(userId);
});
