import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../admin/domain/report_model.dart';
export '../../../admin/domain/report_model.dart' show ReportContentType;
import '../../../admin/data/admin_repository.dart';
import '../../../auth/data/auth_repository.dart';

/// Şikayet oluşturma dialog'u — post, comment veya user'ı şikayet etmek için
class ReportDialog extends ConsumerStatefulWidget {
  final ReportContentType contentType;
  final String? contentId;
  final String? channelId;
  final String? postId;
  final String reportedUserId;
  final String? reportedUsername;
  final String? contentPreview;

  const ReportDialog({
    super.key,
    required this.contentType,
    this.contentId,
    this.channelId,
    this.postId,
    required this.reportedUserId,
    this.reportedUsername,
    this.contentPreview,
  });

  /// Kolay kullanım için static show metodu
  static Future<void> show(
    BuildContext context, {
    required ReportContentType contentType,
    String? contentId,
    String? channelId,
    String? postId,
    required String reportedUserId,
    String? reportedUsername,
    String? contentPreview,
  }) {
    return showDialog(
      context: context,
      builder: (_) => ReportDialog(
        contentType: contentType,
        contentId: contentId,
        channelId: channelId,
        postId: postId,
        reportedUserId: reportedUserId,
        reportedUsername: reportedUsername,
        contentPreview: contentPreview,
      ),
    );
  }

  @override
  ConsumerState<ReportDialog> createState() => _ReportDialogState();
}

class _ReportDialogState extends ConsumerState<ReportDialog> {
  ReportReason? _selectedReason;
  final _descriptionController = TextEditingController();
  bool _isSubmitting = false;

  @override
  void dispose() {
    _descriptionController.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (_selectedReason == null) return;

    final currentUser = ref.read(firebaseAuthProvider).currentUser;
    if (currentUser == null) return;

    setState(() => _isSubmitting = true);

    try {
      final report = Report(
        id: '',
        reporterUserId: currentUser.uid,
        reportedUserId: widget.reportedUserId,
        contentType: widget.contentType,
        contentId: widget.contentId,
        channelId: widget.channelId,
        postId: widget.postId,
        reason: _selectedReason!,
        description: _descriptionController.text.isEmpty ? null : _descriptionController.text,
        createdAt: DateTime.now(),
        contentPreview: widget.contentPreview,
        reportedUsername: widget.reportedUsername,
      );

      await ref.read(adminRepositoryProvider).createReport(report);

      if (mounted) {
        Navigator.pop(context);
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Şikayetiniz iletildi. Teşekkürler!'),
            backgroundColor: Colors.green,
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Şikayet gönderilemedi: $e'), backgroundColor: Colors.red),
        );
      }
    } finally {
      if (mounted) setState(() => _isSubmitting = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    const primaryOrange = Color(0xFFF48C25);

    return Dialog(
      backgroundColor: Colors.white,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      insetPadding: const EdgeInsets.symmetric(horizontal: 20, vertical: 24),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // ─── Header ───────────────────────────
          Padding(
            padding: const EdgeInsets.fromLTRB(24, 20, 16, 0),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  'İçeriği Şikayet Et',
                  style: TextStyle(
                    fontSize: 20,
                    fontWeight: FontWeight.bold,
                    color: const Color(0xFF0F172A),
                  ),
                ),
                IconButton(
                  onPressed: () => Navigator.pop(context),
                  icon: Icon(
                    Icons.close,
                    color: Colors.grey[500],
                  ),
                ),
              ],
            ),
          ),

          // ─── Body ─────────────────────────────
          Padding(
            padding: const EdgeInsets.fromLTRB(24, 20, 24, 0),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Reason label
                Text(
                  'Şikayet Nedeni',
                  style: TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w600,
                    color: const Color(0xFF334155),
                  ),
                ),
                const SizedBox(height: 12),

                // Reason selection pills
                ...ReportReason.values.map((reason) => Padding(
                  padding: const EdgeInsets.only(bottom: 8),
                  child: GestureDetector(
                    onTap: () => setState(() => _selectedReason = reason),
                    child: Container(
                      width: double.infinity,
                      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
                      decoration: BoxDecoration(
                        color: _selectedReason == reason
                            ? primaryOrange.withOpacity(0.05)
                            : (const Color(0xFFF8FAFC)),
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(
                          color: _selectedReason == reason
                              ? primaryOrange
                              : (const Color(0xFFE2E8F0)),
                          width: _selectedReason == reason ? 2 : 1,
                        ),
                      ),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Text(
                            reason.label,
                            style: TextStyle(
                              fontSize: 14,
                              fontWeight: _selectedReason == reason
                                  ? FontWeight.bold
                                  : FontWeight.w500,
                              color: _selectedReason == reason
                                  ? (const Color(0xFF0F172A))
                                  : (const Color(0xFF334155)),
                            ),
                          ),
                          // Radio circle
                          Container(
                            width: 20,
                            height: 20,
                            decoration: BoxDecoration(
                              shape: BoxShape.circle,
                              border: Border.all(
                                color: _selectedReason == reason
                                    ? primaryOrange
                                    : (const Color(0xFFCBD5E1)),
                                width: _selectedReason == reason ? 5 : 2,
                              ),
                              color: _selectedReason == reason ? Colors.white : Colors.transparent,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                )),

                const SizedBox(height: 16),

                // Description label
                Text(
                  'Ek Açıklama',
                  style: TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w600,
                    color: const Color(0xFF334155),
                  ),
                ),
                const SizedBox(height: 8),

                // Description field
                TextField(
                  controller: _descriptionController,
                  decoration: InputDecoration(
                    hintText: 'Lütfen daha fazla detay verin...',
                    hintStyle: TextStyle(
                      fontSize: 14,
                      color: const Color(0xFF94A3B8),
                    ),
                    filled: true,
                    fillColor: const Color(0xFFF8FAFC),
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12),
                      borderSide: BorderSide(color: const Color(0xFFE2E8F0)),
                    ),
                    enabledBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12),
                      borderSide: BorderSide(color: const Color(0xFFE2E8F0)),
                    ),
                    focusedBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12),
                      borderSide: const BorderSide(color: primaryOrange, width: 2),
                    ),
                    contentPadding: const EdgeInsets.all(16),
                  ),
                  cursorColor: primaryOrange,
                  maxLines: 3,
                  maxLength: 300,
                  style: TextStyle(
                    fontSize: 14,
                    color: const Color(0xFF0F172A),
                  ),
                ),
              ],
            ),
          ),

          const SizedBox(height: 8),

          // ─── Footer ───────────────────────────
          Container(
            width: double.infinity,
            padding: const EdgeInsets.fromLTRB(24, 16, 24, 20),
            decoration: BoxDecoration(
              color: const Color(0xFFF8FAFC),
              borderRadius: const BorderRadius.vertical(bottom: Radius.circular(16)),
            ),
            child: Column(
              children: [
                // Submit button
                SizedBox(
                  width: double.infinity,
                  height: 48,
                  child: ElevatedButton(
                    onPressed: _selectedReason != null && !_isSubmitting ? _submit : null,
                    style: ElevatedButton.styleFrom(
                      backgroundColor: primaryOrange,
                      foregroundColor: Colors.white,
                      disabledBackgroundColor: primaryOrange.withOpacity(0.4),
                      disabledForegroundColor: Colors.white.withOpacity(0.7),
                      elevation: 2,
                      shadowColor: primaryOrange.withOpacity(0.3),
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                    ),
                    child: _isSubmitting
                        ? const SizedBox(
                            height: 20,
                            width: 20,
                            child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white),
                          )
                        : const Text('Gönder', style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
                  ),
                ),
                const SizedBox(height: 10),
                // Cancel button
                SizedBox(
                  width: double.infinity,
                  height: 48,
                  child: ElevatedButton(
                    onPressed: _isSubmitting ? null : () => Navigator.pop(context),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: const Color(0xFFE2E8F0),
                      foregroundColor: const Color(0xFF334155),
                      elevation: 0,
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                    ),
                    child: const Text('Vazgeç', style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
