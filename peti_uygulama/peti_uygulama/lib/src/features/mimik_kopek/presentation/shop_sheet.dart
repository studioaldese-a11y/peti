import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../domain/dog_outfit.dart';
import '../../shared/domain/food_item.dart';
import 'mimik_kopek_controller.dart';

/// Bottom sheet for the shop — buy outfits and food, claim daily reward.
class ShopSheet extends ConsumerWidget {
  const ShopSheet({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final s = ref.watch(mimikKopekProvider);
    final c = ref.read(mimikKopekProvider.notifier);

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
            // Drag handle
            Container(
              margin: const EdgeInsets.only(top: 10),
              width: 40, height: 4,
              decoration: BoxDecoration(
                color: Colors.grey.shade300,
                borderRadius: BorderRadius.circular(2),
              ),
            ),

            // Header
            Padding(
              padding: const EdgeInsets.all(16),
              child: Row(
                children: [
                  const Text('🛒 Mağaza',
                    style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
                  const Spacer(),
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                    decoration: BoxDecoration(
                      color: Colors.amber.shade50,
                      borderRadius: BorderRadius.circular(20),
                      border: Border.all(color: Colors.amber.shade200),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const Text('🪙', style: TextStyle(fontSize: 16)),
                        const SizedBox(width: 4),
                        Text('${s.wallet.coins}',
                          style: const TextStyle(fontSize: 15, fontWeight: FontWeight.bold)),
                      ],
                    ),
                  ),
                ],
              ),
            ),

            // Daily reward
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: GestureDetector(
                onTap: s.wallet.canClaimDailyReward
                    ? () => c.claimDailyReward()
                    : null,
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 300),
                  padding: const EdgeInsets.all(14),
                  decoration: BoxDecoration(
                    gradient: s.wallet.canClaimDailyReward
                        ? const LinearGradient(
                            colors: [Color(0xFFFFD54F), Color(0xFFFF8F00)])
                        : null,
                    color: s.wallet.canClaimDailyReward ? null : Colors.grey.shade200,
                    borderRadius: BorderRadius.circular(14),
                    boxShadow: s.wallet.canClaimDailyReward ? [BoxShadow(
                      color: Colors.amber.withValues(alpha: 0.3),
                      blurRadius: 10,
                    )] : null,
                  ),
                  child: Row(
                    children: [
                      const Text('🎁', style: TextStyle(fontSize: 28)),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              s.wallet.canClaimDailyReward
                                  ? 'Günlük Ödül Hazır!'
                                  : 'Günlük ödül alındı',
                              style: TextStyle(
                                fontWeight: FontWeight.bold,
                                color: s.wallet.canClaimDailyReward
                                    ? Colors.brown.shade800
                                    : Colors.grey,
                              ),
                            ),
                            Text(
                              '+${s.wallet.dailyRewardAmount} 🪙',
                              style: TextStyle(
                                fontSize: 12,
                                color: s.wallet.canClaimDailyReward
                                    ? Colors.brown.shade600
                                    : Colors.grey,
                              ),
                            ),
                          ],
                        ),
                      ),
                      if (s.wallet.canClaimDailyReward)
                        const Icon(Icons.arrow_forward_ios_rounded,
                          size: 16, color: Colors.brown),
                    ],
                  ),
                ),
              ),
            ),

            const SizedBox(height: 8),

            // Level progress
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: Row(
                children: [
                  Text('Seviye ${s.wallet.level}',
                    style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600)),
                  const SizedBox(width: 8),
                  Expanded(
                    child: ClipRRect(
                      borderRadius: BorderRadius.circular(4),
                      child: LinearProgressIndicator(
                        value: s.wallet.levelProgress,
                        minHeight: 6,
                        backgroundColor: Colors.grey.shade200,
                        valueColor: const AlwaysStoppedAnimation(Color(0xFF7C4DFF)),
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Text('${s.wallet.xp}/${s.wallet.xpForNextLevel} XP',
                    style: TextStyle(fontSize: 11, color: Colors.grey.shade600)),
                ],
              ),
            ),

            const SizedBox(height: 8),

            // Tab bar
            TabBar(
              labelColor: const Color(0xFF7C4DFF),
              unselectedLabelColor: Colors.grey,
              indicatorColor: const Color(0xFF7C4DFF),
              tabs: const [
                Tab(text: '👗 Kıyafetler'),
                Tab(text: '🍽️ Yiyecekler'),
              ],
            ),

            // Tab content
            Expanded(
              child: TabBarView(
                children: [
                  _buildOutfitsTab(s, c),
                  _buildFoodTab(s, c),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildOutfitsTab(MimikKopekState s, MimikKopekController c) {
    return ListView.builder(
      padding: const EdgeInsets.all(12),
      itemCount: OutfitCatalog.allItems.length,
      itemBuilder: (ctx, i) {
        final item = OutfitCatalog.allItems[i];
        final owned = s.outfit.ownsItem(item.id);
        return Card(
          margin: const EdgeInsets.only(bottom: 8),
          shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(12)),
          child: ListTile(
            leading: Text(item.category.icon,
              style: const TextStyle(fontSize: 24)),
            title: Text(item.name,
              style: const TextStyle(fontWeight: FontWeight.w600)),
            subtitle: Text(item.category.displayName,
              style: TextStyle(fontSize: 12, color: Colors.grey.shade600)),
            trailing: owned
                ? Container(
                    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                    decoration: BoxDecoration(
                      color: Colors.green.shade50,
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: const Text('✓ Sahip',
                      style: TextStyle(fontSize: 12, color: Colors.green,
                        fontWeight: FontWeight.bold)),
                  )
                : FilledButton.tonal(
                    onPressed: s.wallet.coins >= item.price
                        ? () => c.buyItem(item)
                        : null,
                    style: FilledButton.styleFrom(
                      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                    ),
                    child: Text('${item.price} 🪙',
                      style: const TextStyle(fontSize: 12)),
                  ),
          ),
        );
      },
    );
  }

  Widget _buildFoodTab(MimikKopekState s, MimikKopekController c) {
    final inventory = s.foodInventory;
    final schedule = s.feedingSchedule;
    return ListView.builder(
      padding: const EdgeInsets.all(12),
      itemCount: DogFoodCatalog.allItems.length,
      itemBuilder: (context, index) {
        final food = DogFoodCatalog.allItems[index];
        final count = inventory.countOf(food.id);
        final isLocked = food.requiredLevel > s.wallet.level;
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
                width: 44, height: 44,
                decoration: BoxDecoration(
                  color: const Color(0xFFFFF3E0),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Stack(
                  children: [
                    Center(child: Text(food.emoji,
                        style: const TextStyle(fontSize: 22))),
                    if (isFav)
                      const Positioned(right: 0, top: 0,
                        child: Text('❤️', style: TextStyle(fontSize: 10))),
                  ],
                ),
              ),
              title: Text(food.name,
                  style: const TextStyle(fontWeight: FontWeight.w600)),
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
                        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                        decoration: BoxDecoration(
                          color: const Color(0xFFE8F5E9),
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: Text('📦$count', style: const TextStyle(fontSize: 11)),
                      ),
                    ),
                  isLocked
                      ? const Icon(Icons.lock, color: Colors.grey, size: 20)
                      : FilledButton.tonal(
                          onPressed: s.wallet.coins >= food.price
                              ? () => c.buyFood(food.id)
                              : null,
                          style: FilledButton.styleFrom(
                            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                          ),
                          child: Text('${food.price} 🪙',
                              style: const TextStyle(fontSize: 12)),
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
