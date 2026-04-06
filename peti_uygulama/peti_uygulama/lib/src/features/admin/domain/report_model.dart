import 'package:cloud_firestore/cloud_firestore.dart';

/// Şikayet nedenleri
enum ReportReason {
  spam('Spam'),
  harassment('Taciz / Zorbalık'),
  inappropriate('Uygunsuz İçerik'),
  misinformation('Yanlış Bilgi'),
  other('Diğer');

  final String label;
  const ReportReason(this.label);
}

/// Şikayet durumu
enum ReportStatus {
  pending('Bekliyor'),
  reviewed('İncelendi'),
  resolved('Çözüldü'),
  dismissed('Reddedildi');

  final String label;
  const ReportStatus(this.label);
}

/// İçerik türü
enum ReportContentType {
  post('Gönderi'),
  comment('Yorum'),
  user('Kullanıcı');

  final String label;
  const ReportContentType(this.label);
}

class Report {
  final String id;
  final String reporterUserId;
  final String reportedUserId;
  final ReportContentType contentType;
  final String? contentId;
  final String? channelId;
  final String? postId; // For comments — the parent post ID
  final ReportReason reason;
  final String? description;
  final ReportStatus status;
  final DateTime createdAt;
  final DateTime? reviewedAt;
  final String? reviewedBy;
  final String? adminNote;
  final String? action;
  // Snapshot data for display (so admin can see content even if deleted)
  final String? contentPreview;
  final String? reportedUsername;

  Report({
    required this.id,
    required this.reporterUserId,
    required this.reportedUserId,
    required this.contentType,
    this.contentId,
    this.channelId,
    this.postId,
    required this.reason,
    this.description,
    this.status = ReportStatus.pending,
    required this.createdAt,
    this.reviewedAt,
    this.reviewedBy,
    this.adminNote,
    this.action,
    this.contentPreview,
    this.reportedUsername,
  });

  Map<String, dynamic> toMap() {
    return {
      'reporterUserId': reporterUserId,
      'reportedUserId': reportedUserId,
      'contentType': contentType.name,
      'contentId': contentId,
      'channelId': channelId,
      'postId': postId,
      'reason': reason.name,
      'description': description,
      'status': status.name,
      'createdAt': Timestamp.fromDate(createdAt),
      'contentPreview': contentPreview,
      'reportedUsername': reportedUsername,
    };
  }

  factory Report.fromMap(Map<String, dynamic> map, String id) {
    return Report(
      id: id,
      reporterUserId: map['reporterUserId'] ?? '',
      reportedUserId: map['reportedUserId'] ?? '',
      contentType: ReportContentType.values.firstWhere(
        (e) => e.name == map['contentType'],
        orElse: () => ReportContentType.post,
      ),
      contentId: map['contentId'],
      channelId: map['channelId'],
      postId: map['postId'],
      reason: ReportReason.values.firstWhere(
        (e) => e.name == map['reason'],
        orElse: () => ReportReason.other,
      ),
      description: map['description'],
      status: ReportStatus.values.firstWhere(
        (e) => e.name == map['status'],
        orElse: () => ReportStatus.pending,
      ),
      createdAt: (map['createdAt'] as Timestamp?)?.toDate() ?? DateTime.now(),
      reviewedAt: (map['reviewedAt'] as Timestamp?)?.toDate(),
      reviewedBy: map['reviewedBy'],
      adminNote: map['adminNote'],
      action: map['action'],
      contentPreview: map['contentPreview'],
      reportedUsername: map['reportedUsername'],
    );
  }
}

/// Admin dashboard istatistikleri
class AdminStats {
  final int totalUsers;
  final int pendingReports;
  final int totalReports;
  final int activeBans;

  AdminStats({
    required this.totalUsers,
    required this.pendingReports,
    required this.totalReports,
    required this.activeBans,
  });

  factory AdminStats.fromMap(Map<String, dynamic> map) {
    return AdminStats(
      totalUsers: map['totalUsers'] ?? 0,
      pendingReports: map['pendingReports'] ?? 0,
      totalReports: map['totalReports'] ?? 0,
      activeBans: map['activeBans'] ?? 0,
    );
  }
}
