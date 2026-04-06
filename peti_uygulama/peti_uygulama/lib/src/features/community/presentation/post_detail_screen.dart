import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../auth/data/auth_repository.dart';
import '../../auth/data/user_repository.dart';
import '../data/firebase_community_repository.dart';
import '../domain/community_providers.dart';
import '../domain/forum_models.dart';
import 'package:intl/intl.dart';
import 'channel_feed_screen.dart' show formatRelativeDate;
import 'widgets/vote_button_widget.dart';
import 'widgets/comment_tree_widget.dart';
import 'widgets/comment_reply_dialog.dart';
import 'widgets/save_post_button_widget.dart';
import 'widgets/report_dialog.dart';
import 'package:image_picker/image_picker.dart';

class PostDetailScreen extends ConsumerStatefulWidget {
  final ForumPost post;

  const PostDetailScreen({super.key, required this.post});

  @override
  ConsumerState<PostDetailScreen> createState() => _PostDetailScreenState();
}

class _PostDetailScreenState extends ConsumerState<PostDetailScreen> {
  final _commentController = TextEditingController();
  bool _isSending = false;
  File? _selectedCommentImage;
  final _imagePicker = ImagePicker();

  // Primary color from reference design
  static const Color _primaryOrange = Color(0xFFEC5B13);

  @override
  Widget build(BuildContext context) {
    final commentsAsync = ref.watch(commentsProvider((channelId: widget.post.channelId, postId: widget.post.id)));
    final activePet = ref.watch(activePetProvider);
    final user = ref.watch(authStateChangesProvider).value;
    final theme = Theme.of(context);

    return Scaffold(
      body: Column(
        children: [
          // â”€â”€â”€ Custom AppBar â”€â”€â”€
          _buildAppBar(context),

          // â”€â”€â”€ Scrollable Content â”€â”€â”€
          Expanded(
            child: SingleChildScrollView(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // Author Info
                  _buildAuthorCard(context),

                  // Post Content
                  _buildPostContent(context),

                  // Post Image
                  _buildPostImage(),

                  // Interaction Bar
                  _buildInteractionBar(context, user),

                  // Comments Section
                  _buildCommentsSection(context, commentsAsync, user, activePet),

                  // Bottom spacing for input area
                  const SizedBox(height: 80),
                ],
              ),
            ),
          ),

          // --- Fixed Bottom Comment Input ---
          _buildCommentInput(context, user, activePet),
        ],
      ),
    );
  }

  // =============================================
  // AppBar
  // =============================================
  Widget _buildAppBar(BuildContext context) {
    return Container(
      padding: EdgeInsets.only(top: MediaQuery.of(context).padding.top),
      decoration: BoxDecoration(
        color: Colors.white,
        border: Border(
          bottom: BorderSide(
            color: Colors.grey.shade200,
          ),
        ),
      ),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 4),
        child: Row(
          children: [
            IconButton(
              onPressed: () => context.pop(),
              icon: Icon(
                Icons.arrow_back,
                color: Colors.grey.shade700,
              ),
              style: IconButton.styleFrom(
                shape: const CircleBorder(),
              ),
            ),
            const SizedBox(width: 8),
            Expanded(
              child: Text(
                'Gönderi Detayları',
                style: TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.w700,
                  color: const Color(0xFF1E293B),
                ),
              ),
            ),
            Consumer(
              builder: (context, ref, _) {
                final user = ref.watch(authStateChangesProvider).value;
                final isOwner = user != null && user.uid == widget.post.userId;
                return PopupMenuButton<String>(
                  icon: Icon(
                    Icons.more_horiz,
                    color: const Color(0xFF64748B),
                  ),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                  color: Colors.white,
                  onSelected: (value) async {
                    if (value == 'report') {
                      ReportDialog.show(
                        context,
                        contentType: ReportContentType.post,
                        contentId: widget.post.id,
                        channelId: widget.post.channelId,
                        reportedUserId: widget.post.userId,
                        reportedUsername: widget.post.displayName,
                        contentPreview: widget.post.title,
                      );
                    } else if (value == 'delete' && user != null) {
                      final confirmed = await showDialog<bool>(
                        context: context,
                        builder: (dCtx) => AlertDialog(
                          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                          title: const Text('Gönderiyi Sil', style: TextStyle(fontWeight: FontWeight.bold)),
                          content: const Text('Bu gönderi kalıcı olarak silinecek. Devam etmek istiyor musunuz?'),
                          actions: [
                            TextButton(
                              onPressed: () => Navigator.pop(dCtx, false),
                              child: Text('İptal', style: TextStyle(color: Colors.grey[600])),
                            ),
                            ElevatedButton(
                              onPressed: () => Navigator.pop(dCtx, true),
                              style: ElevatedButton.styleFrom(
                                backgroundColor: Colors.red,
                                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                              ),
                              child: const Text('Sil', style: TextStyle(color: Colors.white)),
                            ),
                          ],
                        ),
                      );
                      if (confirmed == true && mounted) {
                        try {
                          await ref.read(communityRepositoryProvider).deletePost(
                            widget.post.channelId, widget.post.id, user.uid,
                          );
                          if (mounted) {
                            ScaffoldMessenger.of(context).showSnackBar(
                              const SnackBar(content: Text('Gönderi silindi')),
                            );
                            context.pop();
                          }
                        } catch (e) {
                          if (mounted) {
                            ScaffoldMessenger.of(context).showSnackBar(
                              SnackBar(content: Text('Silinemedi: $e')),
                            );
                          }
                        }
                      }
                    }
                  },
                  itemBuilder: (context) => [
                    PopupMenuItem<String>(
                      value: 'report',
                      child: Row(
                        children: [
                          Icon(Icons.flag_outlined, size: 20, color: Colors.orange),
                          const SizedBox(width: 12),
                          Text('Gönderiyi Şikayet Et', style: TextStyle(fontWeight: FontWeight.w600)),
                        ],
                      ),
                    ),
                    if (isOwner)
                      PopupMenuItem<String>(
                        value: 'delete',
                        child: Row(
                          children: [
                            Icon(Icons.delete_outline, size: 20, color: Colors.red),
                            const SizedBox(width: 12),
                            Text('Gönderiyi Sil', style: TextStyle(color: Colors.red, fontWeight: FontWeight.w600)),
                          ],
                        ),
                      ),
                  ],
                );
              },
            ),
          ],
        ),
      ),
    );
  }

  // =============================================
  // Author Card
  // =============================================
  Widget _buildAuthorCard(BuildContext context) {
    return InkWell(
      onTap: () {
        if (!widget.post.isDeletedAccount) {
          context.push('/community/user/${widget.post.userId}');
        }
      },
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
        child: Row(
          children: [
            // Avatar with primary border
            Container(
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                border: Border.all(
                  color: _primaryOrange.withOpacity(0.2),
                  width: 2,
                ),
              ),
              child: CircleAvatar(
                radius: 24,
                backgroundColor: Colors.grey.shade200,
                backgroundImage: widget.post.petImageUrl != null
                    ? NetworkImage(widget.post.petImageUrl!)
                    : null,
                child: widget.post.petImageUrl == null
                    ? Icon(
                        widget.post.petId != null ? Icons.pets : Icons.person,
                        size: 22,
                        color: Colors.grey.shade600,
                      )
                    : null,
              ),
            ),
            const SizedBox(width: 12),
            // Name & date
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    widget.post.displayName,
                    style: TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.w700,
                      color: const Color(0xFF0F172A),
                    ),
                  ),
                  const SizedBox(height: 3),
                  Text(
                    '${formatRelativeDate(widget.post.createdAt)} • Peti Premium Üyesi',
                    style: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w500,
                      color: const Color(0xFF64748B),
                    ),
                  ),
                ],
              ),
            ),
            // Follow button
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 7),
              decoration: BoxDecoration(
                color: _primaryOrange.withOpacity(0.1),
                borderRadius: BorderRadius.circular(9999),
              ),
              child: Text(
                'Takip Et',
                style: TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w700,
                  color: _primaryOrange,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  // â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•
  // Post Content (Title + Body)
  // â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•
  Widget _buildPostContent(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Title
          Text(
            widget.post.title,
            style: TextStyle(
              fontSize: 24,
              fontWeight: FontWeight.w800,
              letterSpacing: -0.5,
              height: 1.2,
              color: const Color(0xFF0F172A),
            ),
          ),
          const SizedBox(height: 12),
          // Body
          if (widget.post.content.isNotEmpty)
            Text(
              widget.post.content,
              style: TextStyle(
                fontSize: 15,
                height: 1.6,
                fontWeight: FontWeight.w500,
                color: const Color(0xFF334155),
              ),
            ),
          const SizedBox(height: 16),
        ],
      ),
    );
  }

  // â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•
  // Post Image
  // â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•
  Widget _buildPostImage() {
    if (widget.post.imageStatus == null) return const SizedBox.shrink();

    if (widget.post.imageStatus == 'approved' && widget.post.imageUrl != null) {
      return GestureDetector(
        onTap: () {
          showDialog(
            context: context,
            builder: (ctx) => Dialog(
              insetPadding: EdgeInsets.zero,
              backgroundColor: Colors.black,
              child: Stack(
                children: [
                  Center(
                    child: InteractiveViewer(
                      child: Image.network(widget.post.imageUrl!),
                    ),
                  ),
                  Positioned(
                    top: 40,
                    right: 16,
                    child: IconButton(
                      icon: const Icon(Icons.close, color: Colors.white, size: 30),
                      onPressed: () => Navigator.pop(ctx),
                    ),
                  ),
                ],
              ),
            ),
          );
        },
        child: Container(
          width: double.infinity,
          color: Colors.grey.shade100,
          margin: const EdgeInsets.only(bottom: 4),
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxHeight: 400),
            child: Image.network(
              widget.post.imageUrl!,
              width: double.infinity,
              fit: BoxFit.cover,
              loadingBuilder: (context, child, progress) {
                if (progress == null) return child;
                return Container(
                  height: 200,
                  color: Colors.grey.shade100,
                  child: const Center(child: CircularProgressIndicator(strokeWidth: 2)),
                );
              },
              errorBuilder: (context, error, stack) => Container(
                height: 200,
                color: Colors.grey.shade100,
                child: Center(
                  child: Icon(Icons.broken_image, size: 48, color: Colors.grey.shade400),
                ),
              ),
            ),
          ),
        ),
      );
    } else if (widget.post.imageStatus == 'pending') {
      return Container(
        margin: const EdgeInsets.symmetric(horizontal: 16),
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: Colors.amber[50],
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: Colors.amber[200]!),
        ),
        child: Row(
          children: [
            SizedBox(width: 20, height: 20, child: CircularProgressIndicator(strokeWidth: 2, color: Colors.amber[700])),
            const SizedBox(width: 12),
            Expanded(
              child: Text(
                'Fotoğraf denetleniyor... Kısa bir süre sonra görüntülenecek.',
                style: TextStyle(color: Colors.amber[800], fontSize: 13),
              ),
            ),
          ],
        ),
      );
    } else if (widget.post.imageStatus == 'rejected') {
      return Container(
        margin: const EdgeInsets.symmetric(horizontal: 16),
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: Colors.red[50],
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: Colors.red[200]!),
        ),
        child: Row(
          children: [
            Icon(Icons.block, color: Colors.red[400]),
            const SizedBox(width: 12),
            Expanded(
              child: Text(
                'Bu fotoğraf topluluk kurallarına aykırı bulunduğu için kaldırıldı.',
                style: TextStyle(color: Colors.red[700], fontSize: 13),
              ),
            ),
          ],
        ),
      );
    }

    return const SizedBox.shrink();
  }

  // â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•
  // Interaction Bar
  // â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•
  Widget _buildInteractionBar(BuildContext context, user) {
    final netScore = widget.post.upvotes - widget.post.downvotes;
    final userVote = user != null ? widget.post.userVotes[user.uid] : null;
    final isLiked = userVote == 1;

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      decoration: BoxDecoration(
        border: Border(
          top: BorderSide(color: Colors.grey.shade100),
          bottom: BorderSide(color: Colors.grey.shade100),
        ),
      ),
      child: Row(
        children: [
          // Like pill container
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
            decoration: BoxDecoration(
              color: Colors.grey.shade100,
              borderRadius: BorderRadius.circular(9999),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                // Heart button
                GestureDetector(
                  onTap: () async {
                    if (user == null) {
                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(content: Text('Oy vermek için giriş yapın')),
                      );
                      return;
                    }
                    try {
                      final currentVote = widget.post.userVotes[user.uid] ?? 0;
                      await ref.read(communityRepositoryProvider).voteOnPost(
                            widget.post.channelId,
                            widget.post.id,
                            user.uid,
                            currentVote == 1 ? 0 : 1,
                          );
                    } catch (e) {
                      if (mounted) {
                        ScaffoldMessenger.of(context).showSnackBar(
                          SnackBar(content: Text('Oy verilemedi: $e')),
                        );
                      }
                    }
                  },
                  child: Padding(
                    padding: const EdgeInsets.all(4),
                    child: Icon(
                      isLiked ? Icons.favorite : Icons.favorite_border,
                      size: 22,
                      color: _primaryOrange,
                    ),
                  ),
                ),
                // Count
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 4),
                  child: Text(
                    '$netScore',
                    style: TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.w700,
                      color: const Color(0xFF0F172A),
                    ),
                  ),
                ),
              ],
            ),
          ),

          const Spacer(),

          // Comment count
          Row(
            children: [
              Icon(
                Icons.chat_bubble,
                size: 20,
                color: Colors.grey.shade600,
              ),
              const SizedBox(width: 6),
              Text(
                '${widget.post.commentCount} Yorum',
                style: TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w600,
                  color: const Color(0xFF475569),
                ),
              ),
            ],
          ),

          const SizedBox(width: 16),

          // Bookmark
          SavePostButton(post: widget.post, iconSize: 24),

          const SizedBox(width: 12),

          // Share
          GestureDetector(
            onTap: () {
              // Share functionality placeholder
            },
            child: Icon(
              Icons.share_outlined,
              size: 24,
              color: const Color(0xFF475569),
            ),
          ),
        ],
      ),
    );
  }

  // â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•
  // Comments Section
  // â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•
  Widget _buildCommentsSection(BuildContext context, AsyncValue commentsAsync, user, activePet) {
    return Padding(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Section header
          Text(
            'YORUMLAR',
            style: TextStyle(
              fontSize: 13,
              fontWeight: FontWeight.w700,
              letterSpacing: 1.2,
              color: const Color(0xFF0F172A),
            ),
          ),
          const SizedBox(height: 20),

          // Comments list
          commentsAsync.when(
            data: (comments) {
              if (comments.isEmpty) {
                return Padding(
                  padding: const EdgeInsets.symmetric(vertical: 24),
                  child: Center(
                    child: Text(
                      'Henüz yorum yok. İlk yorumu siz yapın!',
                      style: TextStyle(
                        color: Colors.grey.shade400,
                        fontSize: 14,
                      ),
                    ),
                  ),
                );
              }

              final commentTree = buildCommentTree(comments);

              return Column(
                children: commentTree.map((node) {
                  return Padding(
                    padding: const EdgeInsets.only(bottom: 24),
                    child: CommentTreeWidget(
                      node: node,
                      depth: 0,
                      channelId: widget.post.channelId,
                      postId: widget.post.id,
                      currentUserId: user?.uid,
                      onReply: (comment) => _showReplyDialog(comment, user, activePet),
                      onVote: (commentId, voteType) async {
                        if (user == null) {
                          ScaffoldMessenger.of(context).showSnackBar(
                            const SnackBar(content: Text('Oy vermek için giriş yapın')),
                          );
                          return;
                        }
                        try {
                          await ref.read(communityRepositoryProvider).voteOnComment(
                                widget.post.channelId,
                                widget.post.id,
                                commentId,
                                user.uid,
                                voteType,
                              );
                        } catch (e) {
                          if (mounted) {
                            ScaffoldMessenger.of(context).showSnackBar(
                              SnackBar(content: Text('Oy verilemedi: $e')),
                            );
                          }
                        }
                      },
                    ),
                  );
                }).toList(),
              );
            },
            loading: () => const Center(child: CircularProgressIndicator()),
            error: (err, stack) => Text('Yorumlar yüklenirken hata: $err'),
          ),
        ],
      ),
    );
  }

  // â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•
  // Bottom Comment Input
  // â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•
  Widget _buildCommentInput(BuildContext context, user, activePet) {
    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        border: Border(
          top: BorderSide(
            color: Colors.grey.shade200,
          ),
        ),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.05),
            blurRadius: 8,
            offset: const Offset(0, -2),
          ),
        ],
      ),
      child: SafeArea(
        top: false,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            // Image preview strip
            if (_selectedCommentImage != null)
              Container(
                padding: const EdgeInsets.fromLTRB(16, 8, 16, 0),
                child: Align(
                  alignment: Alignment.centerLeft,
                  child: Stack(
                    children: [
                      ClipRRect(
                        borderRadius: BorderRadius.circular(12),
                        child: Image.file(
                          _selectedCommentImage!,
                          width: 80,
                          height: 80,
                          fit: BoxFit.cover,
                        ),
                      ),
                      Positioned(
                        top: 2,
                        right: 2,
                        child: GestureDetector(
                          onTap: () => setState(() => _selectedCommentImage = null),
                          child: Container(
                            width: 22,
                            height: 22,
                            decoration: const BoxDecoration(
                              color: Colors.black54,
                              shape: BoxShape.circle,
                            ),
                            child: const Icon(Icons.close, color: Colors.white, size: 14),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            // Input row
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
              child: Row(
                children: [
                  // User avatar
                  CircleAvatar(
                    radius: 18,
                    backgroundColor: Colors.grey.shade200,
                    child: Icon(
                      Icons.person,
                      size: 18,
                      color: Colors.grey.shade600,
                    ),
                  ),
                  const SizedBox(width: 10),
                  // Input field (pill shape)
                  Expanded(
                    child: Container(
                      height: 40,
                      decoration: BoxDecoration(
                        color: Colors.grey.shade100,
                        borderRadius: BorderRadius.circular(9999),
                      ),
                      alignment: Alignment.center,
                      child: TextField(
                        controller: _commentController,
                        decoration: InputDecoration(
                          hintText: activePet != null ? '${activePet.name} olarak yorum yaz...' : 'Yorum yaz...',
                          hintStyle: TextStyle(
                            color: Colors.grey.shade500,
                            fontSize: 14,
                          ),
                          border: InputBorder.none,
                          enabledBorder: InputBorder.none,
                          focusedBorder: InputBorder.none,
                          contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 0),
                          isDense: true,
                        ),
                        cursorColor: _primaryOrange,
                        style: TextStyle(
                          fontSize: 14,
                          color: Colors.grey.shade900,
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  // Send button
                  GestureDetector(
                    onTap: _isSending || user == null ? null : () async {
                      if (_commentController.text.trim().isEmpty && _selectedCommentImage == null) return;
                      
                      setState(() => _isSending = true);
                      try {
                        final userProfile = await ref.read(userRepositoryProvider).getUser(user.uid);
                        final authorName = userProfile?.username ?? userProfile?.firstName ?? 'Kullanıcı';

                        final comment = ForumComment(
                          id: '', 
                          postId: widget.post.id,
                          userId: user.uid,
                          authorName: authorName,
                          petId: activePet?.id,
                          petName: activePet?.name,
                          petImageUrl: activePet?.imageUrl,
                          content: _commentController.text.trim(),
                          createdAt: DateTime.now(),
                          imageStatus: _selectedCommentImage != null ? 'pending' : null,
                        );

                        final commentId = await ref.read(communityRepositoryProvider).addComment(widget.post.channelId, widget.post.id, comment);

                        // Upload image if selected
                        if (_selectedCommentImage != null) {
                          await ref.read(communityRepositoryProvider).uploadCommentImage(
                            widget.post.channelId,
                            widget.post.id,
                            commentId,
                            _selectedCommentImage!,
                          );
                        }

                        _commentController.clear();
                        setState(() => _selectedCommentImage = null);
                        FocusScope.of(context).unfocus();

                        if (mounted && _selectedCommentImage != null) {
                          ScaffoldMessenger.of(context).showSnackBar(
                            const SnackBar(content: Text('Yorum gönderildi! Fotoğraf denetleniyor...')),
                          );
                        }
                      } catch (e) {
                        if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Başarısız: $e')));
                      } finally {
                        if (mounted) setState(() => _isSending = false);
                      }
                    },
                    child: _isSending
                        ? const SizedBox(width: 22, height: 22, child: CircularProgressIndicator(strokeWidth: 2))
                        : Icon(Icons.send_rounded, color: _primaryOrange, size: 24),
                  ),
                  const SizedBox(width: 8),
                  // Image button
                  GestureDetector(
                    onTap: () => _pickCommentImage(),
                    child: Icon(
                      Icons.image_outlined,
                      size: 24,
                      color: _selectedCommentImage != null ? _primaryOrange : (Colors.grey.shade500),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _pickCommentImage() async {
    showModalBottomSheet(
      context: context,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(16)),
      ),
      builder: (context) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 16),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Text('Fotoğraf Ekle', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
              const SizedBox(height: 16),
              ListTile(
                leading: const CircleAvatar(
                  backgroundColor: Color(0xFFEC5B13),
                  child: Icon(Icons.camera_alt, color: Colors.white),
                ),
                title: const Text('Kamera'),
                subtitle: const Text('Fotoğraf çek'),
                onTap: () {
                  Navigator.pop(context);
                  _doPickImage(ImageSource.camera);
                },
              ),
              ListTile(
                leading: const CircleAvatar(
                  backgroundColor: Color(0xFFEC5B13),
                  child: Icon(Icons.photo_library, color: Colors.white),
                ),
                title: const Text('Galeri'),
                subtitle: const Text('Galeriden seç'),
                onTap: () {
                  Navigator.pop(context);
                  _doPickImage(ImageSource.gallery);
                },
              ),
            ],
          ),
        ),
      ),
    );
  }

  Future<void> _doPickImage(ImageSource source) async {
    try {
      final picked = await _imagePicker.pickImage(
        source: source,
        maxWidth: 1080,
        maxHeight: 1080,
        imageQuality: 85,
      );
      if (picked != null && mounted) {
        setState(() => _selectedCommentImage = File(picked.path));
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Fotoğraf seçilemedi: $e')),
        );
      }
    }
  }

  void _showReplyDialog(ForumComment parentComment, user, activePet) {
    if (user == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Yanıt vermek için giriş yapın')),
      );
      return;
    }

    showDialog(
      context: context,
      builder: (context) => CommentReplyDialog(
        parentComment: parentComment,
        onSubmit: (content) async {
          final userProfile = await ref.read(userRepositoryProvider).getUser(user.uid);
          final authorName = userProfile?.username ?? userProfile?.firstName ?? 'Kullanıcı';

          final reply = ForumComment(
            id: '',
            postId: widget.post.id,
            userId: user.uid,
            authorName: authorName,
            petId: activePet?.id,
            petName: activePet?.name,
            petImageUrl: activePet?.imageUrl,
            content: content,
            createdAt: DateTime.now(),
            parentCommentId: parentComment.id,
            replyToAuthorName: parentComment.displayName,
          );

          await ref.read(communityRepositoryProvider).addReply(
                widget.post.channelId,
                widget.post.id,
                reply,
              );
        },
      ),
    );
  }
}
