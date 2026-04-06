import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:cloud_functions/cloud_functions.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../domain/report_model.dart';
import '../../auth/domain/user_model.dart';

class AdminRepository {
  final FirebaseFirestore _db;
  final FirebaseFunctions _functions;

  AdminRepository({
    FirebaseFirestore? db,
    FirebaseFunctions? functions,
  })  : _db = db ?? FirebaseFirestore.instance,
        _functions = functions ?? FirebaseFunctions.instanceFor(region: 'europe-west1');

  // ═══════════════════════════════════════════
  // Reports
  // ═══════════════════════════════════════════

  /// Şikayet oluştur (herkes yapabilir)
  Future<void> createReport(Report report) async {
    await _db.collection('reports').add(report.toMap());
  }

  /// Bekleyen raporları dinle (admin)
  Stream<List<Report>> watchPendingReports() {
    return _db
        .collection('reports')
        .where('status', isEqualTo: 'pending')
        .orderBy('createdAt', descending: true)
        .snapshots()
        .map((snap) => snap.docs.map((d) => Report.fromMap(d.data(), d.id)).toList());
  }

  /// Tüm raporları getir (admin, sayfalı)
  Future<List<Report>> getReports({
    ReportStatus? status,
    int limit = 20,
    DocumentSnapshot? lastDocument,
  }) async {
    Query query = _db.collection('reports').orderBy('createdAt', descending: true);

    if (status != null) {
      query = query.where('status', isEqualTo: status.name);
    }
    if (lastDocument != null) {
      query = query.startAfterDocument(lastDocument);
    }

    final snap = await query.limit(limit).get();
    return snap.docs.map((d) => Report.fromMap(d.data() as Map<String, dynamic>, d.id)).toList();
  }

  /// Report işlem (Cloud Function)
  Future<void> handleReport({
    required String reportId,
    required String action, // 'delete' | 'ban' | 'warn' | 'dismiss'
    String? adminNote,
    int? banDays,
  }) async {
    final callable = _functions.httpsCallable('handleReport');
    await callable.call({
      'reportId': reportId,
      'action': action,
      'adminNote': adminNote,
      'banDays': banDays,
    });
  }

  // ═══════════════════════════════════════════
  // Content Moderation
  // ═══════════════════════════════════════════

  /// Admin içerik silme (Cloud Function)
  Future<void> deleteContent({
    required String contentType, // 'post' | 'comment'
    required String contentId,
    String? channelId,
    String? postId,
    String? reason,
  }) async {
    final callable = _functions.httpsCallable('adminDeleteContent');
    await callable.call({
      'contentType': contentType,
      'contentId': contentId,
      'channelId': channelId,
      'postId': postId,
      'reason': reason,
    });
  }

  // ═══════════════════════════════════════════
  // User Management
  // ═══════════════════════════════════════════

  /// Kullanıcı banlama / ban kaldırma (Cloud Function)
  Future<void> banUser({
    required String targetUid,
    required bool ban,
    int? banDays,
    String? reason,
  }) async {
    final callable = _functions.httpsCallable('adminBanUser');
    await callable.call({
      'targetUid': targetUid,
      'ban': ban,
      'banDays': banDays,
      'reason': reason,
    });
  }

  /// Kullanıcıya uyarı gönder (Cloud Function)
  Future<void> warnUser({
    required String targetUid,
    required String message,
  }) async {
    final callable = _functions.httpsCallable('adminWarnUser');
    await callable.call({
      'targetUid': targetUid,
      'message': message,
    });
  }

  /// Admin rolü ver/kaldır (Cloud Function)
  Future<void> setAdminRole({
    required String targetUid,
    required bool isAdmin,
  }) async {
    final callable = _functions.httpsCallable('setAdminRole');
    await callable.call({
      'targetUid': targetUid,
      'isAdmin': isAdmin,
    });
  }

  /// Dashboard istatistikleri (Cloud Function)
  Future<AdminStats> getStats() async {
    final callable = _functions.httpsCallable('getAdminStats');
    final result = await callable.call();
    return AdminStats.fromMap(Map<String, dynamic>.from(result.data));
  }

  // ═══════════════════════════════════════════
  // User Queries (Firestore direct)
  // ═══════════════════════════════════════════

  /// Kullanıcı arama
  Future<List<UserProfile>> searchUsers(String query) async {
    if (query.isEmpty) return [];

    // Username ile ara
    final usernameSnap = await _db
        .collection('users')
        .where('username', isGreaterThanOrEqualTo: query)
        .where('username', isLessThanOrEqualTo: '$query\uf8ff')
        .limit(20)
        .get();

    return usernameSnap.docs
        .map((d) => UserProfile.fromMap(d.data()))
        .toList();
  }

  /// Tüm kullanıcıları getir (sayfalı)
  Future<List<UserProfile>> getUsers({int limit = 30, DocumentSnapshot? lastDocument}) async {
    Query query = _db.collection('users').orderBy('createdAt', descending: true);
    if (lastDocument != null) {
      query = query.startAfterDocument(lastDocument);
    }
    final snap = await query.limit(limit).get();
    return snap.docs.map((d) => UserProfile.fromMap(d.data() as Map<String, dynamic>)).toList();
  }

  /// Kullanıcı moderasyon bilgisi
  Future<Map<String, dynamic>?> getUserModeration(String uid) async {
    final doc = await _db.collection('user_moderation').doc(uid).get();
    return doc.exists ? doc.data() : null;
  }

  /// Admin loglarını getir
  Future<List<Map<String, dynamic>>> getAdminLogs({int limit = 50}) async {
    final snap = await _db
        .collection('admin_logs')
        .orderBy('createdAt', descending: true)
        .limit(limit)
        .get();
    return snap.docs.map((d) => {'id': d.id, ...d.data()}).toList();
  }
}

final adminRepositoryProvider = Provider<AdminRepository>((ref) {
  return AdminRepository();
});
