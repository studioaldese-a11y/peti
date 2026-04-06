// Kedi feed selection bottom sheet — pick a food to feed the cat.

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../shared/domain/food_item.dart';
import '../../shared/domain/feeding_schedule.dart';
import 'mimik_kedi_controller.dart';

class KediFeedSheet extends ConsumerWidget {
  /// Called with the chosen food item so the screen can play animation.
  final void Function(FoodItem food)? onFoodSelected;

  const KediFeedSheet({super.key, this.onFoodSelected});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final catState = ref.watch(mimikKediProvider);
    final controller = ref.read(mimikKediProvider.notifier);
    final inventory = catState.foodInventory;
    final schedule = catState.feedingSchedule;
    final wallet = catState.wallet;
    final mealType = FeedingSchedule.currentMealType();

    return Container(
      height: MediaQuery.of(context).size.height * 0.6,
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
          const SizedBox(height: 12),
          const Text(
            'Besle 🍽️',
            style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 8),

          // Meal time indicator
          _buildMealIndicator(mealType, schedule),
          const SizedBox(height: 6),

          // Streak info
          if (schedule.streak > 0)
            Container(
              margin: const EdgeInsets.symmetric(horizontal: 24),
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
              decoration: BoxDecoration(
                color: const Color(0xFFFFF8E1),
                borderRadius: BorderRadius.circular(12),
              ),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Text('🔥', style: TextStyle(fontSize: 16)),
                  const SizedBox(width: 6),
                  Text(
                    '${schedule.streak} gün seri! Sonraki hedef: ${schedule.nextMilestone} gün',
                    style: const TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                      color: Color(0xFFE65100),
                    ),
                  ),
                ],
              ),
            ),
          const SizedBox(height: 8),

          // No food hint
          if (inventory.totalCount == 0)
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 16),
              child: Column(
                children: [
                  const Text(
                    '🛒',
                    style: TextStyle(fontSize: 48),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    'Yiyecek yok! Mağazadan satın alabilirsin.',
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      fontSize: 14,
                      color: Colors.grey.shade600,
                    ),
                  ),
                ],
              ),
            ),

          const Divider(height: 1),

          // Food list
          Expanded(
            child: ListView.builder(
              padding: const EdgeInsets.all(12),
              itemCount: CatFoodCatalog.allItems.length,
              itemBuilder: (context, index) {
                final food = CatFoodCatalog.allItems[index];
                final count = inventory.countOf(food.id);
                final canUse = count > 0;
                final isFav = schedule.isFavorite(food.id);
                final isLocked = food.requiredLevel > wallet.level;
                final multiplier = schedule.totalMultiplier(food.id);

                return Opacity(
                  opacity: isLocked ? 0.5 : 1.0,
                  child: Card(
                    margin: const EdgeInsets.only(bottom: 8),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                      side: isFav
                          ? const BorderSide(
                              color: Color(0xFFFFD54F), width: 2)
                          : BorderSide.none,
                    ),
                    child: ListTile(
                      leading: Container(
                        width: 48,
                        height: 48,
                        decoration: BoxDecoration(
                          color: canUse
                              ? const Color(0xFFFFF3E0)
                              : Colors.grey.shade100,
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: Stack(
                          children: [
                            Center(
                              child: Text(food.emoji,
                                  style: const TextStyle(fontSize: 24)),
                            ),
                            if (isFav)
                              const Positioned(
                                right: 0,
                                top: 0,
                                child: Text('❤️',
                                    style: TextStyle(fontSize: 12)),
                              ),
                          ],
                        ),
                      ),
                      title: Row(
                        children: [
                          Expanded(
                            child: Text(
                              food.name,
                              style:
                                  const TextStyle(fontWeight: FontWeight.w600),
                            ),
                          ),
                          if (multiplier > 1.0)
                            Container(
                              padding: const EdgeInsets.symmetric(
                                  horizontal: 6, vertical: 2),
                              decoration: BoxDecoration(
                                color: const Color(0xFFE8F5E9),
                                borderRadius: BorderRadius.circular(8),
                              ),
                              child: Text(
                                'x${multiplier.toStringAsFixed(1)}',
                                style: const TextStyle(
                                  fontSize: 10,
                                  fontWeight: FontWeight.bold,
                                  color: Color(0xFF2E7D32),
                                ),
                              ),
                            ),
                        ],
                      ),
                      subtitle: Text(
                        isLocked
                            ? '🔒 Level ${food.requiredLevel} gerekli'
                            : '🍖${(food.hungerBoost * 100).toInt()}%  '
                                '😊${(food.happinessBoost * 100).toInt()}%'
                                '${food.energyBoost > 0 ? "  ⚡${(food.energyBoost * 100).toInt()}%" : ""}',
                        style: TextStyle(
                          fontSize: 11,
                          color: Colors.grey.shade600,
                        ),
                      ),
                      trailing: isLocked
                          ? const Icon(Icons.lock, color: Colors.grey)
                          : canUse
                              ? _feedButton(
                                  count, controller, food, context)
                              : Text(
                                  'Stok: 0',
                                  style: TextStyle(
                                    fontSize: 12,
                                    color: Colors.grey.shade400,
                                  ),
                                ),
                    ),
                  ),
                );
              },
            ),
          ),
        ],
      ),
    );
  }

  Widget _feedButton(
      int count, MimikKediController controller, FoodItem food, BuildContext context) {
    return ElevatedButton(
      onPressed: () {
        final success = controller.feedCatWithItem(food);
        if (success) {
          Navigator.of(context).pop();
          onFoodSelected?.call(food);
        }
      },
      style: ElevatedButton.styleFrom(
        backgroundColor: const Color(0xFFFFB74D),
        foregroundColor: Colors.white,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
      ),
      child: Text('Yedir ($count)'),
    );
  }

  Widget _buildMealIndicator(MealType? meal, FeedingSchedule schedule) {
    if (meal == null) {
      return Container(
        margin: const EdgeInsets.symmetric(horizontal: 24),
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
        decoration: BoxDecoration(
          color: Colors.grey.shade100,
          borderRadius: BorderRadius.circular(12),
        ),
        child: const Row(
          mainAxisSize: MainAxisSize.min,
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Text('⏰', style: TextStyle(fontSize: 16)),
            SizedBox(width: 8),
            Text(
              'Öğün saati değil — normal besleme',
              style: TextStyle(fontSize: 12, color: Colors.grey),
            ),
          ],
        ),
      );
    }

    final fedAlready = schedule.currentMealFedToday;
    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 24),
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
      decoration: BoxDecoration(
        color: fedAlready ? const Color(0xFFE8F5E9) : const Color(0xFFFFF3E0),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Text(meal.emoji, style: const TextStyle(fontSize: 16)),
          const SizedBox(width: 8),
          Text(
            fedAlready
                ? '${meal.displayName} yapıldı ✓'
                : '${meal.displayName} zamanı! (x1.5 bonus)',
            style: TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w600,
              color: fedAlready
                  ? const Color(0xFF2E7D32)
                  : const Color(0xFFE65100),
            ),
          ),
        ],
      ),
    );
  }
}
