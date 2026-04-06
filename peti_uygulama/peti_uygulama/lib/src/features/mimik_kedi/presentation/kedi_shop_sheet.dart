// Mimik Kedi shop bottom sheet — buy outfits and food, claim daily reward.

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../domain/cat_outfit.dart';
import '../../shared/domain/food_item.dart';
import 'mimik_kedi_controller.dart';

class KediShopSheet extends ConsumerWidget {
  const KediShopSheet({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final catState = ref.watch(mimikKediProvider);
    final controller = ref.read(mimikKediProvider.notifier);
    final wallet = catState.wallet;

    return DefaultTabController(
      length: 2,
      child: Container(
        height: MediaQuery.of(context).size.height * 0.70,
        decoration: const BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
        ),
        child: Column(
          children: [
            // Handle
            Container(
              margin: const EdgeInsets.only(top: 12),
              width: 40,
              height: 4,
              decoration: BoxDecoration(
                color: Colors.grey.shade300,
                borderRadius: BorderRadius.circular(2),
              ),
            ),
            Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                children: [
                  const Text(
                    'Mağaza 🛍️',
                    style: TextStyle(
                      fontSize: 20,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(height: 12),
                  // Wallet row
                  Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      // Coins
                      Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 14, vertical: 6),
                        decoration: BoxDecoration(
                          color: const Color(0xFFFFF3E0),
                          borderRadius: BorderRadius.circular(20),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            const Text('🪙', style: TextStyle(fontSize: 16)),
                            const SizedBox(width: 6),
                            Text(
                              '${wallet.coins}',
                              style: const TextStyle(
                                fontSize: 16,
                                fontWeight: FontWeight.bold,
                                color: Color(0xFFE65100),
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(width: 12),
                      // Level
                      Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 14, vertical: 6),
                        decoration: BoxDecoration(
                          color: const Color(0xFFE8EAF6),
                          borderRadius: BorderRadius.circular(20),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            const Text('⭐', style: TextStyle(fontSize: 16)),
                            const SizedBox(width: 6),
                            Text(
                              'Lv.${wallet.level}',
                              style: const TextStyle(
                                fontSize: 16,
                                fontWeight: FontWeight.bold,
                                color: Color(0xFF283593),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  // Level progress
                  ClipRRect(
                    borderRadius: BorderRadius.circular(4),
                    child: LinearProgressIndicator(
                      value: wallet.levelProgress,
                      backgroundColor: Colors.grey.shade200,
                      valueColor: const AlwaysStoppedAnimation<Color>(
                          Color(0xFF7C4DFF)),
                      minHeight: 6,
                    ),
                  ),
                  Text(
                    '${wallet.xp} / ${wallet.xpForNextLevel} XP',
                    style: TextStyle(fontSize: 11, color: Colors.grey.shade600),
                  ),
                  const SizedBox(height: 10),
                  // Daily reward
                  SizedBox(
                    width: double.infinity,
                    child: ElevatedButton.icon(
                      onPressed: wallet.canClaimDailyReward
                          ? () => controller.claimDailyReward()
                          : null,
                      icon: const Text('🎁', style: TextStyle(fontSize: 18)),
                      label: Text(
                        wallet.canClaimDailyReward
                            ? 'Günlük Ödül: ${wallet.dailyRewardAmount} coin!'
                            : 'Yarın tekrar gel!',
                      ),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: const Color(0xFFE91E63),
                        foregroundColor: Colors.white,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                        padding: const EdgeInsets.symmetric(vertical: 10),
                      ),
                    ),
                  ),
                ],
              ),
            ),
            // Tab bar
            TabBar(
              labelColor: const Color(0xFFE91E63),
              unselectedLabelColor: Colors.grey,
              indicatorColor: const Color(0xFFE91E63),
              tabs: const [
                Tab(text: '👗 Kıyafetler'),
                Tab(text: '🍽️ Yiyecekler'),
              ],
            ),
            // Tab content
            Expanded(
              child: TabBarView(
                children: [
                  // ─── Outfits Tab ───
                  _buildOutfitsTab(catState, controller, wallet),
                  // ─── Food Tab ───
                  _buildFoodTab(catState, controller, wallet),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildOutfitsTab(
      MimikKediState catState, MimikKediController controller, dynamic wallet) {
    return ListView.builder(
      padding: const EdgeInsets.all(12),
      itemCount: CatOutfitCatalog.allItems.length,
      itemBuilder: (context, index) {
        final item = CatOutfitCatalog.allItems[index];
        final owned = catState.outfit.ownsItem(item.id);
        return Card(
          margin: const EdgeInsets.only(bottom: 8),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
          ),
          child: ListTile(
            leading: Container(
              width: 44,
              height: 44,
              decoration: BoxDecoration(
                color: owned
                    ? const Color(0xFFE8F5E9)
                    : const Color(0xFFFCE4EC),
                borderRadius: BorderRadius.circular(12),
              ),
              child: Center(
                child: Text(
                  item.category.icon,
                  style: const TextStyle(fontSize: 22),
                ),
              ),
            ),
            title: Text(
              item.name,
              style: const TextStyle(fontWeight: FontWeight.w600),
            ),
            subtitle: Text(item.category.displayName),
            trailing: owned
                ? const Chip(
                    label: Text('Sahip ✓',
                        style: TextStyle(fontSize: 11)),
                    backgroundColor: Color(0xFFE8F5E9),
                  )
                : ElevatedButton(
                    onPressed: () => controller.buyOutfit(item.id),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: wallet.coins >= item.price
                          ? const Color(0xFFE91E63)
                          : Colors.grey,
                      foregroundColor: Colors.white,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(10),
                      ),
                      padding: const EdgeInsets.symmetric(
                          horizontal: 12, vertical: 6),
                    ),
                    child: Text('🪙 ${item.price}'),
                  ),
          ),
        );
      },
    );
  }

  Widget _buildFoodTab(
      MimikKediState catState, MimikKediController controller, dynamic wallet) {
    final inventory = catState.foodInventory;
    final schedule = catState.feedingSchedule;

    return ListView.builder(
      padding: const EdgeInsets.all(12),
      itemCount: CatFoodCatalog.allItems.length,
      itemBuilder: (context, index) {
        final food = CatFoodCatalog.allItems[index];
        final count = inventory.countOf(food.id);
        final isLocked = food.requiredLevel > wallet.level;
        final isFav = schedule.isFavorite(food.id);

        return Opacity(
          opacity: isLocked ? 0.5 : 1.0,
          child: Card(
            margin: const EdgeInsets.only(bottom: 8),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(12),
              side: isFav
                  ? const BorderSide(color: Color(0xFFFFD54F), width: 2)
                  : BorderSide.none,
            ),
            child: ListTile(
              leading: Container(
                width: 44,
                height: 44,
                decoration: BoxDecoration(
                  color: const Color(0xFFFFF3E0),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Stack(
                  children: [
                    Center(
                      child: Text(food.emoji,
                          style: const TextStyle(fontSize: 22)),
                    ),
                    if (isFav)
                      const Positioned(
                        right: 0,
                        top: 0,
                        child: Text('❤️', style: TextStyle(fontSize: 10)),
                      ),
                  ],
                ),
              ),
              title: Text(
                food.name,
                style: const TextStyle(fontWeight: FontWeight.w600),
              ),
              subtitle: Text(
                isLocked
                    ? '🔒 Level ${food.requiredLevel} gerekli'
                    : '🍖${(food.hungerBoost * 100).toInt()}%  '
                        '😊${(food.happinessBoost * 100).toInt()}%'
                        '${food.energyBoost > 0 ? "  ⚡${(food.energyBoost * 100).toInt()}%" : ""}',
                style: TextStyle(fontSize: 11, color: Colors.grey.shade600),
              ),
              trailing: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  if (count > 0)
                    Padding(
                      padding: const EdgeInsets.only(right: 8),
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 8, vertical: 2),
                        decoration: BoxDecoration(
                          color: const Color(0xFFE8F5E9),
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: Text(
                          '📦$count',
                          style: const TextStyle(fontSize: 11),
                        ),
                      ),
                    ),
                  isLocked
                      ? const Icon(Icons.lock, color: Colors.grey, size: 20)
                      : ElevatedButton(
                          onPressed: () => controller.buyFood(food.id),
                          style: ElevatedButton.styleFrom(
                            backgroundColor: wallet.coins >= food.price
                                ? const Color(0xFFFFB74D)
                                : Colors.grey,
                            foregroundColor: Colors.white,
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(10),
                            ),
                            padding: const EdgeInsets.symmetric(
                                horizontal: 10, vertical: 6),
                          ),
                          child: Text('🪙 ${food.price}'),
                        ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }
}
