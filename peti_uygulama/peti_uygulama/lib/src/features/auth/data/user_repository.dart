import 'dart:math';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../domain/user_model.dart';

abstract class IUserRepository {
  Future<void> createUserWithUsername(UserProfile user, String username);
  Future<UserProfile?> getUser(String uid);
  Stream<UserProfile?> watchUser(String uid);
  Future<void> updateUser(UserProfile user);
  Future<bool> isUsernameTaken(String username);
  Future<String?> getEmailByUsername(String username);
  Future<void> changeUsername(String uid, String oldUsername, String newUsername);
  Future<void> updateUserFields(String uid, Map<String, dynamic> fields);
  Future<String> createVerificationCode(String uid, String email);
  Future<bool> verifyCode(String uid, String code);
  Future<void> markEmailVerified(String uid);
}

class FirebaseUserRepository implements IUserRepository {
  final FirebaseFirestore _firestore;

  FirebaseUserRepository(this._firestore);

  @override
  Future<void> createUser(UserProfile user) async {
    await _firestore.collection('users').doc(user.uid).set(user.toMap());
  }

  @override
  Future<void> createUserWithUsername(UserProfile user, String username) async {
    final batch = _firestore.batch();
    
    final userRef = _firestore.collection('users').doc(user.uid);
    batch.set(userRef, user.toMap());

    final usernameRef = _firestore.collection('usernames').doc(username.toLowerCase());
    batch.set(usernameRef, {
      'uid': user.uid, 
      'createdAt': FieldValue.serverTimestamp(),
    });

    await batch.commit();
  }

  @override
  Future<UserProfile?> getUser(String uid) async {
    final doc = await _firestore.collection('users').doc(uid).get();
    if (doc.exists) {
      return UserProfile.fromMap(doc.data()!);
    }
    return null;
  }

  @override
  Stream<UserProfile?> watchUser(String uid) {
    return _firestore.collection('users').doc(uid).snapshots().map((doc) {
      if (doc.exists && doc.data() != null) {
        return UserProfile.fromMap(doc.data()!);
      }
      return null;
    });
  }

  @override
  Future<void> updateUser(UserProfile user) async {
    await _firestore.collection('users').doc(user.uid).update(user.toMap());
  }

  @override
  Future<void> updateUserFields(String uid, Map<String, dynamic> fields) async {
    await _firestore.collection('users').doc(uid).update(fields);
  }

  @override
  Future<bool> isUsernameTaken(String username) async {
    final doc = await _firestore.collection('usernames').doc(username.toLowerCase()).get();
    return doc.exists;
  }

  @override
  Future<String?> getEmailByUsername(String username) async {
    final usernameDoc = await _firestore
        .collection('usernames')
        .doc(username.toLowerCase())
        .get();
    
    if (!usernameDoc.exists) return null;
    
    final uid = usernameDoc.data()?['uid'] as String?;
    if (uid == null) return null;
    
    final userDoc = await _firestore.collection('users').doc(uid).get();
    if (!userDoc.exists) return null;
    
    return userDoc.data()?['email'] as String?;
  }

  @override
  Future<void> changeUsername(String uid, String oldUsername, String newUsername) async {
    final normalizedNew = newUsername.toLowerCase();
    final normalizedOld = oldUsername.toLowerCase();

    final isTaken = await isUsernameTaken(normalizedNew);
    if (isTaken) {
      throw Exception('Bu kullanıcı adı zaten kullanılıyor.');
    }

    final batch = _firestore.batch();
    batch.delete(_firestore.collection('usernames').doc(normalizedOld));
    batch.set(
      _firestore.collection('usernames').doc(normalizedNew),
      {'uid': uid, 'createdAt': FieldValue.serverTimestamp()},
    );
    batch.update(
      _firestore.collection('users').doc(uid),
      {
        'username': newUsername,
        'lastUsernameChange': DateTime.now().toIso8601String(),
      },
    );

    await batch.commit();
  }

  /// 6 haneli doğrulama kodu oluştur ve Firestore'a kaydet
  /// Rate limit: 60 saniyede max 1, toplamda max 3 gönderim
  @override
  Future<String> createVerificationCode(String uid, String email) async {
    final docRef = _firestore.collection('verification_codes').doc(uid);
    final existingDoc = await docRef.get();

    int sendCount = 0;
    DateTime? lastSentAt;

    if (existingDoc.exists) {
      final data = existingDoc.data()!;
      sendCount = (data['sendCount'] as int?) ?? 0;
      final lastSentStr = data['lastSentAt'] as String?;
      if (lastSentStr != null) {
        lastSentAt = DateTime.tryParse(lastSentStr);
      }
    }

    // Maksimum 3 gönderim kontrolü
    if (sendCount >= 3) {
      throw Exception('Maksimum kod gönderim sayısına ulaştınız. Lütfen daha sonra tekrar deneyin.');
    }

    // 60 saniye bekleme kontrolü
    if (lastSentAt != null) {
      final elapsed = DateTime.now().difference(lastSentAt).inSeconds;
      if (elapsed < 60) {
        final remaining = 60 - elapsed;
        throw Exception('Yeni kod göndermek için $remaining saniye bekleyin.');
      }
    }

    final random = Random.secure();
    final code = (100000 + random.nextInt(900000)).toString();

    // Önce mevcut dokümanı sil (onDocumentCreated tetiklenmesi için)
    if (existingDoc.exists) {
      await docRef.delete();
    }

    // Yeni doküman oluştur (Cloud Function tetiklenecek)
    await docRef.set({
      'code': code,
      'email': email,
      'createdAt': FieldValue.serverTimestamp(),
      'lastSentAt': DateTime.now().toIso8601String(),
      'expiresAt': DateTime.now().add(const Duration(minutes: 3)).toIso8601String(),
      'sendCount': sendCount + 1,
      'verified': false,
    });

    return code;
  }

  /// Doğrulama kodunu kontrol et
  @override
  Future<bool> verifyCode(String uid, String code) async {
    final doc = await _firestore.collection('verification_codes').doc(uid).get();
    if (!doc.exists) return false;

    final data = doc.data()!;
    final storedCode = data['code'] as String?;
    final expiresAtStr = data['expiresAt'] as String?;
    final verified = data['verified'] as bool? ?? false;

    if (verified) return false; // Zaten kullanılmış
    if (storedCode != code) return false; // Kod yanlış

    // Süre kontrolü
    if (expiresAtStr != null) {
      final expiresAt = DateTime.tryParse(expiresAtStr);
      if (expiresAt != null && DateTime.now().isAfter(expiresAt)) {
        return false; // Süresi dolmuş
      }
    }

    // Doğrulandı olarak işaretle
    await _firestore.collection('verification_codes').doc(uid).update({
      'verified': true,
    });

    return true;
  }

  /// Kullanıcıyı email doğrulanmış olarak işaretle
  @override
  Future<void> markEmailVerified(String uid) async {
    await _firestore.collection('users').doc(uid).update({
      'isEmailVerified': true,
    });
  }
}

final firebaseFirestoreProvider = Provider<FirebaseFirestore>((ref) {
  return FirebaseFirestore.instance;
});

final userRepositoryProvider = Provider<IUserRepository>((ref) {
  return FirebaseUserRepository(ref.watch(firebaseFirestoreProvider));
});
