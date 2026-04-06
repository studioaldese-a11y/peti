import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'firebase_health_repository.dart';
import '../domain/health_event.dart';

abstract class IHealthRepository {
  Future<List<HealthEvent>> getEvents();
  Stream<List<HealthEvent>> watchEvents();
  Stream<List<HealthEvent>> watchEventsByPet(String petId);
  Future<void> addEvent(HealthEvent event);
  Future<void> toggleComplete(String id, bool isCompleted);
  Future<void> toggleFavorite(String id, bool isFavorite);
  Future<void> deleteEvent(String id);
}

final healthRepositoryProvider = Provider<IHealthRepository>((ref) {
  final user = FirebaseAuth.instance.currentUser;
  if (user == null) {
      throw Exception('User must be logged in to access health tracker'); 
  }
  return FirebaseHealthRepository(FirebaseFirestore.instance, user.uid);
});

final healthEventsProvider = StreamProvider<List<HealthEvent>>((ref) {
  final repository = ref.watch(healthRepositoryProvider);
  return repository.watchEvents();
});

// Seçili hayvanın ID'sini tutan Notifier
class SelectedPetIdNotifier extends Notifier<String?> {
  @override
  String? build() => null;

  void select(String? petId) {
    state = petId;
  }
}

final selectedPetIdProvider =
    NotifierProvider<SelectedPetIdNotifier, String?>(SelectedPetIdNotifier.new);

// Seçili hayvana ait sağlık eventlerini döner
final healthEventsByPetProvider = StreamProvider<List<HealthEvent>>((ref) {
  final petId = ref.watch(selectedPetIdProvider);
  if (petId == null || petId.isEmpty) {
    return Stream.value([]);
  }
  final repository = ref.watch(healthRepositoryProvider);
  return repository.watchEventsByPet(petId);
});
