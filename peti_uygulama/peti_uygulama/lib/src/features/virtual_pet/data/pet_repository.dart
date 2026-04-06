import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../auth/data/auth_repository.dart';
import '../domain/pet.dart';

class FirebasePetRepository {
  final FirebaseFirestore _firestore;

  FirebasePetRepository(this._firestore);

  // Collection Reference
  CollectionReference<Map<String, dynamic>> _petsCollection(String userId) =>
      _firestore.collection('users').doc(userId).collection('pets');

  // Stream of user's pets
  Stream<List<Pet>> watchUserPets(String userId) {
    return _petsCollection(userId)
        .orderBy('order')
        .snapshots()
        .map((snapshot) => snapshot.docs
            .map((doc) => Pet.fromMap(doc.data()))
            .toList());
  }

  // Get single pet
  Future<Pet?> getPet(String userId, String petId) async {
    final doc = await _petsCollection(userId).doc(petId).get();
    if (!doc.exists) return null;
    return Pet.fromMap(doc.data()!);
  }

  // Add a new pet
  Future<void> addPet(String userId, Pet pet) async {
    final docRef = _petsCollection(userId).doc(pet.id);
    await docRef.set(pet.toMap());
  }

  // Update entire pet
  Future<void> updatePet(String userId, Pet pet) async {
    await _petsCollection(userId).doc(pet.id).update(pet.toMap());
  }

  // Update only stats (performance optimization)
  Future<void> updatePetStats(
    String userId,
    String petId,
    double happiness,
    double hunger,
    double energy,
  ) async {
    await _petsCollection(userId).doc(petId).update({
      'happiness': happiness,
      'hunger': hunger,
      'energy': energy,
      'lastInteraction': DateTime.now().toIso8601String(),
    });
  }

  // Update schedule completion
  Future<void> updateScheduleCompletion(
    String userId,
    String petId,
    String scheduleId,
    String scheduleType, // 'feeding', 'walk', 'play'
    bool isCompleted,
  ) async {
    final pet = await getPet(userId, petId);
    if (pet == null) return;

    List<Map<String, dynamic>> updatedSchedules = [];
    String fieldName = '';

    switch (scheduleType) {
      case 'feeding':
        updatedSchedules = pet.feedingSchedules.map((s) {
          if (s.id == scheduleId) {
            return s
                .copyWith(
                  isCompletedToday: isCompleted,
                  lastCompletedDate: isCompleted ? DateTime.now() : null,
                )
                .toMap();
          }
          return s.toMap();
        }).toList();
        fieldName = 'feedingSchedules';
        break;
      case 'walk':
        updatedSchedules = pet.walkSchedules.map((s) {
          if (s.id == scheduleId) {
            return s
                .copyWith(
                  isCompletedToday: isCompleted,
                  lastCompletedDate: isCompleted ? DateTime.now() : null,
                )
                .toMap();
          }
          return s.toMap();
        }).toList();
        fieldName = 'walkSchedules';
        break;
      case 'play':
        updatedSchedules = pet.playSchedules.map((s) {
          if (s.id == scheduleId) {
            return s
                .copyWith(
                  isCompletedToday: isCompleted,
                  lastCompletedDate: isCompleted ? DateTime.now() : null,
                )
                .toMap();
          }
          return s.toMap();
        }).toList();
        fieldName = 'playSchedules';
        break;
    }

    if (fieldName.isNotEmpty) {
      await _petsCollection(userId).doc(petId).update({
        fieldName: updatedSchedules,
      });
    }
  }

  // Reorder pets (batch update all order fields)
  Future<void> reorderPets(String userId, List<Pet> reorderedPets) async {
    final batch = _firestore.batch();
    for (int i = 0; i < reorderedPets.length; i++) {
      final docRef = _petsCollection(userId).doc(reorderedPets[i].id);
      batch.update(docRef, {'order': i});
    }
    await batch.commit();
  }

  // Delete a pet
  Future<void> deletePet(String userId, String petId) async {
    await _petsCollection(userId).doc(petId).delete();
  }
}

final firebaseFirestoreProvider = Provider<FirebaseFirestore>((ref) {
  return FirebaseFirestore.instance;
});

final petRepositoryProvider = Provider<FirebasePetRepository>((ref) {
  return FirebasePetRepository(ref.watch(firebaseFirestoreProvider));
});

final userPetsProvider = StreamProvider<List<Pet>>((ref) {
  final user = ref.watch(authStateChangesProvider).value;
  if (user == null) {
    return Stream.value([]);
  }
  final repository = ref.watch(petRepositoryProvider);
  return repository.watchUserPets(user.uid);
});
