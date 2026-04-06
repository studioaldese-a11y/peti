import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../auth/data/auth_repository.dart';
import '../data/firebase_community_repository.dart';

class NotificationsScreen extends ConsumerWidget {
  final VoidCallback? onBack;
  const NotificationsScreen({super.key, this.onBack});

  static const Color _primaryOrange = Color(0xFFEC5B13);

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final user = ref.watch(authStateChangesProvider).value;

    if (user == null) {
      return Scaffold(
        appBar: _buildAppBar(context),
        body: const Center(child: Text('Giriş yapmanız gerekiyor')),
      );
    }

    return Scaffold(
      appBar: _buildAppBar(context),
      body: StreamBuilder<QuerySnapshot>(
        stream: ref.read(communityRepositoryProvider).watchNotifications(user.uid),
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(
              child: CircularProgressIndicator(color: _primaryOrange),
            );
          }

          final docs = snapshot.data?.docs ?? [];

          if (docs.isEmpty) {
            return Center(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(Icons.notifications_off_outlined, size: 64, color: Colors.grey[300]),
                  const SizedBox(height: 12),
                  Text(
                    'Henüz bildiriminiz yok',
                    style: TextStyle(color: Colors.grey[500], fontSize: 16),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    'Son 1 ay içindeki bildirimleriniz burada görünür',
                    style: TextStyle(color: Colors.grey[400], fontSize: 13),
                  ),
                ],
              ),
            );
          }

          return ListView.separated(
            padding: const EdgeInsets.symmetric(vertical: 8),
            itemCount: docs.length,
            separatorBuilder: (_, __) => Divider(height: 1, color: Colors.grey[100]),
            itemBuilder: (context, index) {
              final doc = docs[index];
              final data = doc.data() as Map<String, dynamic>;
              final isRead = data['read'] == true;
              final type = data['type'] as String? ?? '';
              final title = data['title'] as String? ?? '';
              final message = data['message'] as String? ?? '';
              final createdAt = (data['createdAt'] as Timestamp?)?.toDate();

              return InkWell(
                onTap: () async {
                  // Okundu olarak işaretle
                  if (!isRead) {
                    ref.read(communityRepositoryProvider).markNotificationRead(user.uid, doc.id);
                  }

                  final postId = data['postId'] as String?;
                  final channelId = data['channelId'] as String?;
                  final fromUserId = data['fromUserId'] as String?;

                  // Takipçi bildirimi → kullanıcı profiline git
                  if (type == 'new_follower' && fromUserId != null) {
                    context.push('/community/user/$fromUserId');
                    return;
                  }

                  // Gönderi bildirimleri → gönderiyi getir ve detaya git
                  if (postId != null && channelId != null) {
                    // Loading göster
                    showDialog(
                      context: context,
                      barrierDismissible: false,
                      builder: (_) => const Center(child: CircularProgressIndicator(color: _primaryOrange)),
                    );

                    try {
                      final post = await ref.read(communityRepositoryProvider).getPost(channelId, postId);
                      if (context.mounted) Navigator.pop(context); // Loading kapat

                      if (post != null && context.mounted) {
                        context.push('/community/channel/$channelId/post', extra: post);
                      } else if (context.mounted) {
                        ScaffoldMessenger.of(context).showSnackBar(
                          const SnackBar(
                            content: Text('Bu gönderi silinmiş.'),
                            backgroundColor: Colors.red,
                          ),
                        );
                      }
                    } catch (e) {
                      if (context.mounted) Navigator.pop(context);
                      if (context.mounted) {
                        ScaffoldMessenger.of(context).showSnackBar(
                          SnackBar(content: Text('Gönderi yüklenemedi: $e')),
                        );
                      }
                    }
                  }
                },
                child: Container(
                  color: isRead ? Colors.white : _primaryOrange.withOpacity(0.04),
                  padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      // Icon
                      Container(
                        width: 42,
                        height: 42,
                        decoration: BoxDecoration(
                          color: _getNotifColor(type).withOpacity(0.12),
                          shape: BoxShape.circle,
                        ),
                        child: Icon(
                          _getNotifIcon(type),
                          color: _getNotifColor(type),
                          size: 20,
                        ),
                      ),
                      const SizedBox(width: 12),
                      // Content
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              title,
                              style: TextStyle(
                                fontSize: 14,
                                fontWeight: isRead ? FontWeight.w500 : FontWeight.w700,
                                color: const Color(0xFF0F172A),
                              ),
                            ),
                            const SizedBox(height: 3),
                            Text(
                              message,
                              style: TextStyle(
                                fontSize: 13,
                                color: const Color(0xFF64748B),
                              ),
                            ),
                            if (createdAt != null) ...[
                              const SizedBox(height: 4),
                              Text(
                                _formatTimeAgo(createdAt),
                                style: TextStyle(
                                  fontSize: 11,
                                  color: Colors.grey[400],
                                ),
                              ),
                            ],
                          ],
                        ),
                      ),
                      // Unread indicator
                      if (!isRead)
                        Container(
                          width: 8,
                          height: 8,
                          margin: const EdgeInsets.only(top: 6),
                          decoration: const BoxDecoration(
                            color: _primaryOrange,
                            shape: BoxShape.circle,
                          ),
                        ),
                    ],
                  ),
                ),
              );
            },
          );
        },
      ),
    );
  }

  AppBar _buildAppBar(BuildContext context) {
    return AppBar(
      automaticallyImplyLeading: false,
      leading: onBack != null
          ? IconButton(
              icon: const Icon(Icons.arrow_back),
              onPressed: onBack,
            )
          : null,
      title: const Text(
        'Gelen Kutusu',
        style: TextStyle(fontWeight: FontWeight.bold, fontSize: 18),
      ),
    );
  }

  IconData _getNotifIcon(String type) {
    switch (type) {
      case 'post_like':
        return Icons.favorite;
      case 'post_comment':
        return Icons.chat_bubble;
      case 'comment_like':
        return Icons.thumb_up;
      case 'new_follower':
        return Icons.person_add;
      case 'image_approved':
        return Icons.check_circle;
      case 'image_rejected':
        return Icons.cancel;
      default:
        return Icons.notifications;
    }
  }

  Color _getNotifColor(String type) {
    switch (type) {
      case 'post_like':
      case 'comment_like':
        return _primaryOrange;
      case 'post_comment':
        return Colors.blue;
      case 'new_follower':
        return Colors.green;
      case 'image_approved':
        return Colors.green;
      case 'image_rejected':
        return Colors.red;
      default:
        return Colors.grey;
    }
  }

  String _formatTimeAgo(DateTime date) {
    final diff = DateTime.now().difference(date);
    if (diff.inMinutes < 1) return 'Az önce';
    if (diff.inMinutes < 60) return '${diff.inMinutes} dk önce';
    if (diff.inHours < 24) return '${diff.inHours} saat önce';
    if (diff.inDays < 7) return '${diff.inDays} gün önce';
    if (diff.inDays < 30) return '${(diff.inDays / 7).floor()} hafta önce';
    return '${(diff.inDays / 30).floor()} ay önce';
  }
}
