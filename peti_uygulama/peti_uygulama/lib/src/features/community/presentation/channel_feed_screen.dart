import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../data/firebase_community_repository.dart';
import 'package:intl/intl.dart';
import 'widgets/vote_button_widget.dart';
import 'widgets/save_post_button_widget.dart';
import 'widgets/report_dialog.dart';
import '../../auth/data/auth_repository.dart';

String formatRelativeDate(DateTime date) {
  final now = DateTime.now();
  final today = DateTime(now.year, now.month, now.day);
  final dateDay = DateTime(date.year, date.month, date.day);
  final diff = today.difference(dateDay).inDays;

  if (diff == 0) return 'Bugün';
  if (diff == 1) return 'Dün';
  if (diff <= 30) return '$diff gün önce';
  return DateFormat('d MMM y').format(date);
}

/// Türkçe karakterleri ASCII karşılıklarına dönüştürür.
/// ı→i, ğ→g, ç→c, ü→u, ö→o, ş→s
String _normalizeTurkish(String text) {
  const turkishMap = {
    'ı': 'i', 'İ': 'i',
    'ğ': 'g', 'Ğ': 'g',
    'ç': 'c', 'Ç': 'c',
    'ü': 'u', 'Ü': 'u',
    'ö': 'o', 'Ö': 'o',
    'ş': 's', 'Ş': 's',
  };
  final buffer = StringBuffer();
  for (final char in text.split('')) {
    buffer.write(turkishMap[char] ?? char);
  }
  return buffer.toString().toLowerCase();
}

class ChannelFeedScreen extends ConsumerStatefulWidget {
  final String channelId;
  final String channelName;

  const ChannelFeedScreen({super.key, required this.channelId, required this.channelName});

  @override
  ConsumerState<ChannelFeedScreen> createState() => _ChannelFeedScreenState();
}

class _ChannelFeedScreenState extends ConsumerState<ChannelFeedScreen> {
  bool _isSearching = false;
  String _searchQuery = '';
  final _searchController = TextEditingController();

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final postsAsync = ref.watch(postsProvider(widget.channelId));

    return Scaffold(
      appBar: AppBar(
        title: _isSearching
            ? TextField(
                controller: _searchController,
                autofocus: true,
                decoration: const InputDecoration(
                  hintText: 'Gönderi başlığında ara...',
                  border: InputBorder.none,
                  hintStyle: TextStyle(color: Colors.grey),
                ),
                onChanged: (value) {
                  setState(() => _searchQuery = _normalizeTurkish(value));
                },
              )
            : Text(widget.channelName),
        actions: [
          IconButton(
            icon: Icon(_isSearching ? Icons.close : Icons.search),
            onPressed: () {
              setState(() {
                if (_isSearching) {
                  _searchQuery = '';
                  _searchController.clear();
                }
                _isSearching = !_isSearching;
              });
            },
          ),
        ],
      ),
      body: postsAsync.when(
        data: (posts) {
          // Reddedilen gönderileri filtrele (Cloud Function silmeli ama güvenlik katmanı)
          final visiblePosts = posts.where((post) => post.imageStatus != 'rejected').toList();

          // Arama filtresi uygula
          final filteredPosts = _searchQuery.isEmpty
              ? visiblePosts
              : visiblePosts.where((post) => _normalizeTurkish(post.title).contains(_searchQuery)).toList();

          if (filteredPosts.isEmpty) {
            if (_searchQuery.isNotEmpty) {
              return const Center(child: Text('Aramanızla eşleşen gönderi bulunamadı.'));
            }
            return const Center(child: Text('Bu kanalda henüz gönderi yok.'));
          }
          return ListView.separated(
            padding: const EdgeInsets.all(16),
            itemCount: filteredPosts.length,
            separatorBuilder: (ctx, i) => const Divider(),
            itemBuilder: (context, index) {
              final post = filteredPosts[index];
              return Card(
                elevation: 0,
                color: Colors.transparent,
                child: InkWell(
                  onTap: () {
                    context.push('/community/channel/${widget.channelId}/post', extra: post);
                  },
                  child: Padding(
                    padding: const EdgeInsets.symmetric(vertical: 8),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          CircleAvatar(
                            radius: 12,
                            backgroundColor: Colors.grey[300],
                            child: post.petImageUrl != null 
                              ? null // Future: NetworkImage(post.petImageUrl!) 
                              : Icon(post.petId != null ? Icons.pets : Icons.person, size: 16),
                          ),
                          const SizedBox(width: 8),
                          Text(post.displayName, style: Theme.of(context).textTheme.bodySmall?.copyWith(fontWeight: FontWeight.bold)),
                          const SizedBox(width: 8),
                          Text(
                            formatRelativeDate(post.createdAt),
                            style: Theme.of(context).textTheme.bodySmall?.copyWith(color: Colors.grey),
                          ),
                        ],
                      ),
                      const SizedBox(height: 8),
                      Text(post.title, style: Theme.of(context).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.bold)),
                      const SizedBox(height: 4),
                      if (post.content.isNotEmpty)
                        Text(post.content, maxLines: 3, overflow: TextOverflow.ellipsis),
                      // Post image
                      if (post.imageStatus != null) ...[
                        const SizedBox(height: 8),
                        if (post.imageStatus == 'approved' && post.imageUrl != null)
                          ClipRRect(
                            borderRadius: BorderRadius.circular(8),
                            child: AspectRatio(
                              aspectRatio: 1,
                              child: Image.network(
                                post.imageUrl!,
                                width: double.infinity,
                                fit: BoxFit.cover,
                                loadingBuilder: (context, child, progress) {
                                  if (progress == null) return child;
                                  return Container(
                                    color: Colors.grey[100],
                                    child: const Center(child: CircularProgressIndicator(strokeWidth: 2)),
                                  );
                                },
                                errorBuilder: (context, error, stack) => Container(
                                  color: Colors.grey[100],
                                  child: const Center(child: Icon(Icons.broken_image, color: Colors.grey)),
                                ),
                              ),
                            ),
                          )
                        else if (post.imageStatus == 'pending')
                          Container(
                            height: 80,
                            width: double.infinity,
                            decoration: BoxDecoration(
                              color: Colors.amber[50],
                              borderRadius: BorderRadius.circular(8),
                              border: Border.all(color: Colors.amber[200]!),
                            ),
                            child: Row(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                SizedBox(width: 16, height: 16, child: CircularProgressIndicator(strokeWidth: 2, color: Colors.amber[700])),
                                const SizedBox(width: 8),
                                Text('Fotoğraf denetleniyor...', style: TextStyle(color: Colors.amber[800], fontSize: 13)),
                              ],
                            ),
                          )
                        else if (post.imageStatus == 'rejected')
                          Container(
                            height: 60,
                            width: double.infinity,
                            decoration: BoxDecoration(
                              color: Colors.red[50],
                              borderRadius: BorderRadius.circular(8),
                              border: Border.all(color: Colors.red[200]!),
                            ),
                            child: Row(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                Icon(Icons.block, size: 16, color: Colors.red[400]),
                                const SizedBox(width: 8),
                                Text('Fotoğraf topluluk kurallarına aykırı bulundu', style: TextStyle(color: Colors.red[700], fontSize: 12)),
                              ],
                            ),
                          ),
                      ],
                      Row(
                        children: [
                          // Get current user
                          Consumer(
                            builder: (context, ref, _) {
                              final user = ref.watch(authStateChangesProvider).value;
                              final userVote = user != null ? post.userVotes[user.uid] : null;
                              
                              return VoteButtonWidget(
                                upvotes: post.upvotes,
                                downvotes: post.downvotes,
                                userVote: userVote,
                                onUpvote: () async {
                                  if (user == null) {
                                    ScaffoldMessenger.of(context).showSnackBar(
                                      const SnackBar(content: Text('Oy vermek için giriş yapın')),
                                    );
                                    return;
                                  }
                                  try {
                                    await ref.read(communityRepositoryProvider).voteOnPost(
                                          post.channelId,
                                          post.id,
                                          user.uid,
                                          userVote == 1 ? 0 : 1,
                                        );
                                  } catch (e) {
                                    if (context.mounted) {
                                      ScaffoldMessenger.of(context).showSnackBar(
                                        SnackBar(content: Text('Oy verilemedi: $e')),
                                      );
                                    }
                                  }
                                },
                                onDownvote: () async {
                                  if (user == null) {
                                    ScaffoldMessenger.of(context).showSnackBar(
                                      const SnackBar(content: Text('Oy vermek için giriş yapın')),
                                    );
                                    return;
                                  }
                                  try {
                                    await ref.read(communityRepositoryProvider).voteOnPost(
                                          post.channelId,
                                          post.id,
                                          user.uid,
                                          userVote == -1 ? 0 : -1,
                                        );
                                  } catch (e) {
                                    if (context.mounted) {
                                      ScaffoldMessenger.of(context).showSnackBar(
                                        SnackBar(content: Text('Oy verilemedi: $e')),
                                      );
                                    }
                                  }
                                },
                                isCompact: true,
                              );
                            },
                          ),
                          const SizedBox(width: 16),
                          const Icon(Icons.comment, size: 16, color: Colors.grey),
                          const SizedBox(width: 4),
                          Text('${post.commentCount} Yorum'),
                          const Spacer(),
                          SavePostButton(post: post),
                          const SizedBox(width: 4),
                          GestureDetector(
                            onTap: () => ReportDialog.show(
                              context,
                              contentType: ReportContentType.post,
                              contentId: post.id,
                              channelId: post.channelId,
                              reportedUserId: post.userId,
                              reportedUsername: post.displayName,
                              contentPreview: post.title,
                            ),
                            child: Icon(Icons.flag_outlined, size: 20, color: Colors.grey[400]),
                          ),
                        ],
                      ),

                    ],
                  ),
                ),
              ),
              );
            },
          );
        },
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (err, stack) => Center(child: Text('Hata: $err')),
      ),
      floatingActionButton: FloatingActionButton(
        onPressed: () {
          context.push('/community/channel/${widget.channelId}/create');
        },
        child: const Icon(Icons.edit),
      ),
    );
  }
}
