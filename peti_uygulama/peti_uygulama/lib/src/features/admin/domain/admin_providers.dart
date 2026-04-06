import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../data/admin_repository.dart';
import '../domain/report_model.dart';

/// Bekleyen raporları dinleyen stream provider
final pendingReportsProvider = StreamProvider<List<Report>>((ref) {
  return ref.watch(adminRepositoryProvider).watchPendingReports();
});

/// Admin istatistikleri
final adminStatsProvider = FutureProvider<AdminStats>((ref) {
  return ref.watch(adminRepositoryProvider).getStats();
});
