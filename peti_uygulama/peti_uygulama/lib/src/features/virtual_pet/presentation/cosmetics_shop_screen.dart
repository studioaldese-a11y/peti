import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../domain/cosmetic_item.dart';
import '../domain/user_wallet.dart';
import '../data/cosmetic_repository.dart';
import '../data/wallet_repository.dart';
import '../../auth/data/auth_repository.dart';

///Cosmetics shop screen for purchasing items
class CosmeticsShopScreen extends ConsumerStatefulWidget {
  const CosmeticsShopScreen({super.key});

 @override
  ConsumerState<CosmeticsShopScreen> createState() => _CosmeticsShopScreenState();
}

class _CosmeticsShopScreenState extends ConsumerState<CosmeticsShopScreen>
    with SingleTickerProviderStateMixin {
  late TabController _tabController;
  CurrencyType _selectedCurrency = CurrencyType.coins;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(
      length: CosmeticCategory.values.length,
      vsync: this,
    );
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final user = ref.watch(authStateChangesProvider).value;
    if (user == null) {
      return const Scaffold(
        body: Center(child: Text('Giriş yapınız')),
      );
    }

    final cosmeticRepo = ref.watch(cosmeticRepositoryProvider);
    final allCosmetics = cosmeticRepo.getAllCosmetics();
    
    final walletAsync = ref.watch(userWalletProvider);
    final ownedCosmeticsAsync = ref.watch(ownedCosmeticsProvider(user.uid));

    return Scaffold(
      appBar: AppBar(
        title: const Text('Kıyafet Mağazası'),
        bottom: TabBar(
          controller: _tabController,
          isScrollable: true,
          tabs: CosmeticCategory.values.map((category) {
            return Tab(
              text: category.displayName,
              icon: Text(category.emoji, style: const TextStyle(fontSize: 20)),
            );
          }).toList(),
        ),
      ),
      body: Column(
        children: [
          // Wallet and currency toggle
          _buildHeader(walletAsync),
          
          // Shop grid
          Expanded(
            child: TabBarView(
              controller: _tabController,
              children: CosmeticCategory.values.map((category) {
                final items = allCosmetics
                    .where((item) => item.category == category)
                    .toList();
                    
                return ownedCosmeticsAsync.when(
                  loading: () => const Center(child: CircularProgressIndicator()),
                  error: (e, s) => Center(child: Text('Hata: $e')),
                  data: (ownedIds) => _buildItemGrid(items, ownedIds, walletAsync, user.uid),
                );
              }).toList(),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildHeader(AsyncValue<UserWallet> walletAsync) {
    final coinBalance = walletAsync.maybeWhen(
      data: (wallet) => wallet.coinBalance,
      orElse: () => 0,
    );

    return Container(
      padding: const EdgeInsets.all(16),
      color: Colors.grey[100],
      child: Row(
        children: [
          // Coin balance
          Expanded(
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
              decoration: BoxDecoration(
                color: Colors.amber.shade100,
                borderRadius: BorderRadius.circular(25),
                border: Border.all(color: Colors.amber.shade700, width: 2),
              ),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  const Text('🪙', style: TextStyle(fontSize: 24)),
                  const SizedBox(width: 12),
                  Text(
                    '$coinBalance Coin',
                    style: TextStyle(
                      fontSize: 20,
                      fontWeight: FontWeight.bold,
                      color: Colors.amber.shade900,
                    ),
                  ),
                ],
              ),
            ),
          ),
          
          const SizedBox(width: 12),
          
          // Get coins button
          ElevatedButton.icon(
            onPressed: () {
              // TODO: Show ad or coin purchase dialog
            },
            icon: const Icon(Icons.add),
            label: const Text('Coin Al'),
            style: ElevatedButton.styleFrom(
              backgroundColor: Colors.green,
              foregroundColor: Colors.white,
              padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildItemGrid(
    List<CosmeticItem> items,
    List<String> ownedIds,
    AsyncValue<UserWallet> walletAsync,
    String userId,
  ) {
    if (items.isEmpty) {
      return const Center(
        child: Text('Bu kategoride henüz ürün yok'),
      );
    }

    return GridView.builder(
      padding: const EdgeInsets.all(16),
      gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount: 2,
        childAspectRatio: 0.75,
        crossAxisSpacing: 16,
        mainAxisSpacing: 16,
      ),
      itemCount: items.length,
      itemBuilder: (context, index) {
        final item = items[index];
        final isOwned = ownedIds.contains(item.id);
        
        return _buildItemCard(item, isOwned, walletAsync, userId);
      },
    );
  }

  Widget _buildItemCard(
    CosmeticItem item,
    bool isOwned,
    AsyncValue<UserWallet> walletAsync,
    String userId,
  ) {
    final canAffordCoins = walletAsync.maybeWhen(
      data: (wallet) => item.canPurchaseWithCoins && wallet.canAfford(item.coinPrice!),
      orElse: () => false,
    );

    return Card(
      elevation: 4,
      child: InkWell(
        onTap: () => _showItemDetails(item, isOwned, canAffordCoins, userId),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // Item image/icon
            Expanded(
              child: Container(
                color: item.isPremium ? Colors.purple.shade50 : Colors.grey[100],
                child: Center(
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Text(
                        item.category.emoji,
                        style: const TextStyle(fontSize: 60),
                      ),
                      if (item.isPremium)
                        const Icon(Icons.star, color: Colors.amber, size: 24),
                    ],
                  ),
                ),
              ),
            ),
            
            // Item info
            Padding(
              padding: const EdgeInsets.all(8.0),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    item.name,
                    style: const TextStyle(
                      fontWeight: FontWeight.bold,
                      fontSize: 14,
                    ),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                  const SizedBox(height: 4),
                  
                  if (isOwned)
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                      decoration: BoxDecoration(
                        color: Colors.green,
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: const Text(
                        'SAHİP',
                        style: TextStyle(
                          color: Colors.white,
                          fontSize: 10,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    )
                  else if (item.canPurchaseWithCoins)
                    Row(
                      children: [
                        const Text('🪙', style: TextStyle(fontSize: 14)),
                        const SizedBox(width: 4),
                        Text(
                          '${item.coinPrice}',
                          style: TextStyle(
                            fontSize: 14,
                            fontWeight: FontWeight.bold,
                            color: canAffordCoins ? Colors.green : Colors.red,
                          ),
                        ),
                      ],
                    )
                  else if (item.canPurchaseWithRealMoney)
                    Text(
                      '₺${item.realMoneyPrice!.toStringAsFixed(2)}',
                      style: const TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.bold,
                        color: Colors.blue,
                      ),
                    ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  void _showItemDetails(
    CosmeticItem item,
    bool isOwned,
    bool canAfford,
    String userId,
  ) {
    showModalBottomSheet(
      context: context,
      builder: (context) => Container(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              item.category.emoji,
              style: const TextStyle(fontSize: 80),
            ),
            const SizedBox(height: 16),
            Text(
              item.name,
              style: const TextStyle(fontSize: 24, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 8),
            Text(
              item.description,
              style: const TextStyle(fontSize: 16),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 24),
            
            if (isOwned)
              const Chip(
                label: Text('Sahipsin'),
                backgroundColor: Colors.green,
                labelStyle: TextStyle(color: Colors.white),
              )
            else ...[
              if (item.canPurchaseWithCoins)
                ElevatedButton.icon(
                  onPressed: canAfford
                      ? () => _purchaseWithCoins(item, userId)
                      : null,
                  icon: const Text('🪙', style: TextStyle(fontSize: 20)),
                  label: Text('${item.coinPrice} Coin ile Al'),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: Colors.amber,
                    foregroundColor: Colors.black,
                    padding: const EdgeInsets.symmetric(horizontal: 32, vertical: 16),
                  ),
                ),
              
              if (item.canPurchaseWithRealMoney)
                Padding(
                  padding: const EdgeInsets.only(top: 8),
                  child: ElevatedButton.icon(
                    onPressed: () => _purchaseWithMoney(item, userId),
                    icon: const Icon(Icons.payment),
                    label: Text('₺${item.realMoneyPrice!.toStringAsFixed(2)} ile Al'),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: Colors.blue,
                      foregroundColor: Colors.white,
                      padding: const EdgeInsets.symmetric(horizontal: 32, vertical: 16),
                    ),
                  ),
                ),
            ],
          ],
        ),
      ),
    );
  }

  Future<void> _purchaseWithCoins(CosmeticItem item, String userId) async {
    try {
      final walletRepo = ref.read(walletRepositoryProvider);
      final cosmeticRepo = ref.read(cosmeticRepositoryProvider);
      
      // Deduct coins
      final updatedWallet = await walletRepo.spendCoins(
        userId,
        item.coinPrice!,
        source: TransactionSource.cosmeticShop,
        description: '${item.name} satın alındı',
      );
      
      if (updatedWallet == null) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('Yetersiz coin!')),
          );
        }
        return;
      }
      
      // Unlock cosmetic
      await cosmeticRepo.unlockCosmetic(userId, item.id);
      
      if (mounted) {
        Navigator.pop(context);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('${item.name} satın alındı!')),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Hata: $e')),
        );
      }
    }
  }

  Future<void> _purchaseWithMoney(CosmeticItem item, String userId) async {
    // TODO: Implement IAP purchase
    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Gerçek para satın alma yakında eklenecek!')),
      );
    }
  }
}
