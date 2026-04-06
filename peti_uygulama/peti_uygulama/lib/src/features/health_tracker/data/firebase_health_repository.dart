import 'package:cloud_firestore/cloud_firestore.dart';
import '../domain/health_event.dart';
import 'health_repository.dart';

class FirebaseHealthRepository implements IHealthRepository {
  final FirebaseFirestore _firestore;
  final String _userId;

  FirebaseHealthRepository(this._firestore, this._userId);

  CollectionReference get _eventsRef => _firestore
      .collection('users')
      .doc(_userId)
      .collection('health_events');

  @override
  Future<List<HealthEvent>> getEvents() async {
    final snapshot = await _eventsRef.get();
    return snapshot.docs.map((doc) {
      return HealthEvent.fromMap(doc.data() as Map<String, dynamic>);
    }).toList();
  }

  @override
  Stream<List<HealthEvent>> watchEvents() {
    return _eventsRef.snapshots().map((snapshot) {
      return snapshot.docs.map((doc) {
        return HealthEvent.fromMap(doc.data() as Map<String, dynamic>);
      }).toList();
    });
  }

  @override
  Stream<List<HealthEvent>> watchEventsByPet(String petId) {
    return _eventsRef
        .where('petId', isEqualTo: petId)
        .snapshots()
        .map((snapshot) {
      return snapshot.docs.map((doc) {
        return HealthEvent.fromMap(doc.data() as Map<String, dynamic>);
      }).toList();
    });
  }

  @override
  Future<void> addEvent(HealthEvent event) async {
    await _eventsRef.doc(event.id).set(event.toMap());
  }

  @override
  Future<void> toggleComplete(String id, bool isCompleted) async {
    await _eventsRef.doc(id).update({'isCompleted': isCompleted});
  }

  @override
  Future<void> toggleFavorite(String id, bool isFavorite) async {
    await _eventsRef.doc(id).update({'isFavorite': isFavorite});
  }

  @override
  Future<void> deleteEvent(String id) async {
    await _eventsRef.doc(id).delete();
  }
}
