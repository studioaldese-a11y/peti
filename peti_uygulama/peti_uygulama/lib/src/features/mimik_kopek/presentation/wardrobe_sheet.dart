import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../domain/dog_outfit.dart';
import 'mimik_kopek_controller.dart';

/// Bottom sheet for wardrobe — browse and equip owned outfits.
class WardrobeSheet extends ConsumerStatefulWidget {
  const WardrobeSheet({super.key});

  @override
  ConsumerState<WardrobeSheet> createState() => _WardrobeSheetState();
}

class _WardrobeSheetState extends ConsumerState<WardrobeSheet>
    with SingleTickerProviderStateMixin {
  late TabController _tabController;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: OutfitCategory.values.length, vsync: this);
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final s = ref.watch(mimikKopekProvider);
    final c = ref.read(mimikKopekProvider.notifier);

    return Container(
      height: MediaQuery.of(context).size.height * 0.55,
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

          // Title
          const Padding(
            padding: EdgeInsets.all(12),
            child: Text('👕 Gardırop',
              style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
          ),

          // Tabs
          TabBar(
            controller: _tabController,
            labelColor: Colors.deepPurple,
            unselectedLabelColor: Colors.grey,
            indicatorColor: Colors.deepPurple,
            tabs: OutfitCategory.values.map((cat) => Tab(
              text: '${cat.icon} ${cat.displayName}',
            )).toList(),
          ),

          // Items
          Expanded(
            child: TabBarView(
              controller: _tabController,
              children: OutfitCategory.values.map((cat) {
                final items = OutfitCatalog.byCategory(cat);
                final equippedId = s.outfit.equippedId(cat);

                return GridView.builder(
                  padding: const EdgeInsets.all(16),
                  gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                    crossAxisCount: 3,
                    mainAxisSpacing: 12,
                    crossAxisSpacing: 12,
                    childAspectRatio: 0.8,
                  ),
                  itemCount: items.length,
                  itemBuilder: (ctx, i) {
                    final item = items[i];
                    final owned = s.outfit.ownsItem(item.id);
                    final equipped = equippedId == item.id;

                    return GestureDetector(
                      onTap: () {
                        if (!owned) return;
                        if (equipped) {
                          c.unequipSlot(cat);
                        } else {
                          c.equipItem(item);
                        }
                      },
                      child: AnimatedContainer(
                        duration: const Duration(milliseconds: 200),
                        decoration: BoxDecoration(
                          color: equipped
                              ? Colors.deepPurple.withValues(alpha: 0.1)
                              : owned
                                  ? Colors.white
                                  : Colors.grey.shade100,
                          borderRadius: BorderRadius.circular(14),
                          border: Border.all(
                            color: equipped
                                ? Colors.deepPurple
                                : owned
                                    ? Colors.grey.shade300
                                    : Colors.grey.shade200,
                            width: equipped ? 2.5 : 1,
                          ),
                          boxShadow: equipped ? [BoxShadow(
                            color: Colors.deepPurple.withValues(alpha: 0.15),
                            blurRadius: 8,
                          )] : null,
                        ),
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Text(cat.icon, style: const TextStyle(fontSize: 28)),
                            const SizedBox(height: 6),
                            Text(item.name,
                              textAlign: TextAlign.center,
                              style: TextStyle(
                                fontSize: 11,
                                fontWeight: equipped ? FontWeight.bold : FontWeight.normal,
                                color: owned ? Colors.black87 : Colors.grey,
                              ),
                            ),
                            if (!owned) ...[
                              const SizedBox(height: 4),
                              Text('🔒 ${item.price}🪙',
                                style: const TextStyle(fontSize: 10, color: Colors.grey)),
                            ],
                            if (equipped)
                              const Text('✓ Giyili',
                                style: TextStyle(fontSize: 9, color: Colors.deepPurple, fontWeight: FontWeight.bold)),
                          ],
                        ),
                      ),
                    );
                  },
                );
              }).toList(),
            ),
          ),
        ],
      ),
    );
  }
}
