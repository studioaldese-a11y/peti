import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../domain/activity_log.dart';
import 'health_repository.dart';

class FirebaseActivityRepository {
  final FirebaseFirestore _firestore;
  final String _userId;

  FirebaseActivityRepository(this._firestore, this._userId);

  CollectionReference _activitiesRef(String petId) => _firestore
      .collection('users')
      .doc(_userId)
      .collection('pets')
      .doc(petId)
      .collection('activity_logs');

  Future<void> addActivity(String petId, ActivityLog log) async {
    await _activitiesRef(petId).doc(log.id).set(log.toMap());
  }

  Stream<List<ActivityLog>> watchActivities(String petId, {int days = 7}) {
    final startDate = DateTime.now().subtract(Duration(days: days));
    return _activitiesRef(petId)
        .where('date', isGreaterThanOrEqualTo: startDate.toIso8601String())
        .orderBy('date', descending: true)
        .snapshots()
        .map((snapshot) {
      return snapshot.docs.map((doc) {
        return ActivityLog.fromMap(doc.data() as Map<String, dynamic>);
      }).toList();
    });
  }

  Future<List<ActivityLog>> getActivitiesForRange(
      String petId, DateTime start, DateTime end) async {
    final snapshot = await _activitiesRef(petId)
        .where('date', isGreaterThanOrEqualTo: start.toIso8601String())
        .where('date', isLessThanOrEqualTo: end.toIso8601String())
        .orderBy('date', descending: false)
        .get();
    return snapshot.docs.map((doc) {
      return ActivityLog.fromMap(doc.data() as Map<String, dynamic>);
    }).toList();
  }
}

final activityRepositoryProvider = Provider<FirebaseActivityRepository>((ref) {
  final user = FirebaseAuth.instance.currentUser;
  if (user == null) {
    throw Exception('User must be logged in');
  }
  return FirebaseActivityRepository(FirebaseFirestore.instance, user.uid);
});

// Seçili hayvana ait son 7 günlük aktiviteleri döner
final petActivitiesProvider = StreamProvider<List<ActivityLog>>((ref) {
  final petId = ref.watch(selectedPetIdProvider);
  if (petId == null || petId.isEmpty) {
    return Stream.value([]);
  }
  final repository = ref.watch(activityRepositoryProvider);
  return repository.watchActivities(petId);
});
