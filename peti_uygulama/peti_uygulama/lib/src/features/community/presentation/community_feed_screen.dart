
import 'dart:async';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../data/firebase_community_repository.dart';
import '../domain/community_providers.dart';
import '../domain/forum_config.dart';
import '../domain/forum_models.dart';
import '../../auth/data/auth_repository.dart';
import '../../virtual_pet/data/pet_repository.dart';
import '../../virtual_pet/domain/pet.dart';
import 'channel_feed_screen.dart' show formatRelativeDate;
import 'widgets/save_post_button_widget.dart';
import 'widgets/report_dialog.dart';


/// Türkçe karakterleri ASCII karşılıklarına dönüştürür.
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

class CommunityFeedScreen extends ConsumerStatefulWidget {
  const CommunityFeedScreen({super.key});

  @override
  ConsumerState<CommunityFeedScreen> createState() => _CommunityFeedScreenState();
}

class _CommunityFeedScreenState extends ConsumerState<CommunityFeedScreen> {
  String? _selectedTag; // null = Tümü
  final List<ForumPost> _posts = [];
  DocumentSnapshot? _lastDocument;
  bool _isLoading = false;
  bool _hasMore = true;
  final ScrollController _scrollController = ScrollController();

  // Search
  bool _isSearching = false;
  String _searchQuery = '';
  final _searchController = TextEditingController();

  // Blocked users
  Set<String> _blockedUserIds = {};

  // Notification listener
  StreamSubscription? _notifSubscription;

  @override
  void initState() {
    super.initState();
    _loadPosts();
    _scrollController.addListener(_onScroll);
    _startNotificationListener();
  }

  @override
  void dispose() {
    _scrollController.dispose();
    _searchController.dispose();
    _notifSubscription?.cancel();
    super.dispose();
  }

  void _startNotificationListener() {
    final user = ref.read(authStateChangesProvider).value;
    if (user == null) return;

    final repo = ref.read(communityRepositoryProvider);
    _notifSubscription = repo.watchNotifications(user.uid).listen((snapshot) {
      for (final change in snapshot.docChanges) {
        if (change.type == DocumentChangeType.added) {
          final data = change.doc.data() as Map<String, dynamic>?;
          if (data == null) continue;
          // Skip already-read notifications
          if (data['read'] == true) continue;

          final type = data['type'] as String? ?? '';
          final title = data['title'] as String? ?? 'Gönderi';
          final message = data['message'] as String? ?? '';

          if (!mounted) return;

          // Show notification
          final isApproved = type == 'image_approved';
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Row(
                children: [
                  Icon(
                    isApproved ? Icons.check_circle : Icons.cancel,
                    color: Colors.white,
                    size: 20,
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          title,
                          style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 13),
                        ),
                        Text(message, style: const TextStyle(fontSize: 12)),
                      ],
                    ),
                  ),
                ],
              ),
              backgroundColor: isApproved ? Colors.green[700] : Colors.red[700],
              duration: const Duration(seconds: 4),
              behavior: SnackBarBehavior.floating,
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
            ),
          );

          // Mark as read
          repo.markNotificationRead(user.uid, change.doc.id);

          // Refresh feed if approved (new image available)
          if (isApproved) {
            _loadPosts();
          }
        }
      }
    });
  }

  void _onScroll() {
    if (_scrollController.position.pixels >= _scrollController.position.maxScrollExtent - 200) {
      _loadMorePosts();
    }
  }

  Future<void> _loadPosts() async {
    if (_isLoading) return;
    setState(() {
      _isLoading = true;
      _posts.clear();
      _lastDocument = null;
      _hasMore = true;
    });

    try {
      // Engellenen kullanıcıları yükle
      final currentUser = ref.read(authStateChangesProvider).value;
      if (currentUser != null) {
        final blockedIds = await ref.read(communityRepositoryProvider).getBlockedUserIds(currentUser.uid);
        _blockedUserIds = blockedIds.toSet();
      }

      // Kaydedilenler özel etiketi
      if (_selectedTag == 'saved') {
        final user = ref.read(authStateChangesProvider).value;
        if (user != null) {
          final repo = ref.read(communityRepositoryProvider);
          final savedData = await repo.getSavedPosts(user.uid);
          if (mounted) {
            setState(() {
              _posts.addAll(savedData.map((data) => ForumPost(
                id: data['postId'] ?? '',
                channelId: data['channelId'] ?? '',
                userId: data['authorId'] ?? '',
                authorName: data['authorName'] ?? '',
                title: data['title'] ?? '',
                content: data['content'] ?? '',
                createdAt: (data['createdAt'] as dynamic)?.toDate() ?? (data['savedAt'] as dynamic)?.toDate() ?? DateTime.now(),
                upvotes: 0,
                downvotes: 0,
                userVotes: {},
                commentCount: 0,
                imageUrl: data['imageUrl'],
                imageStatus: data['imageStatus'],
              )));
              _hasMore = false;
              _isLoading = false;
            });
          }
        } else {
          if (mounted) setState(() => _isLoading = false);
        }
        return;
      }

      final repo = ref.read(communityRepositoryProvider);
      final snapshot = await repo.getFeedPostsRaw(
        channelId: _selectedTag,
        limit: 20,
      );

      if (mounted) {
        setState(() {
          _posts.addAll(
            snapshot.docs
                .map((doc) => ForumPost.fromMap(doc.data() as Map<String, dynamic>, doc.id))
                .where((post) => post.imageStatus != 'rejected')
                .where((post) => !_blockedUserIds.contains(post.userId))
                .toList(),
          );
          _lastDocument = snapshot.docs.isNotEmpty ? snapshot.docs.last : null;
          _hasMore = snapshot.docs.length >= 20;
          _isLoading = false;
        });
      }
    } catch (e) {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  Future<void> _loadMorePosts() async {
    if (_isLoading || !_hasMore || _lastDocument == null || _selectedTag == 'saved') return;
    setState(() => _isLoading = true);

    try {
      final repo = ref.read(communityRepositoryProvider);
      final snapshot = await repo.getFeedPostsRaw(
        channelId: _selectedTag,
        lastDocument: _lastDocument,
        limit: 20,
      );

      if (mounted) {
        setState(() {
          _posts.addAll(
            snapshot.docs
                .map((doc) => ForumPost.fromMap(doc.data() as Map<String, dynamic>, doc.id))
                .where((post) => post.imageStatus != 'rejected')
                .where((post) => !_blockedUserIds.contains(post.userId))
                .toList(),
          );
          _lastDocument = snapshot.docs.isNotEmpty ? snapshot.docs.last : null;
          _hasMore = snapshot.docs.length >= 20;
          _isLoading = false;
        });
      }
    } catch (e) {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  void _selectTag(String? tag) {
    if (_selectedTag == tag) return;
    setState(() => _selectedTag = tag);
    _loadPosts();
  }

  /// Arama filtresi uygulanan gönderi listesi
  List<ForumPost> get _filteredPosts {
    if (_searchQuery.isEmpty) return _posts;
    return _posts.where((post) =>
      _normalizeTurkish(post.title).contains(_searchQuery) ||
      _normalizeTurkish(post.content).contains(_searchQuery) ||
      _normalizeTurkish(post.displayName).contains(_searchQuery)
    ).toList();
  }

  @override
  Widget build(BuildContext context) {
    // Bootstrap channels
    ref.watch(channelBootstrapProvider);

    final userPetsAsync = ref.watch(userPetsProvider);
    const primaryOrange = Color(0xFFEC5B13);

    final displayedPosts = _filteredPosts;

    return Scaffold(
      appBar: AppBar(
        title: _isSearching
            ? Container(
                height: 40,
                decoration: BoxDecoration(
                  color: primaryOrange,
                  borderRadius: BorderRadius.circular(20),
                ),
                padding: const EdgeInsets.symmetric(horizontal: 16),
                child: TextField(
                  controller: _searchController,
                  autofocus: true,
                  style: const TextStyle(color: Colors.white, fontSize: 15),
                  cursorColor: Colors.white,
                  decoration: const InputDecoration(
                    hintText: 'Gönderi ara...',
                    border: InputBorder.none,
                    enabledBorder: InputBorder.none,
                    focusedBorder: InputBorder.none,
                    errorBorder: InputBorder.none,
                    filled: false,
                    hintStyle: TextStyle(color: Colors.white70),
                    isDense: true,
                    contentPadding: EdgeInsets.symmetric(vertical: 10),
                  ),
                  onChanged: (value) {
                    setState(() => _searchQuery = _normalizeTurkish(value));
                  },
                ),
              )
            : const Text('Topluluk', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 18)),
        actions: [
          if (_isSearching)
            IconButton(
              icon: const Icon(Icons.close),
              onPressed: () {
                setState(() {
                  _searchQuery = '';
                  _searchController.clear();
                  _isSearching = false;
                });
              },
            )
          else ...[
            // Search button
            IconButton(
              icon: Icon(Icons.search, color: Colors.grey[600], size: 22),
              onPressed: () => setState(() => _isSearching = true),
            ),
            // Pet selector
            userPetsAsync.when(
              data: (pets) {
                if (pets.isEmpty) return const SizedBox.shrink();
                final activePet = ref.watch(activePetProvider);
                return PopupMenuButton<Pet?>(
                  icon: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(
                        activePet == null ? Icons.person : Icons.pets,
                        color: primaryOrange,
                        size: 22,
                      ),
                      const SizedBox(width: 4),
                      Text(
                        activePet?.name ?? 'Ben',
                        style: TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.w600,
                          color: const Color(0xFF334155),
                        ),
                      ),
                    ],
                  ),
                  itemBuilder: (context) => [
                    const PopupMenuItem(
                      value: null,
                      child: Row(
                        children: [Icon(Icons.person), SizedBox(width: 8), Text('Ben')],
                      ),
                    ),
                    ...pets.map(
                      (pet) => PopupMenuItem(
                        value: pet,
                        child: Row(
                          children: [const Icon(Icons.pets), const SizedBox(width: 8), Text(pet.name)],
                        ),
                      ),
                    ),
                  ],
                  onSelected: (pet) {
                    ref.read(activePetProvider.notifier).selectPet(pet);
                  },
                );
              },
              loading: () => const SizedBox.shrink(),
              error: (_, __) => const SizedBox.shrink(),
            ),

          ],
        ],
      ),
      body: Column(
        children: [
          // Hashtag-style tag chips
          Container(
            width: double.infinity,
            padding: const EdgeInsets.symmetric(vertical: 8),
            child: SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.symmetric(horizontal: 12),
              child: Row(
                children: [
                  _TagChip(
                    label: '#hepsi',
                    isSelected: _selectedTag == null,
                    onTap: () => _selectTag(null),
                  ),
                  _TagChip(
                    label: '📌 Kaydedilenler',
                    isSelected: _selectedTag == 'saved',
                    onTap: () => _selectTag('saved'),
                  ),
                  ...TagConfig.tags.entries.map((entry) => _TagChip(
                    label: '#${_normalizeTurkish(entry.value)}',
                    isSelected: _selectedTag == entry.key,
                    onTap: () => _selectTag(entry.key),
                  )),
                ],
              ),
            ),
          ),

          // Post list
          Expanded(
            child: _posts.isEmpty && _isLoading
                ? const Center(child: CircularProgressIndicator())
                : displayedPosts.isEmpty
                    ? Center(
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(
                              _searchQuery.isNotEmpty ? Icons.search_off : Icons.forum_outlined,
                              size: 64,
                              color: Colors.grey[300],
                            ),
                            const SizedBox(height: 12),
                            Text(
                              _searchQuery.isNotEmpty
                                  ? 'Aramanızla eşleşen gönderi bulunamadı.'
                                  : 'Henüz gönderi yok',
                              style: TextStyle(color: Colors.grey[500], fontSize: 16),
                            ),
                          ],
                        ),
                      )
                    : RefreshIndicator(
                        onRefresh: () async => _loadPosts(),
                        child: ListView.separated(
                          controller: _scrollController,
                          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                          itemCount: displayedPosts.length + (_hasMore && _searchQuery.isEmpty ? 1 : 0),
                          separatorBuilder: (_, __) => const SizedBox(height: 12),
                          itemBuilder: (context, index) {
                            if (index == displayedPosts.length) {
                              return const Padding(
                                padding: EdgeInsets.all(16),
                                child: Center(child: CircularProgressIndicator(strokeWidth: 2)),
                              );
                            }
                            return PostCard(post: displayedPosts[index]);
                          },
                        ),
                      ),
          ),
        ],
      ),
      floatingActionButton: _selectedTag == 'saved' ? null : SizedBox(
        width: 56,
        height: 56,
        child: FloatingActionButton(
          onPressed: () => context.push('/community/create'),
          backgroundColor: primaryOrange,
          foregroundColor: Colors.white,
          elevation: 6,
          shape: const CircleBorder(),
          child: const Icon(Icons.add, size: 28),
        ),
      ),
    );
  }
}

class _TagChip extends StatelessWidget {
  final String label;
  final bool isSelected;
  final VoidCallback onTap;

  const _TagChip({
    required this.label,
    required this.isSelected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    const primaryOrange = Color(0xFFEC5B13);
    return Padding(
      padding: const EdgeInsets.only(right: 8),
      child: GestureDetector(
        onTap: onTap,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 200),
          height: 36,
          padding: const EdgeInsets.symmetric(horizontal: 20),
          decoration: BoxDecoration(
            color: isSelected
                ? primaryOrange
                : (Colors.white),
            borderRadius: BorderRadius.circular(9999),
            border: isSelected
                ? null
                : Border.all(color: Colors.grey[300]!),
            boxShadow: isSelected
                ? [BoxShadow(color: primaryOrange.withValues(alpha: 0.3), blurRadius: 6, offset: const Offset(0, 2))]
                : null,
          ),
          alignment: Alignment.center,
          child: Text(
            label,
            style: TextStyle(
              fontSize: 13,
              fontWeight: isSelected ? FontWeight.w600 : FontWeight.w500,
              color: isSelected
                  ? Colors.white
                  : (Colors.grey[600]),
            ),
          ),
        ),
      ),
    );
  }
}

class PostCard extends ConsumerWidget {
  final ForumPost post;

  const PostCard({super.key, required this.post});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    const primaryOrange = Color(0xFFEC5B13);
    final hasImage = post.imageStatus == 'approved' && post.imageUrl != null;

    // Build content text: title + content merged, with hashtags
    final tagName = TagConfig.getTagName(post.channelId);
    final contentParts = <String>[];
    if (post.title.isNotEmpty) contentParts.add(post.title);
    if (post.content.isNotEmpty) contentParts.add(post.content);
    final fullText = contentParts.join('\n');

    return Card(
      margin: EdgeInsets.zero,
      elevation: 0,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12),
        side: BorderSide(color: Colors.grey[100]!),
      ),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: () {
          context.push(
            '/community/channel/${post.channelId}/post',
            extra: post,
          );
        },
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Header: avatar, name, date, more button
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 14, 8, 0),
              child: Row(
                children: [
                  GestureDetector(
                    onTap: () => context.push('/community/user/${post.userId}'),
                    child: CircleAvatar(
                      radius: 20,
                      backgroundColor: Colors.grey[200],
                      child: Icon(
                        post.petId != null ? Icons.pets : Icons.person,
                        size: 20,
                        color: Colors.grey[600],
                      ),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: GestureDetector(
                      onTap: () => context.push('/community/user/${post.userId}'),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            post.displayName,
                            style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 14),
                          ),
                          Text(
                            formatRelativeDate(post.createdAt),
                            style: TextStyle(color: Colors.grey[500], fontSize: 12),
                          ),
                        ],
                      ),
                    ),
                  ),
                  // More options (report / delete)
                  Consumer(
                    builder: (context, ref, _) {
                      final user = ref.watch(authStateChangesProvider).value;
                      final isOwner = user != null && user.uid == post.userId;
                      return InkWell(
                        onTap: () {
                          showModalBottomSheet(
                            context: context,
                            shape: const RoundedRectangleBorder(
                              borderRadius: BorderRadius.vertical(top: Radius.circular(16)),
                            ),
                            builder: (ctx) => SafeArea(
                              child: Padding(
                                padding: const EdgeInsets.symmetric(vertical: 8),
                                child: Column(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    // Handle bar
                                    Container(
                                      width: 40,
                                      height: 4,
                                      margin: const EdgeInsets.only(bottom: 12),
                                      decoration: BoxDecoration(
                                        color: Colors.grey[300],
                                        borderRadius: BorderRadius.circular(2),
                                      ),
                                    ),
                                    // Şikayet Et
                                    ListTile(
                                      leading: const CircleAvatar(
                                        backgroundColor: Colors.orange,
                                        child: Icon(Icons.flag_outlined, color: Colors.white),
                                      ),
                                      title: const Text('Gönderiyi Şikayet Et'),
                                      subtitle: const Text('Bu gönderiyi uygunsuz olarak bildir'),
                                      onTap: () {
                                        Navigator.pop(ctx);
                                        ReportDialog.show(
                                          context,
                                          contentType: ReportContentType.post,
                                          contentId: post.id,
                                          channelId: post.channelId,
                                          reportedUserId: post.userId,
                                          reportedUsername: post.displayName,
                                          contentPreview: post.title,
                                        );
                                      },
                                    ),
                                    // Gönderiyi Sil (sadece kendi gönderileri)
                                    if (isOwner)
                                      ListTile(
                                        leading: const CircleAvatar(
                                          backgroundColor: Colors.red,
                                          child: Icon(Icons.delete_outline, color: Colors.white),
                                        ),
                                        title: const Text('Gönderiyi Sil', style: TextStyle(color: Colors.red, fontWeight: FontWeight.w600)),
                                        subtitle: const Text('Bu gönderi kalıcı olarak silinecek'),
                                        onTap: () async {
                                          Navigator.pop(ctx);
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
                                          if (confirmed == true && context.mounted) {
                                            try {
                                              await ref.read(communityRepositoryProvider).deletePost(
                                                post.channelId, post.id, user.uid,
                                              );
                                              if (context.mounted) {
                                                ScaffoldMessenger.of(context).showSnackBar(
                                                  const SnackBar(content: Text('Gönderi silindi')),
                                                );
                                              }
                                            } catch (e) {
                                              if (context.mounted) {
                                                ScaffoldMessenger.of(context).showSnackBar(
                                                  SnackBar(content: Text('Silinemedi: $e')),
                                                );
                                              }
                                            }
                                          }
                                        },
                                      ),
                                  ],
                                ),
                              ),
                            ),
                          );
                        },
                        borderRadius: BorderRadius.circular(20),
                        child: Padding(
                          padding: const EdgeInsets.all(8),
                          child: Icon(Icons.more_horiz, size: 24, color: Colors.grey[400]),
                        ),
                      );
                    },
                  ),
                ],
              ),
            ),

            // Content text with hashtag
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 10),
              child: RichText(
                maxLines: 4,
                overflow: TextOverflow.ellipsis,
                text: TextSpan(
                  style: TextStyle(
                    fontSize: 14,
                    height: 1.5,
                    color: Colors.grey[900],
                  ),
                  children: [
                    TextSpan(text: '$fullText '),
                    TextSpan(
                      text: '#${_normalizeTurkish(tagName)}',
                      style: const TextStyle(
                        color: primaryOrange,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                  ],
                ),
              ),
            ),

            // Image (full width, edge-to-edge within card)
            if (hasImage)
              AspectRatio(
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

            // Pending image indicator
            if (post.imageStatus == 'pending')
              Container(
                height: 52,
                width: double.infinity,
                margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
                decoration: BoxDecoration(
                  color: Colors.amber[50],
                  borderRadius: BorderRadius.circular(8),
                  border: Border.all(color: Colors.amber[200]!),
                ),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    SizedBox(width: 14, height: 14, child: CircularProgressIndicator(strokeWidth: 2, color: Colors.amber[700])),
                    const SizedBox(width: 8),
                    Text('Fotoğraf denetleniyor...', style: TextStyle(color: Colors.amber[800], fontSize: 12)),
                  ],
                ),
              ),

            // Footer: like, comment, share, bookmark
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 4),
              child: Row(
                children: [
                  // Like (heart) button — uses upvote backend
                  Consumer(
                    builder: (context, ref, _) {
                      final user = ref.watch(authStateChangesProvider).value;
                      final userVote = user != null ? post.userVotes[user.uid] : null;
                      final isLiked = userVote == 1;
                      return _ActionButton(
                        icon: isLiked ? Icons.favorite : Icons.favorite_border,
                        label: _formatCount(post.upvotes),
                        color: isLiked ? primaryOrange : null,
                        onTap: () async {
                          if (user == null) {
                            ScaffoldMessenger.of(context).showSnackBar(
                              const SnackBar(content: Text('Beğenmek için giriş yapın')),
                            );
                            return;
                          }
                          try {
                            await ref.read(communityRepositoryProvider).voteOnPost(
                              post.channelId, post.id, user.uid,
                              userVote == 1 ? 0 : 1,
                            );
                          } catch (e) {
                            if (context.mounted) {
                              ScaffoldMessenger.of(context).showSnackBar(
                                SnackBar(content: Text('İşlem başarısız: $e')),
                              );
                            }
                          }
                        },
                      );
                    },
                  ),

                  // Comment button
                  _ActionButton(
                    icon: Icons.chat_bubble_outline,
                    label: _formatCount(post.commentCount),
                    onTap: () {
                      context.push(
                        '/community/channel/${post.channelId}/post',
                        extra: post,
                      );
                    },
                  ),

                  // Share button
                  _ActionButton(
                    icon: Icons.share_outlined,
                    label: '',
                    onTap: () {
                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(
                          content: Text('Paylaşım bağlantısı kopyalandı'),
                          duration: Duration(seconds: 2),
                        ),
                      );
                    },
                  ),

                  const Spacer(),

                  // Bookmark button
                  Padding(
                    padding: const EdgeInsets.only(right: 8),
                    child: SavePostButton(post: post, iconSize: 24),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  /// Format numbers (e.g. 1200 → 1.2K)
  String _formatCount(int count) {
    if (count >= 1000) {
      final k = count / 1000;
      return '${k.toStringAsFixed(k.truncateToDouble() == k ? 0 : 1)}K';
    }
    return '$count';
  }
}

/// Reusable action button for post footer (like, comment, share)
class _ActionButton extends StatelessWidget {
  final IconData icon;
  final String label;
  final VoidCallback onTap;
  final Color? color;

  const _ActionButton({
    required this.icon,
    required this.label,
    required this.onTap,
    this.color,
  });

  @override
  Widget build(BuildContext context) {
    final defaultColor = Colors.grey[600]!;
    final effectiveColor = color ?? defaultColor;

    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(8),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 8),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, size: 22, color: effectiveColor),
            if (label.isNotEmpty) ...[
              const SizedBox(width: 4),
              Text(
                label,
                style: TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w600,
                  color: effectiveColor,
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

