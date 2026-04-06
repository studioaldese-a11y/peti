import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../virtual_pet/domain/pet.dart';
import '../data/firebase_community_repository.dart';
import '../domain/forum_config.dart';

class ActivePetNotifier extends Notifier<Pet?> {
  @override
  Pet? build() {
    return null;
  }

  void selectPet(Pet? pet) {
    state = pet;
  }
}

final activePetProvider = NotifierProvider<ActivePetNotifier, Pet?>(() {
  return ActivePetNotifier();
});

// Bootstrapper: Syncs channels from code to Firestore
final channelBootstrapProvider = FutureProvider<void>((ref) async {
  final repo = ref.watch(communityRepositoryProvider);
  try {
    await repo.syncChannels(defaultForumChannels);
  } catch (e) {
    // Ignore permission errors or network issues silently.
    // Only admins (or users with write access) will successfully sync.
    // print('Channel sync skipped: $e'); 
  }
});
