// Mimik Kedi wardrobe bottom sheet — view and equip owned outfits.

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../domain/cat_outfit.dart';
import 'mimik_kedi_controller.dart';

class KediWardrobeSheet extends ConsumerWidget {
  const KediWardrobeSheet({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final catState = ref.watch(mimikKediProvider);
    final controller = ref.read(mimikKediProvider.notifier);

    return DefaultTabController(
      length: CatOutfitCategory.values.length,
      child: Container(
        height: MediaQuery.of(context).size.height * 0.55,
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
            const Padding(
              padding: EdgeInsets.all(16),
              child: Text(
                'Gardırop 🎀',
                style: TextStyle(
                  fontSize: 20,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ),
            // Category tabs
            TabBar(
              labelColor: const Color(0xFFE91E63),
              unselectedLabelColor: Colors.grey,
              indicatorColor: const Color(0xFFE91E63),
              tabs: CatOutfitCategory.values.map((cat) {
                return Tab(text: '${cat.icon} ${cat.displayName}');
              }).toList(),
            ),
            // Item grid
            Expanded(
              child: TabBarView(
                children: CatOutfitCategory.values.map((category) {
                  final items = CatOutfitCatalog.byCategory(category);
                  final equippedId = catState.outfit.equippedId(category);
                  return GridView.builder(
                    padding: const EdgeInsets.all(16),
                    gridDelegate:
                        const SliverGridDelegateWithFixedCrossAxisCount(
                      crossAxisCount: 3,
                      mainAxisSpacing: 12,
                      crossAxisSpacing: 12,
                      childAspectRatio: 0.85,
                    ),
                    itemCount: items.length,
                    itemBuilder: (context, index) {
                      final item = items[index];
                      final owned = catState.outfit.ownsItem(item.id);
                      final equipped = equippedId == item.id;
                      return _ItemCard(
                        item: item,
                        owned: owned,
                        equipped: equipped,
                        onTap: () {
                          if (!owned) return;
                          if (equipped) {
                            controller.unequipOutfit(item.category);
                          } else {
                            controller.equipOutfit(item.id, item.category);
                          }
                        },
                      );
                    },
                  );
                }).toList(),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _ItemCard extends StatelessWidget {
  final CatOutfitItem item;
  final bool owned;
  final bool equipped;
  final VoidCallback onTap;

  const _ItemCard({
    required this.item,
    required this.owned,
    required this.equipped,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        decoration: BoxDecoration(
          color: equipped
              ? const Color(0xFFFCE4EC)
              : owned
                  ? Colors.white
                  : Colors.grey.shade100,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(
            color: equipped
                ? const Color(0xFFE91E63)
                : owned
                    ? Colors.grey.shade300
                    : Colors.grey.shade200,
            width: equipped ? 2.5 : 1,
          ),
          boxShadow: equipped
              ? [
                  BoxShadow(
                    color: const Color(0xFFE91E63).withValues(alpha: 0.2),
                    blurRadius: 8,
                    offset: const Offset(0, 2),
                  ),
                ]
              : null,
        ),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              _iconForItem(item.id),
              size: 32,
              color: owned ? const Color(0xFFE91E63) : Colors.grey,
            ),
            const SizedBox(height: 6),
            Text(
              item.name,
              style: TextStyle(
                fontSize: 11,
                fontWeight: equipped ? FontWeight.bold : FontWeight.w500,
                color: owned ? Colors.black87 : Colors.grey,
              ),
              textAlign: TextAlign.center,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
            if (equipped)
              const Padding(
                padding: EdgeInsets.only(top: 2),
                child: Text(
                  'Giyili ✓',
                  style: TextStyle(
                    fontSize: 9,
                    color: Color(0xFFE91E63),
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            if (!owned)
              Padding(
                padding: const EdgeInsets.only(top: 2),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Icon(Icons.lock_outline, size: 10, color: Colors.grey),
                    const SizedBox(width: 2),
                    Text(
                      '${item.price}',
                      style: const TextStyle(fontSize: 9, color: Colors.grey),
                    ),
                  ],
                ),
              ),
          ],
        ),
      ),
    );
  }

  IconData _iconForItem(String id) {
    if (id.contains('bow')) return Icons.card_giftcard;
    if (id.contains('tiara')) return Icons.auto_awesome;
    if (id.contains('beret')) return Icons.landscape;
    if (id.contains('witch')) return Icons.nights_stay;
    if (id.contains('flower')) return Icons.local_florist;
    if (id.contains('round')) return Icons.circle_outlined;
    if (id.contains('cat_eye')) return Icons.visibility;
    if (id.contains('star')) return Icons.star;
    if (id.contains('heart')) return Icons.favorite;
    if (id.contains('monocle')) return Icons.search;
    if (id.contains('princess')) return Icons.castle;
    if (id.contains('wizard')) return Icons.auto_fix_high;
    if (id.contains('sailor')) return Icons.sailing;
    if (id.contains('detective')) return Icons.policy;
    if (id.contains('fairy')) return Icons.flutter_dash;
    return Icons.checkroom;
  }
}
