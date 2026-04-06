import 'dart:async';
import 'package:cloud_functions/cloud_functions.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:google_sign_in/google_sign_in.dart';
import '../domain/user_model.dart';
import 'user_repository.dart';

// Interface
abstract class IAuthRepository {
  Stream<User?> authStateChanges();
  User? get currentUser;
  Future<void> signInWithEmailAndPassword(String email, String password);
  Future<void> signInWithIdentifier(String identifier, String password);
  Future<String> createUserWithEmailAndPassword(
    String email,
    String password, {
    String? firstName,
    String? lastName,
    String? username,
    DateTime? birthDate,
  });
  Future<String> generateVerificationCode(String uid, String email);
  Future<bool> verifyEmailCode(String uid, String code);
  Future<void> changePassword(String currentPassword, String newPassword);
  Future<UserCredential> signInWithGoogle();
  Future<UserCredential> signInWithApple();
  Future<void> requestPasswordReset(String email);
  Future<void> confirmPasswordReset(String email, String code, String newPassword);
  Future<void> signOut();
}

// Real Implementation
class FirebaseAuthRepository implements IAuthRepository {
  final FirebaseAuth _firebaseAuth;
  final IUserRepository _userRepository;

  FirebaseAuthRepository(this._firebaseAuth, this._userRepository);

  @override
  Stream<User?> authStateChanges() => _firebaseAuth.authStateChanges();

  @override
  User? get currentUser => _firebaseAuth.currentUser;

  @override
  Future<void> signInWithEmailAndPassword(String email, String password) {
    return _firebaseAuth.signInWithEmailAndPassword(email: email, password: password);
  }

  /// Email veya kullanıcı adı ile giriş (doğrulama kodu istenmez)
  @override
  Future<void> signInWithIdentifier(String identifier, String password) async {
    String email = identifier;
    
    if (!identifier.contains('@')) {
      final resolvedEmail = await _userRepository.getEmailByUsername(identifier);
      if (resolvedEmail == null) {
        throw FirebaseAuthException(
          code: 'user-not-found',
          message: 'Bu kullanıcı adıyla kayıtlı hesap bulunamadı.',
        );
      }
      email = resolvedEmail;
    }
    
    await _firebaseAuth.signInWithEmailAndPassword(email: email, password: password);
  }

  /// Kayıt ol - doğrulama kodu döner (email gönderimi Cloud Function ile yapılır)
  @override
  Future<String> createUserWithEmailAndPassword(
    String email,
    String password, {
    String? firstName,
    String? lastName,
    String? username,
    DateTime? birthDate,
  }) async {
    try {
      if (username != null) {
        final isTaken = await _userRepository.isUsernameTaken(username);
        if (isTaken) {
          throw Exception('Kullanıcı adı daha önce alınmış.');
        }
      }

      final userCredential = await _firebaseAuth.createUserWithEmailAndPassword(
        email: email,
        password: password,
      );

      if (userCredential.user != null) {
        try {
          final userProfile = UserProfile(
            uid: userCredential.user!.uid,
            email: email,
            firstName: firstName,
            lastName: lastName,
            username: username,
            birthDate: birthDate,
            createdAt: DateTime.now(),
            isAdmin: email == 'admin@peti.app',
            isEmailVerified: false,
          );
          
          await _userRepository.createUserWithUsername(
            userProfile, 
            username ?? userCredential.user!.uid,
          );

          // 6 haneli doğrulama kodu oluştur
          final code = await _userRepository.createVerificationCode(
            userCredential.user!.uid, 
            email,
          );

          return code;
        } catch (dbError) {
          await userCredential.user!.delete();
          throw Exception('Kayıt oluşturulurken hata: $dbError');
        }
      }
      throw Exception('Kullanıcı oluşturulamadı.');
    } catch (e) {
      rethrow;
    }
  }

  /// Yeni doğrulama kodu oluştur (tekrar gönder)
  @override
  Future<String> generateVerificationCode(String uid, String email) async {
    return await _userRepository.createVerificationCode(uid, email);
  }

  /// Doğrulama kodunu kontrol et ve kullanıcıyı doğrulanmış olarak işaretle
  @override
  Future<bool> verifyEmailCode(String uid, String code) async {
    final isValid = await _userRepository.verifyCode(uid, code);
    if (isValid) {
      await _userRepository.markEmailVerified(uid);
    }
    return isValid;
  }

  /// Şifre değiştir
  @override
  Future<void> changePassword(String currentPassword, String newPassword) async {
    final user = _firebaseAuth.currentUser;
    if (user == null || user.email == null) {
      throw Exception('Kullanıcı oturumu bulunamadı.');
    }

    final credential = EmailAuthProvider.credential(
      email: user.email!,
      password: currentPassword,
    );
    await user.reauthenticateWithCredential(credential);
    await user.updatePassword(newPassword);
  }

  /// Google ile giriş yap / ilk kez ise otomatik kayıt ol
  @override
  Future<UserCredential> signInWithGoogle() async {
    final googleSignIn = GoogleSignIn();
    final googleUser = await googleSignIn.signIn();
    if (googleUser == null) {
      throw FirebaseAuthException(
        code: 'sign-in-cancelled',
        message: 'Google ile giriş iptal edildi.',
      );
    }

    final googleAuth = await googleUser.authentication;
    final credential = GoogleAuthProvider.credential(
      accessToken: googleAuth.accessToken,
      idToken: googleAuth.idToken,
    );

    final userCredential = await _firebaseAuth.signInWithCredential(credential);
    await _ensureSocialUserProfile(userCredential);
    return userCredential;
  }

  /// Apple ile giriş yap / ilk kez ise otomatik kayıt ol
  @override
  Future<UserCredential> signInWithApple() async {
    final appleProvider = AppleAuthProvider();
    appleProvider.addScope('email');
    appleProvider.addScope('name');

    final userCredential = await _firebaseAuth.signInWithProvider(appleProvider);
    await _ensureSocialUserProfile(userCredential);
    return userCredential;
  }

  /// Sosyal giriş yapan kullanıcı ilk kez giriyorsa Firestore'da profil oluştur
  Future<void> _ensureSocialUserProfile(UserCredential userCredential) async {
    final user = userCredential.user;
    if (user == null) return;

    final isNewUser = userCredential.additionalUserInfo?.isNewUser ?? false;
    if (!isNewUser) return; // Mevcut kullanıcı, profil zaten var

    // Sosyal hesaptan bilgileri al
    final displayName = user.displayName ?? '';
    final nameParts = displayName.split(' ');
    final firstName = nameParts.isNotEmpty ? nameParts.first : null;
    final lastName = nameParts.length > 1 ? nameParts.sublist(1).join(' ') : null;

    final userProfile = UserProfile(
      uid: user.uid,
      email: user.email ?? '',
      firstName: firstName,
      lastName: lastName,
      displayName: displayName.isNotEmpty ? displayName : null,
      photoUrl: user.photoURL,
      createdAt: DateTime.now(),
      isEmailVerified: true, // Sosyal giriş = email doğrulanmış
    );

    // Kullanıcı adı olmadan profil oluştur (uid'yi username olarak kullan)
    await _userRepository.createUserWithUsername(userProfile, user.uid);
  }

  @override
  Future<void> signOut() async {
    try {
      await GoogleSignIn().signOut();
    } catch (_) {}
    return _firebaseAuth.signOut();
  }

  /// Şifre sıfırlama kodu gönder (Cloud Function çağrısı)
  @override
  Future<void> requestPasswordReset(String email) async {
    final callable = FirebaseFunctions.instanceFor(region: 'europe-west1')
        .httpsCallable('resetPasswordRequest');
    await callable.call({'email': email});
  }

  /// Şifre sıfırlama kodunu doğrula ve şifreyi güncelle (Cloud Function çağrısı)
  @override
  Future<void> confirmPasswordReset(String email, String code, String newPassword) async {
    final callable = FirebaseFunctions.instanceFor(region: 'europe-west1')
        .httpsCallable('resetPasswordConfirm');
    await callable.call({
      'email': email,
      'code': code,
      'newPassword': newPassword,
    });
  }
}

final firebaseAuthProvider = Provider<FirebaseAuth>((ref) {
  return FirebaseAuth.instance;
});

final authRepositoryProvider = Provider<IAuthRepository>((ref) {
  return FirebaseAuthRepository(
    ref.watch(firebaseAuthProvider),
    ref.watch(userRepositoryProvider),
  );
});

final authStateChangesProvider = StreamProvider<User?>((ref) {
  return ref.watch(authRepositoryProvider).authStateChanges();
});

/// Mevcut kullanıcının profil bilgilerini izleyen provider
final currentUserProfileProvider = StreamProvider<UserProfile?>((ref) {
  final authState = ref.watch(authStateChangesProvider);
  final user = authState.asData?.value;
  if (user == null) return Stream.value(null);
  return ref.watch(userRepositoryProvider).watchUser(user.uid);
});
