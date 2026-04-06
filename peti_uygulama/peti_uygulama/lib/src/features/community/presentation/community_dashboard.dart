import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../virtual_pet/data/pet_repository.dart';
import '../../virtual_pet/domain/pet.dart';
import '../data/firebase_community_repository.dart';
import '../domain/community_providers.dart';

class CommunityDashboard extends ConsumerWidget {
  const CommunityDashboard({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    // 1. Sync Channels (Fire-and-forget or wait, here we just watch so it runs)
    ref.watch(channelBootstrapProvider);

    final channelsAsync = ref.watch(channelsProvider);
    final activePet = ref.watch(activePetProvider);
    final userPetsAsync = ref.watch(userPetsProvider);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Topluluk'),
        actions: [
          userPetsAsync.when(
            data: (pets) {
              if (pets.isEmpty) return const SizedBox.shrink();
              return PopupMenuButton<Pet?>(
                icon: Row(
                  children: [
                    Icon(activePet == null ? Icons.person : Icons.pets),
                    const SizedBox(width: 4),
                    Text(activePet?.name ?? 'Ben'),
                  ],
                ),
                itemBuilder: (context) => [
                  const PopupMenuItem(
                    value: null,
                    child: Row(
                      children: [Icon(Icons.person), SizedBox(width: 8), Text('Ben')],
                    ),
                  ),
                  ...pets.map(
                    (pet) => PopupMenuItem(
                      value: pet,
                      child: Row(
                        children: [const Icon(Icons.pets), const SizedBox(width: 8), Text(pet.name)],
                      ),
                    ),
                  ),
                ],
                onSelected: (pet) {
                  ref.read(activePetProvider.notifier).selectPet(pet);
                },
              );
            },
            loading: () => const SizedBox.shrink(),
            error: (_, __) => const SizedBox.shrink(),
          ),
          const SizedBox(width: 8),
        ],
      ),
      body: channelsAsync.when(
        data: (channels) => ListView.builder(
          padding: const EdgeInsets.all(16),
          itemCount: channels.length,
          itemBuilder: (context, index) {
            final channel = channels[index];
            return Card(
              margin: const EdgeInsets.only(bottom: 12),
              child: ListTile(
                leading: CircleAvatar(
                  backgroundColor: Theme.of(context).primaryColor.withOpacity(0.1),
                  child: Icon(IconData(channel.iconCodePoint, fontFamily: 'MaterialIcons')),
                ),
                title: Text(channel.name, style: const TextStyle(fontWeight: FontWeight.bold)),
                subtitle: Text(channel.description),
                trailing: const Icon(Icons.arrow_forward_ios, size: 16),
                onTap: () {
                  context.push('/community/channel/${channel.id}?name=${channel.name}');
                },
              ),
            );
          },
        ),
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (err, stack) => Center(child: Text('Hata: $err')),
      ),
      floatingActionButton: FloatingActionButton(
        onPressed: () {
          // Future: Create new general post
        },
        child: const Icon(Icons.chat),
      ),
    );
  }
}
