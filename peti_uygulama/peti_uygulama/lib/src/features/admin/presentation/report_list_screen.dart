import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import '../domain/admin_providers.dart';
import '../domain/report_model.dart';
import '../data/admin_repository.dart';
import '../../../shared/theme/app_colors.dart';

class ReportListScreen extends ConsumerWidget {
  const ReportListScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final reportsAsync = ref.watch(pendingReportsProvider);

    return Scaffold(
      backgroundColor: AppColors.backgroundLight,
      appBar: AppBar(
        title: const Text('Şikayet Yönetimi'),
        backgroundColor: Colors.transparent,
        elevation: 0,
        foregroundColor: AppColors.textPrimary,
      ),
      body: reportsAsync.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (e, _) => Center(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(Icons.error_outline, size: 48, color: Colors.red.shade300),
              const SizedBox(height: 12),
              Text('Hata: $e', style: TextStyle(color: Colors.red.shade700)),
            ],
          ),
        ),
        data: (reports) {
          if (reports.isEmpty) {
            return Center(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(Icons.check_circle_outline, size: 64, color: Colors.green.shade300),
                  const SizedBox(height: 16),
                  const Text(
                    'Bekleyen şikayet yok',
                    style: TextStyle(fontSize: 18, fontWeight: FontWeight.w600, color: AppColors.textPrimary),
                  ),
                  const SizedBox(height: 4),
                  const Text('Tüm şikayetler işlenmiş 🎉', style: TextStyle(color: AppColors.textSecondary)),
                ],
              ),
            );
          }

          return Column(
            children: [
              // Summary bar
              Container(
                margin: const EdgeInsets.fromLTRB(16, 8, 16, 4),
                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
                decoration: BoxDecoration(
                  gradient: const LinearGradient(
                    colors: [Color(0xFFFEF3C7), Color(0xFFFDE68A)],
                  ),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Row(
                  children: [
                    Icon(Icons.pending_actions, color: Colors.amber.shade800, size: 20),
                    const SizedBox(width: 10),
                    Text(
                      '${reports.length} bekleyen şikayet',
                      style: TextStyle(fontWeight: FontWeight.w600, color: Colors.amber.shade900, fontSize: 14),
                    ),
                    const Spacer(),
                    Icon(Icons.arrow_downward, size: 16, color: Colors.amber.shade700),
                    Text(
                      ' En yeniden eskiye',
                      style: TextStyle(fontSize: 11, color: Colors.amber.shade700),
                    ),
                  ],
                ),
              ),
              // Report list
              Expanded(
                child: ListView.separated(
                  padding: const EdgeInsets.all(16),
                  itemCount: reports.length,
                  separatorBuilder: (_, __) => const SizedBox(height: 10),
                  itemBuilder: (context, index) {
                    final report = reports[index];
                    return _ReportCard(
                      report: report,
                      onTap: () => _openReportDetail(context, report, ref),
                    );
                  },
                ),
              ),
            ],
          );
        },
      ),
    );
  }

  void _openReportDetail(BuildContext context, Report report, WidgetRef ref) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => _ReportDetailSheet(report: report),
    );
  }
}

// ─────────────────────────────────────────────
// Report Card (listede görünür)
// ─────────────────────────────────────────────
class _ReportCard extends StatelessWidget {
  final Report report;
  final VoidCallback onTap;
  const _ReportCard({required this.report, required this.onTap});

  Color get _reasonColor {
    switch (report.reason) {
      case ReportReason.spam: return Colors.orange;
      case ReportReason.harassment: return Colors.red;
      case ReportReason.inappropriate: return Colors.red.shade700;
      case ReportReason.misinformation: return Colors.amber.shade700;
      case ReportReason.other: return Colors.grey;
    }
  }

  IconData get _contentTypeIcon {
    switch (report.contentType) {
      case ReportContentType.post: return Icons.article_outlined;
      case ReportContentType.comment: return Icons.comment_outlined;
      case ReportContentType.user: return Icons.person_outline;
    }
  }

  @override
  Widget build(BuildContext context) {
    final timeDiff = DateTime.now().difference(report.createdAt);
    final timeAgo = timeDiff.inHours < 1
        ? '${timeDiff.inMinutes} dk önce'
        : timeDiff.inHours < 24
            ? '${timeDiff.inHours} saat önce'
            : '${timeDiff.inDays} gün önce';

    return Material(
      color: Colors.white,
      borderRadius: BorderRadius.circular(16),
      elevation: 0,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(16),
        child: Container(
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: Colors.grey.shade100),
          ),
          child: Row(
            children: [
              // Severity indicator
              Container(
                width: 4,
                height: 52,
                decoration: BoxDecoration(
                  color: _reasonColor,
                  borderRadius: BorderRadius.circular(4),
                ),
              ),
              const SizedBox(width: 12),
              // Icon
              Container(
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: _reasonColor.withOpacity(0.08),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Icon(_contentTypeIcon, color: _reasonColor, size: 22),
              ),
              const SizedBox(width: 12),
              // Info
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        // Reason badge
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
                          decoration: BoxDecoration(
                            color: _reasonColor.withOpacity(0.1),
                            borderRadius: BorderRadius.circular(6),
                          ),
                          child: Text(
                            report.reason.label,
                            style: TextStyle(fontSize: 11, fontWeight: FontWeight.w700, color: _reasonColor),
                          ),
                        ),
                        const SizedBox(width: 6),
                        // Content type badge
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
                          decoration: BoxDecoration(
                            color: Colors.grey.shade100,
                            borderRadius: BorderRadius.circular(6),
                          ),
                          child: Text(
                            report.contentType.label,
                            style: TextStyle(fontSize: 10, color: Colors.grey.shade600),
                          ),
                        ),
                        const Spacer(),
                        Text(timeAgo, style: const TextStyle(fontSize: 11, color: AppColors.textTertiary)),
                      ],
                    ),
                    const SizedBox(height: 6),
                    // Reported user
                    if (report.reportedUsername != null)
                      Text(
                        '@${report.reportedUsername}',
                        style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 14),
                      ),
                    // Content preview
                    if (report.contentPreview != null)
                      Text(
                        report.contentPreview!,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(fontSize: 12, color: Colors.grey.shade600),
                      ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              Icon(Icons.chevron_right, color: Colors.grey.shade400, size: 20),
            ],
          ),
        ),
      ),
    );
  }
}

// ─────────────────────────────────────────────
// Report Detail Bottom Sheet (tam detaylı inceleme)
// ─────────────────────────────────────────────
class _ReportDetailSheet extends ConsumerStatefulWidget {
  final Report report;
  const _ReportDetailSheet({required this.report});

  @override
  ConsumerState<_ReportDetailSheet> createState() => _ReportDetailSheetState();
}

class _ReportDetailSheetState extends ConsumerState<_ReportDetailSheet> {
  bool _isProcessing = false;
  Map<String, dynamic>? _fullPostData;
  bool _isLoadingPost = true;
  String? _postLoadError;

  @override
  void initState() {
    super.initState();
    _fetchFullPost();
  }

  Future<void> _fetchFullPost() async {
    final report = widget.report;
    if (report.contentType != ReportContentType.post || report.channelId == null || report.contentId == null) {
      setState(() => _isLoadingPost = false);
      return;
    }

    try {
      final doc = await FirebaseFirestore.instance
          .collection('forum_channels')
          .doc(report.channelId)
          .collection('posts')
          .doc(report.contentId)
          .get();

      if (mounted) {
        if (doc.exists) {
          setState(() {
            _fullPostData = doc.data();
            _isLoadingPost = false;
          });
        } else {
          setState(() {
            _postLoadError = 'Gönderi bulunamadı (silinmiş olabilir)';
            _isLoadingPost = false;
          });
        }
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          _postLoadError = 'Gönderi yüklenemedi: $e';
          _isLoadingPost = false;
        });
      }
    }
  }

  Color get _reasonColor {
    switch (widget.report.reason) {
      case ReportReason.spam: return Colors.orange;
      case ReportReason.harassment: return Colors.red;
      case ReportReason.inappropriate: return Colors.red.shade700;
      case ReportReason.misinformation: return Colors.amber.shade700;
      case ReportReason.other: return Colors.grey;
    }
  }

  IconData get _contentTypeIcon {
    switch (widget.report.contentType) {
      case ReportContentType.post: return Icons.article;
      case ReportContentType.comment: return Icons.comment;
      case ReportContentType.user: return Icons.person;
    }
  }

  Future<void> _handleAction(String action) async {
    String? adminNote;
    int? banDays;

    if (action == 'ban') {
      final result = await _showBanDialog();
      if (result == null) return;
      banDays = result['days'] as int;
      adminNote = result['reason'] as String?;
    } else if (action == 'warn' || action == 'delete') {
      adminNote = await _showNoteDialog(
        action == 'warn' ? 'Uyarı Mesajı' : 'Silme Nedeni',
      );
      if (adminNote == null) return;
    } else if (action == 'dismiss') {
      final confirmed = await showDialog<bool>(
        context: context,
        builder: (ctx) => AlertDialog(
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
          title: const Text('Şikayeti Reddet'),
          content: const Text('Bu şikayeti geçersiz olarak işaretlemek istediğinize emin misiniz?'),
          actions: [
            TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('İptal')),
            TextButton(
              onPressed: () => Navigator.pop(ctx, true),
              child: Text('Reddet', style: TextStyle(color: Colors.red.shade700)),
            ),
          ],
        ),
      );
      if (confirmed != true) return;
    }

    setState(() => _isProcessing = true);

    try {
      await ref.read(adminRepositoryProvider).handleReport(
        reportId: widget.report.id,
        action: action,
        adminNote: adminNote,
        banDays: banDays,
      );

      if (mounted) {
        Navigator.pop(context);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(_actionSuccessText(action)),
            backgroundColor: Colors.green,
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Hata: $e'), backgroundColor: Colors.red),
        );
      }
    } finally {
      if (mounted) setState(() => _isProcessing = false);
    }
  }

  String _actionSuccessText(String action) {
    switch (action) {
      case 'delete': return 'İçerik silindi ve şikayet çözüldü';
      case 'ban': return 'Kullanıcı banlandı ve şikayet çözüldü';
      case 'warn': return 'Uyarı gönderildi ve şikayet çözüldü';
      case 'dismiss': return 'Şikayet reddedildi';
      default: return 'İşlem tamamlandı';
    }
  }

  Future<Map<String, dynamic>?> _showBanDialog() {
    int selectedDays = 7;
    final reasonController = TextEditingController();

    return showDialog<Map<String, dynamic>>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setDialogState) => AlertDialog(
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
          title: Row(
            children: [
              Icon(Icons.block, color: Colors.red.shade700, size: 22),
              const SizedBox(width: 8),
              const Text('Kullanıcıyı Banla'),
            ],
          ),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text('Ban süresi:', style: TextStyle(fontWeight: FontWeight.w600, fontSize: 13)),
              const SizedBox(height: 8),
              Wrap(
                spacing: 6,
                runSpacing: 6,
                children: [1, 3, 7, 14, 30, 90].map((days) {
                  final label = days >= 30 ? '${days ~/ 30} ay' : '$days gün';
                  return ChoiceChip(
                    label: Text(label, style: const TextStyle(fontSize: 12)),
                    selected: selectedDays == days,
                    onSelected: (sel) {
                      if (sel) setDialogState(() => selectedDays = days);
                    },
                    selectedColor: Colors.red.shade100,
                  );
                }).toList(),
              ),
              const SizedBox(height: 16),
              TextField(
                controller: reasonController,
                decoration: InputDecoration(
                  labelText: 'Ban sebebi (opsiyonel)',
                  border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
                  contentPadding: const EdgeInsets.all(12),
                ),
                maxLines: 2,
              ),
            ],
          ),
          actions: [
            TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('İptal')),
            ElevatedButton(
              onPressed: () => Navigator.pop(ctx, {
                'days': selectedDays,
                'reason': reasonController.text.isEmpty ? null : reasonController.text,
              }),
              style: ElevatedButton.styleFrom(backgroundColor: Colors.red, foregroundColor: Colors.white),
              child: Text('$selectedDays gün banla'),
            ),
          ],
        ),
      ),
    );
  }

  Future<String?> _showNoteDialog(String title) {
    final controller = TextEditingController();
    return showDialog<String>(
      context: context,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: Text(title),
        content: TextField(
          controller: controller,
          decoration: InputDecoration(
            hintText: 'Açıklama yazın...',
            border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
            contentPadding: const EdgeInsets.all(12),
          ),
          maxLines: 3,
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('İptal')),
          ElevatedButton(
            onPressed: () => Navigator.pop(ctx, controller.text),
            child: const Text('Tamam'),
          ),
        ],
      ),
    );
  }

  Widget _buildFullContentSection(Report report) {
    // Loading state
    if (_isLoadingPost) {
      return Container(
        width: double.infinity,
        padding: const EdgeInsets.all(24),
        decoration: BoxDecoration(
          color: Colors.grey.shade50,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: Colors.grey.shade200),
        ),
        child: const Center(
          child: Column(
            children: [
              CircularProgressIndicator(strokeWidth: 2),
              SizedBox(height: 10),
              Text('Gönderi yükleniyor...', style: TextStyle(fontSize: 12, color: AppColors.textSecondary)),
            ],
          ),
        ),
      );
    }

    // Error or post not found — fallback to preview
    if (_postLoadError != null || _fullPostData == null) {
      return Container(
        width: double.infinity,
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: _postLoadError != null ? Colors.red.shade50 : Colors.grey.shade50,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: _postLoadError != null ? Colors.red.shade200 : Colors.grey.shade200),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            if (_postLoadError != null) ...[
              Row(
                children: [
                  Icon(Icons.warning_amber, size: 16, color: Colors.red.shade400),
                  const SizedBox(width: 6),
                  Expanded(
                    child: Text(_postLoadError!, style: TextStyle(fontSize: 12, color: Colors.red.shade700)),
                  ),
                ],
              ),
              const SizedBox(height: 8),
            ],
            if (report.contentPreview != null) ...[
              Row(
                children: [
                  Icon(Icons.format_quote, size: 16, color: Colors.grey.shade400),
                  const SizedBox(width: 6),
                  Text('Kayıtlı Önizleme', style: TextStyle(fontSize: 11, fontWeight: FontWeight.w600, color: Colors.grey.shade500)),
                ],
              ),
              const SizedBox(height: 6),
              Text(report.contentPreview!, style: const TextStyle(fontSize: 14, height: 1.4)),
            ],
          ],
        ),
      );
    }

    // ── Full Post Embed ──
    final data = _fullPostData!;
    final title = data['title'] as String? ?? '';
    final content = data['content'] as String? ?? '';
    final authorName = data['authorName'] as String? ?? 'Bilinmeyen';
    final imageUrl = data['imageUrl'] as String?;
    final imageStatus = data['imageStatus'] as String?;
    final createdAt = (data['createdAt'] as Timestamp?)?.toDate();
    final upvotes = data['upvotes'] as int? ?? 0;
    final downvotes = data['downvotes'] as int? ?? 0;
    final commentCount = data['commentCount'] as int? ?? 0;

    return Container(
      width: double.infinity,
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: Colors.grey.shade200),
        boxShadow: [
          BoxShadow(color: Colors.black.withOpacity(0.03), blurRadius: 8, offset: const Offset(0, 2)),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Post header
          Padding(
            padding: const EdgeInsets.fromLTRB(14, 14, 14, 0),
            child: Row(
              children: [
                CircleAvatar(
                  radius: 16,
                  backgroundColor: Colors.blue.shade100,
                  child: Icon(Icons.person, size: 16, color: Colors.blue.shade800),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(authorName, style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 13)),
                      if (createdAt != null)
                        Text(
                          DateFormat('dd MMM yyyy, HH:mm').format(createdAt),
                          style: TextStyle(fontSize: 11, color: Colors.grey.shade500),
                        ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 10),

          // Title
          if (title.isNotEmpty)
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 14),
              child: Text(title, style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold, height: 1.3)),
            ),

          // Full content
          if (content.isNotEmpty) ...[
            const SizedBox(height: 8),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 14),
              child: Text(content, style: TextStyle(fontSize: 14, color: Colors.grey.shade800, height: 1.5)),
            ),
          ],

          // Image
          if (imageStatus == 'approved' && imageUrl != null) ...[
            const SizedBox(height: 12),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 14),
              child: ClipRRect(
                borderRadius: BorderRadius.circular(10),
                child: Image.network(
                  imageUrl,
                  width: double.infinity,
                  fit: BoxFit.cover,
                  loadingBuilder: (context, child, progress) {
                    if (progress == null) return child;
                    return Container(
                      height: 150,
                      color: Colors.grey.shade100,
                      child: const Center(child: CircularProgressIndicator(strokeWidth: 2)),
                    );
                  },
                  errorBuilder: (context, error, stack) => Container(
                    height: 80,
                    color: Colors.grey.shade100,
                    child: const Center(child: Icon(Icons.broken_image, color: Colors.grey)),
                  ),
                ),
              ),
            ),
          ],

          // Stats footer
          const SizedBox(height: 10),
          Padding(
            padding: const EdgeInsets.fromLTRB(14, 0, 14, 14),
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
              decoration: BoxDecoration(
                color: Colors.grey.shade50,
                borderRadius: BorderRadius.circular(10),
              ),
              child: Row(
                children: [
                  Icon(Icons.thumb_up_alt_outlined, size: 14, color: Colors.green.shade600),
                  const SizedBox(width: 4),
                  Text('$upvotes', style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: Colors.green.shade600)),
                  const SizedBox(width: 12),
                  Icon(Icons.thumb_down_alt_outlined, size: 14, color: Colors.red.shade400),
                  const SizedBox(width: 4),
                  Text('$downvotes', style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: Colors.red.shade400)),
                  const SizedBox(width: 12),
                  Icon(Icons.chat_bubble_outline, size: 14, color: Colors.grey.shade500),
                  const SizedBox(width: 4),
                  Text('$commentCount yorum', style: TextStyle(fontSize: 12, color: Colors.grey.shade600)),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final report = widget.report;
    final dateFormatted = DateFormat('dd MMM yyyy, HH:mm').format(report.createdAt);

    return DraggableScrollableSheet(
      initialChildSize: 0.85,
      minChildSize: 0.5,
      maxChildSize: 0.95,
      builder: (_, scrollController) => Container(
        decoration: const BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
        ),
        child: Column(
          children: [
            // Handle
            Container(
              margin: const EdgeInsets.only(top: 12),
              width: 40,
              height: 4,
              decoration: BoxDecoration(color: Colors.grey.shade300, borderRadius: BorderRadius.circular(2)),
            ),

            // Content
            Expanded(
              child: ListView(
                controller: scrollController,
                padding: const EdgeInsets.all(20),
                children: [
                  // ── Header ──
                  Row(
                    children: [
                      Container(
                        padding: const EdgeInsets.all(12),
                        decoration: BoxDecoration(
                          color: _reasonColor.withOpacity(0.1),
                          borderRadius: BorderRadius.circular(14),
                        ),
                        child: Icon(_contentTypeIcon, color: _reasonColor, size: 28),
                      ),
                      const SizedBox(width: 14),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'Şikayet #${report.id.substring(0, 8).toUpperCase()}',
                              style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                            ),
                            const SizedBox(height: 2),
                            Text(dateFormatted, style: const TextStyle(fontSize: 13, color: AppColors.textSecondary)),
                          ],
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 20),

                  // ── Badges Row ──
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: [
                      _Badge(label: report.reason.label, color: _reasonColor, icon: Icons.warning_amber_rounded),
                      _Badge(label: report.contentType.label, color: Colors.blueGrey, icon: _contentTypeIcon),
                      _Badge(label: report.status.label, color: Colors.amber.shade700, icon: Icons.pending),
                    ],
                  ),
                  const SizedBox(height: 24),

                  // ── Bildirilen Kullanıcı ──
                  _SectionTitle(title: 'Bildirilen Kullanıcı', icon: Icons.person_outline),
                  const SizedBox(height: 8),
                  _InfoCard(
                    children: [
                      _InfoRow(
                        label: 'Kullanıcı Adı',
                        value: report.reportedUsername != null ? '@${report.reportedUsername}' : 'Bilinmiyor',
                        icon: Icons.alternate_email,
                      ),
                      _InfoRow(
                        label: 'Kullanıcı ID',
                        value: report.reportedUserId,
                        icon: Icons.fingerprint,
                        isMonospace: true,
                      ),
                    ],
                  ),
                  const SizedBox(height: 20),

                  // ── Bildiren Kullanıcı ──
                  _SectionTitle(title: 'Bildiren Kullanıcı', icon: Icons.flag_outlined),
                  const SizedBox(height: 8),
                  _InfoCard(
                    children: [
                      _InfoRow(
                        label: 'Bildiren ID',
                        value: report.reporterUserId,
                        icon: Icons.fingerprint,
                        isMonospace: true,
                      ),
                    ],
                  ),
                  const SizedBox(height: 20),

                  // ── İçerik Bilgileri ──
                  _SectionTitle(title: 'İçerik Bilgileri', icon: Icons.info_outline),
                  const SizedBox(height: 8),
                  _InfoCard(
                    children: [
                      if (report.channelId != null)
                        _InfoRow(label: 'Kanal ID', value: report.channelId!, icon: Icons.tag, isMonospace: true),
                      if (report.contentId != null)
                        _InfoRow(label: 'İçerik ID', value: report.contentId!, icon: Icons.article_outlined, isMonospace: true),
                      if (report.postId != null)
                        _InfoRow(label: 'Gönderi ID', value: report.postId!, icon: Icons.message_outlined, isMonospace: true),
                    ],
                  ),
                  const SizedBox(height: 20),

                  // ── Şikayet Edilen İçerik (Tam Gönderi) ──
                  _SectionTitle(title: 'Şikayet Edilen İçerik', icon: Icons.visibility_outlined),
                  const SizedBox(height: 8),
                  _buildFullContentSection(report),

                  // ── Kullanıcı Açıklaması ──
                  if (report.description != null && report.description!.isNotEmpty) ...[
                    _SectionTitle(title: 'Şikayetçi Açıklaması', icon: Icons.chat_bubble_outline),
                    const SizedBox(height: 8),
                    Container(
                      width: double.infinity,
                      padding: const EdgeInsets.all(16),
                      decoration: BoxDecoration(
                        color: const Color(0xFFFFF7ED),
                        borderRadius: BorderRadius.circular(14),
                        border: Border.all(color: Colors.orange.shade200),
                      ),
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Icon(Icons.format_quote, color: Colors.orange.shade300, size: 20),
                          const SizedBox(width: 10),
                          Expanded(
                            child: Text(
                              report.description!,
                              style: TextStyle(
                                fontSize: 14,
                                fontStyle: FontStyle.italic,
                                color: Colors.orange.shade900,
                                height: 1.4,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 20),
                  ],

                  const SizedBox(height: 20),
                ],
              ),
            ),

            // ── Action Buttons (Fixed Bottom) ──
            Container(
              padding: EdgeInsets.fromLTRB(16, 12, 16, MediaQuery.of(context).padding.bottom + 16),
              decoration: BoxDecoration(
                color: Colors.white,
                boxShadow: [
                  BoxShadow(color: Colors.black.withOpacity(0.06), blurRadius: 10, offset: const Offset(0, -4)),
                ],
              ),
              child: _isProcessing
                  ? const Center(child: Padding(padding: EdgeInsets.all(10), child: CircularProgressIndicator(strokeWidth: 2)))
                  : Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Row(
                          children: [
                            Expanded(
                              child: _LargeActionButton(
                                label: 'İçeriği Sil',
                                icon: Icons.delete_outline,
                                color: Colors.red,
                                onTap: () => _handleAction('delete'),
                              ),
                            ),
                            const SizedBox(width: 8),
                            Expanded(
                              child: _LargeActionButton(
                                label: 'Kullanıcıyı Banla',
                                icon: Icons.block,
                                color: Colors.red.shade800,
                                onTap: () => _handleAction('ban'),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 8),
                        Row(
                          children: [
                            Expanded(
                              child: _LargeActionButton(
                                label: 'Uyarı Gönder',
                                icon: Icons.warning_amber,
                                color: Colors.orange,
                                onTap: () => _handleAction('warn'),
                              ),
                            ),
                            const SizedBox(width: 8),
                            Expanded(
                              child: _LargeActionButton(
                                label: 'Şikayeti Reddet',
                                icon: Icons.close,
                                color: Colors.grey,
                                onTap: () => _handleAction('dismiss'),
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
            ),
          ],
        ),
      ),
    );
  }
}

// ─── Helper Widgets ───

class _SectionTitle extends StatelessWidget {
  final String title;
  final IconData icon;
  const _SectionTitle({required this.title, required this.icon});

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Icon(icon, size: 18, color: const Color(0xFF7C3AED)),
        const SizedBox(width: 8),
        Text(
          title,
          style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w700, color: AppColors.textPrimary),
        ),
      ],
    );
  }
}

class _Badge extends StatelessWidget {
  final String label;
  final Color color;
  final IconData icon;
  const _Badge({required this.label, required this.color, required this.icon});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      decoration: BoxDecoration(
        color: color.withOpacity(0.1),
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: color.withOpacity(0.2)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 14, color: color),
          const SizedBox(width: 5),
          Text(label, style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: color)),
        ],
      ),
    );
  }
}

class _InfoCard extends StatelessWidget {
  final List<Widget> children;
  const _InfoCard({required this.children});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Colors.grey.shade50,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: Colors.grey.shade200),
      ),
      child: Column(
        children: children.expand((w) sync* {
          yield w;
          if (w != children.last) {
            yield Divider(height: 16, color: Colors.grey.shade200);
          }
        }).toList(),
      ),
    );
  }
}

class _InfoRow extends StatelessWidget {
  final String label;
  final String value;
  final IconData icon;
  final bool isMonospace;
  const _InfoRow({required this.label, required this.value, required this.icon, this.isMonospace = false});

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Icon(icon, size: 16, color: Colors.grey.shade500),
        const SizedBox(width: 8),
        Text(label, style: TextStyle(fontSize: 12, color: Colors.grey.shade600)),
        const Spacer(),
        Flexible(
          child: Text(
            value,
            style: TextStyle(
              fontSize: 13,
              fontWeight: FontWeight.w600,
              fontFamily: isMonospace ? 'monospace' : null,
            ),
            overflow: TextOverflow.ellipsis,
            textAlign: TextAlign.end,
          ),
        ),
      ],
    );
  }
}

class _LargeActionButton extends StatelessWidget {
  final String label;
  final IconData icon;
  final Color color;
  final VoidCallback onTap;
  const _LargeActionButton({required this.label, required this.icon, required this.color, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return Material(
      color: color.withOpacity(0.08),
      borderRadius: BorderRadius.circular(12),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(12),
        child: Container(
          padding: const EdgeInsets.symmetric(vertical: 14),
          alignment: Alignment.center,
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(icon, size: 18, color: color),
              const SizedBox(width: 6),
              Text(label, style: TextStyle(fontSize: 13, fontWeight: FontWeight.w700, color: color)),
            ],
          ),
        ),
      ),
    );
  }
}
