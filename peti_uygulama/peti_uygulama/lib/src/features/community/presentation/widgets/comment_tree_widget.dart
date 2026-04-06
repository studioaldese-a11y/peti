import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import '../../domain/forum_models.dart';
import 'vote_button_widget.dart';

// Helper class to hold comment with its children
class CommentNode {
  final ForumComment comment;
  final List<CommentNode> children;

  CommentNode({required this.comment, this.children = const []});
}

// Build tree structure from flat list of comments
List<CommentNode> buildCommentTree(List<ForumComment> comments) {
  final Map<String, CommentNode> nodeMap = {};
  final List<CommentNode> roots = [];

  // First pass: create all nodes
  for (var comment in comments) {
    nodeMap[comment.id] = CommentNode(comment: comment, children: []);
  }

  // Second pass: build tree structure
  for (var comment in comments) {
    final node = nodeMap[comment.id]!;
    if (comment.parentCommentId == null) {
      // Root level comment
      roots.add(node);
    } else {
      // Child comment - add to parent's children
      final parent = nodeMap[comment.parentCommentId];
      if (parent != null) {
        (parent.children as List).add(node);
      } else {
        // Parent not found, treat as root
        roots.add(node);
      }
    }
  }

  return roots;
}

String _formatCommentTime(DateTime date) {
  final now = DateTime.now();
  final diff = now.difference(date);

  if (diff.inMinutes < 1) return 'Az önce';
  if (diff.inMinutes < 60) return '${diff.inMinutes} dk önce';
  if (diff.inHours < 24) return '${diff.inHours} sa önce';
  if (diff.inDays < 7) return '${diff.inDays} gün önce';
  return DateFormat('d MMM').format(date);
}

class CommentTreeWidget extends ConsumerWidget {
  final CommentNode node;
  final int depth;
  final String channelId;
  final String postId;
  final String? currentUserId;
  final Function(ForumComment comment) onReply;
  final Function(String commentId, int voteType) onVote;

  // Maximum visual indentation level
  static const int maxIndentLevel = 4;
  static const double indentWidth = 20.0;

  // Primary color consistent with post detail
  static const Color _primaryOrange = Color(0xFFEC5B13);

  const CommentTreeWidget({
    super.key,
    required this.node,
    required this.depth,
    required this.channelId,
    required this.postId,
    this.currentUserId,
    required this.onReply,
    required this.onVote,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final comment = node.comment;
    final effectiveDepth = depth > maxIndentLevel ? maxIndentLevel : depth;
    final userVote = currentUserId != null ? comment.userVotes[currentUserId] : null;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // Current comment
        Padding(
          padding: EdgeInsets.only(left: effectiveDepth * indentWidth),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Avatar
              CircleAvatar(
                radius: 20,
                backgroundColor: Colors.grey.shade200,
                backgroundImage: comment.petImageUrl != null
                    ? NetworkImage(comment.petImageUrl!)
                    : null,
                child: comment.petImageUrl == null
                    ? Icon(
                        comment.petId != null ? Icons.pets : Icons.person,
                        size: 18,
                        color: Colors.grey.shade600,
                      )
                    : null,
              ),
              const SizedBox(width: 10),

              // Comment bubble + actions
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    // Chat bubble
                    InkWell(
                      onTap: () {
                        if (!comment.isDeletedAccount) {
                          context.push('/community/user/${comment.userId}');
                        }
                      },
                      borderRadius: const BorderRadius.only(
                        topRight: Radius.circular(16),
                        bottomLeft: Radius.circular(16),
                        bottomRight: Radius.circular(16),
                      ),
                      child: Container(
                        padding: const EdgeInsets.all(12),
                        decoration: BoxDecoration(
                          color: const Color(0xFFEEEFF2),
                          borderRadius: const BorderRadius.only(
                            topRight: Radius.circular(16),
                            bottomLeft: Radius.circular(16),
                            bottomRight: Radius.circular(16),
                          ),
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            // Author name
                            Text(
                              comment.displayName,
                              style: TextStyle(
                                fontSize: 14,
                                fontWeight: FontWeight.w700,
                                color: const Color(0xFF0F172A),
                              ),
                            ),
                            const SizedBox(height: 4),
                            // Reply indicator
                            if (comment.displayReplyToAuthorName != null) ...[
                              Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Icon(Icons.reply, size: 12, color: Colors.grey.shade500),
                                  const SizedBox(width: 4),
                                  Text(
                                    comment.displayReplyToAuthorName!,
                                    style: TextStyle(fontSize: 11, color: Colors.grey.shade500),
                                  ),
                                ],
                              ),
                              const SizedBox(height: 4),
                            ],
                            // Comment text
                            if (comment.content.isNotEmpty)
                              Text(
                                comment.content,
                                style: TextStyle(
                                  fontSize: 14,
                                  height: 1.4,
                                  fontWeight: FontWeight.w400,
                                  color: const Color(0xFF334155),
                                ),
                              ),
                            // Comment image
                            if (comment.imageStatus == 'approved' && comment.imageUrl != null) ...[
                              const SizedBox(height: 8),
                              ClipRRect(
                                borderRadius: BorderRadius.circular(12),
                                child: Image.network(
                                  comment.imageUrl!,
                                  width: double.infinity,
                                  fit: BoxFit.cover,
                                  loadingBuilder: (context, child, progress) {
                                    if (progress == null) return child;
                                    return Container(
                                      height: 120,
                                      color: Colors.grey.shade200,
                                      child: const Center(child: CircularProgressIndicator(strokeWidth: 2)),
                                    );
                                  },
                                  errorBuilder: (_, __, ___) => Container(
                                    height: 80,
                                    color: Colors.grey.shade200,
                                    child: const Center(child: Icon(Icons.broken_image, color: Colors.grey)),
                                  ),
                                ),
                              ),
                            ],
                            if (comment.imageStatus == 'pending') ...[
                              const SizedBox(height: 8),
                              Container(
                                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                                decoration: BoxDecoration(
                                  color: Colors.amber.shade50,
                                  borderRadius: BorderRadius.circular(8),
                                  border: Border.all(color: Colors.amber.shade200),
                                ),
                                child: Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    SizedBox(width: 12, height: 12, child: CircularProgressIndicator(strokeWidth: 1.5, color: Colors.amber.shade700)),
                                    const SizedBox(width: 8),
                                    Text('Fotoğraf denetleniyor...', style: TextStyle(fontSize: 11, color: Colors.amber.shade800)),
                                  ],
                                ),
                              ),
                            ],
                          ],
                        ),
                      ),
                    ),
                    const SizedBox(height: 8),

                    // Actions row: Beğen, Yanıtla, time
                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 4),
                      child: Row(
                        children: [
                          // Like button
                          GestureDetector(
                            onTap: () => onVote(comment.id, userVote == 1 ? 0 : 1),
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Icon(
                                  userVote == 1 ? Icons.favorite : Icons.favorite_border,
                                  size: 16,
                                  color: userVote == 1
                                      ? _primaryOrange
                                      : (const Color(0xFF64748B)),
                                ),
                                if (comment.upvotes > 0) ...[
                                  const SizedBox(width: 4),
                                  Text(
                                    '${comment.upvotes}',
                                    style: TextStyle(
                                      fontSize: 12,
                                      fontWeight: FontWeight.w700,
                                      color: userVote == 1
                                          ? _primaryOrange
                                          : (const Color(0xFF64748B)),
                                    ),
                                  ),
                                ],
                              ],
                            ),
                          ),
                          const SizedBox(width: 16),
                          // Reply button
                          GestureDetector(
                            onTap: () => onReply(comment),
                            child: Text(
                              'Yanıtla',
                              style: TextStyle(
                                fontSize: 12,
                                fontWeight: FontWeight.w700,
                                color: const Color(0xFF64748B),
                              ),
                            ),
                          ),
                          const Spacer(),
                          // Timestamp
                          Text(
                            _formatCommentTime(comment.createdAt),
                            style: TextStyle(
                              fontSize: 11,
                              color: Colors.grey.shade400,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),

        const SizedBox(height: 16),

        // Render children recursively
        ...node.children.map((childNode) => CommentTreeWidget(
              node: childNode,
              depth: depth + 1,
              channelId: channelId,
              postId: postId,
              currentUserId: currentUserId,
              onReply: onReply,
              onVote: onVote,
            )),
      ],
    );
  }
}
