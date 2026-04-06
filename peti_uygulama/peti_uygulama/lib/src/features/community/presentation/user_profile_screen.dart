import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../auth/data/auth_repository.dart';
import '../../auth/data/user_repository.dart';
import '../../auth/domain/user_model.dart';
import '../data/firebase_community_repository.dart';
import '../domain/forum_models.dart';
import 'community_feed_screen.dart' show PostCard;

class UserProfileScreen extends ConsumerStatefulWidget {
  final String userId;

  const UserProfileScreen({super.key, required this.userId});

  @override
  ConsumerState<UserProfileScreen> createState() => _UserProfileScreenState();
}

class _UserProfileScreenState extends ConsumerState<UserProfileScreen> {
  UserProfile? _userProfile;
  List<ForumPost> _posts = [];
  bool _isLoading = true;
  bool _isFollowing = false;
  bool _isFollowLoading = false;
  bool _isOwnProfile = false;
  bool _isBlocked = false;
  bool _isBlockLoading = false;

  static const Color _primaryOrange = Color(0xFFEC5B13);
  static const Color _bgLight = Color(0xFFF8F6F6);
  @override
  void initState() {
    super.initState();
    _loadProfile();
  }

  Future<void> _loadProfile() async {
    setState(() => _isLoading = true);

    try {
      final repo = ref.read(communityRepositoryProvider);
      final userRepo = ref.read(userRepositoryProvider);
      final currentUser = ref.read(authStateChangesProvider).value;

      final profile = await userRepo.getUser(widget.userId);
      final posts = await repo.getUserPosts(widget.userId);

      final isOwn = currentUser?.uid == widget.userId;
      bool following = false;

      bool blocked = false;
      if (!isOwn && currentUser != null) {
        following = await repo.isFollowing(currentUser.uid, widget.userId);
        blocked = await repo.isBlocked(currentUser.uid, widget.userId);
      }

      if (mounted) {
        setState(() {
          _userProfile = profile;
          _posts = posts;
          _isOwnProfile = isOwn;
          _isFollowing = following;
          _isBlocked = blocked;
          _isLoading = false;
        });
      }
    } catch (e) {
      if (mounted) {
        setState(() => _isLoading = false);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Profil yüklenemedi: $e')),
        );
      }
    }
  }

  Future<void> _toggleFollow() async {
    final currentUser = ref.read(authStateChangesProvider).value;
    if (currentUser == null) return;

    setState(() => _isFollowLoading = true);

    try {
      final repo = ref.read(communityRepositoryProvider);
      if (_isFollowing) {
        await repo.unfollowUser(currentUser.uid, widget.userId);
      } else {
        await repo.followUser(currentUser.uid, widget.userId);
      }

      final userRepo = ref.read(userRepositoryProvider);
      final updatedProfile = await userRepo.getUser(widget.userId);

      if (mounted) {
        setState(() {
          _isFollowing = !_isFollowing;
          _isFollowLoading = false;
          if (updatedProfile != null) _userProfile = updatedProfile;
        });
      }
    } catch (e) {
      if (mounted) {
        setState(() => _isFollowLoading = false);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('İşlem başarısız: $e')),
        );
      }
    }
  }

  Future<void> _toggleBlock() async {
    final currentUser = ref.read(authStateChangesProvider).value;
    if (currentUser == null) return;

    if (!_isBlocked) {
      // Onay dialogu göster
      final confirmed = await showDialog<bool>(
        context: context,
        builder: (ctx) => AlertDialog(
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
          title: const Text('Kullanıcıyı Engelle', style: TextStyle(fontWeight: FontWeight.bold)),
          content: Text(
            'Bu kullanıcıyı engellediğinizde gönderilerini göremezsiniz ve takipten çıkarılırsınız. Devam etmek istiyor musunuz?',
            style: TextStyle(color: Colors.grey[600], fontSize: 14),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx, false),
              child: Text('İptal', style: TextStyle(color: Colors.grey[600])),
            ),
            ElevatedButton(
              onPressed: () => Navigator.pop(ctx, true),
              style: ElevatedButton.styleFrom(
                backgroundColor: Colors.red,
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
              ),
              child: const Text('Engelle', style: TextStyle(color: Colors.white)),
            ),
          ],
        ),
      );
      if (confirmed != true) return;
    }

    setState(() => _isBlockLoading = true);

    try {
      final repo = ref.read(communityRepositoryProvider);
      if (_isBlocked) {
        await repo.unblockUser(currentUser.uid, widget.userId);
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('Engel kaldırıldı')),
          );
        }
      } else {
        await repo.blockUser(currentUser.uid, widget.userId);
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('Kullanıcı engellendi')),
          );
          context.pop();
          return;
        }
      }

      if (mounted) {
        setState(() {
          _isBlocked = !_isBlocked;
          _isBlockLoading = false;
        });
        _loadProfile(); // Profili yenile
      }
    } catch (e) {
      if (mounted) {
        setState(() => _isBlockLoading = false);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('İşlem başarısız: $e')),
        );
      }
    }
  }

  void _showFollowList(String title, Future<List<Map<String, dynamic>>> Function() fetchFn) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (ctx) => DraggableScrollableSheet(
        initialChildSize: 0.5,
        minChildSize: 0.3,
        maxChildSize: 0.85,
        builder: (_, scrollController) => Container(
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: const BorderRadius.vertical(top: Radius.circular(20)),
          ),
          child: Column(
            children: [
              Container(
                margin: const EdgeInsets.only(top: 10, bottom: 6),
                width: 40,
                height: 4,
                decoration: BoxDecoration(
                  color: Colors.grey[300],
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                child: Text(
                  title,
                  style: TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.bold,
                    color: const Color(0xFF0F172A),
                  ),
                ),
              ),
              Divider(height: 1, color: Colors.grey[200]),
              Expanded(
                child: FutureBuilder<List<Map<String, dynamic>>>(
                  future: fetchFn(),
                  builder: (context, snapshot) {
                    if (snapshot.connectionState == ConnectionState.waiting) {
                      return const Center(child: CircularProgressIndicator(color: _primaryOrange));
                    }
                    final users = snapshot.data ?? [];
                    if (users.isEmpty) {
                      return Center(
                        child: Padding(
                          padding: const EdgeInsets.all(32),
                          child: Column(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Icon(Icons.people_outline, size: 48, color: Colors.grey[400]),
                              const SizedBox(height: 12),
                              Text(
                                'Henüz kimse yok',
                                style: TextStyle(color: Colors.grey[500], fontSize: 15),
                              ),
                            ],
                          ),
                        ),
                      );
                    }
                    return ListView.builder(
                      controller: scrollController,
                      itemCount: users.length,
                      itemBuilder: (context, index) {
                        final user = users[index];
                        final username = user['username'] as String;
                        final uid = user['uid'] as String;
                        return ListTile(
                          leading: CircleAvatar(
                            backgroundColor: _primaryOrange.withOpacity(0.1),
                            child: Text(
                              username[0].toUpperCase(),
                              style: const TextStyle(
                                fontWeight: FontWeight.bold,
                                color: _primaryOrange,
                              ),
                            ),
                          ),
                          title: Text(
                            '@$username',
                            style: TextStyle(
                              fontWeight: FontWeight.w600,
                              color: const Color(0xFF0F172A),
                            ),
                          ),
                          trailing: Icon(Icons.chevron_right, color: Colors.grey[400]),
                          onTap: () {
                            Navigator.of(ctx).pop();
                            context.push('/community/user/$uid');
                          },
                        );
                      },
                    );
                  },
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    if (_isLoading) {
      return Scaffold(
        backgroundColor: _bgLight,
        appBar: _buildAppBar(),
        body: const Center(child: CircularProgressIndicator(color: _primaryOrange)),
      );
    }

    if (_userProfile == null) {
      return Scaffold(
        backgroundColor: _bgLight,
        appBar: _buildAppBar(),
        body: Center(
          child: Text(
            'Kullanıcı bulunamadı',
            style: TextStyle(color: Colors.grey[600]),
          ),
        ),
      );
    }

    final profile = _userProfile!;
    final displayName = profile.username ?? profile.firstName ?? 'Kullanıcı';

    return Scaffold(
      backgroundColor: _bgLight,
      body: CustomScrollView(
        slivers: [
          // ─── AppBar ─────────────────────────
          SliverAppBar(
            pinned: true,
            backgroundColor: _bgLight.withOpacity(0.8),
            surfaceTintColor: Colors.transparent,
            elevation: 0,
            leading: IconButton(
              icon: Icon(Icons.arrow_back, color: const Color(0xFF0F172A)),
              onPressed: () => context.pop(),
            ),
            title: Text(
              'Peti',
              style: TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.bold,
                color: const Color(0xFF0F172A),
              ),
            ),
            centerTitle: true,
            actions: [
              if (!_isOwnProfile)
                PopupMenuButton<String>(
                  icon: Icon(Icons.more_horiz, color: const Color(0xFF0F172A)),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                  color: Colors.white,
                  onSelected: (value) {
                    if (value == 'block') _toggleBlock();
                  },
                  itemBuilder: (context) => [
                    PopupMenuItem<String>(
                      value: 'block',
                      child: Row(
                        children: [
                          Icon(
                            _isBlocked ? Icons.check_circle_outline : Icons.block,
                            size: 20,
                            color: _isBlocked ? Colors.green : Colors.red,
                          ),
                          const SizedBox(width: 12),
                          Text(
                            _isBlocked ? 'Engeli Kaldır' : 'Engelle',
                            style: TextStyle(
                              color: _isBlocked ? Colors.green : Colors.red,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                )
              else
                IconButton(
                  icon: Icon(Icons.more_horiz, color: const Color(0xFF0F172A)),
                  onPressed: () {},
                ),
            ],
            bottom: PreferredSize(
              preferredSize: const Size.fromHeight(1),
              child: Container(
                height: 1,
                color: Colors.grey.shade200,
              ),
            ),
          ),

          // ─── Profile Header ─────────────────
          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(24, 28, 24, 0),
              child: Column(
                children: [
                  // Avatar
                  Stack(
                    children: [
                      Container(
                        width: 128,
                        height: 128,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          border: Border.all(
                            color: Colors.white,
                            width: 4,
                          ),
                          boxShadow: [
                            BoxShadow(
                              color: Colors.black.withOpacity(0.1),
                              blurRadius: 12,
                              offset: const Offset(0, 4),
                            ),
                          ],
                        ),
                        child: CircleAvatar(
                          radius: 60,
                          backgroundColor: Colors.grey.shade200,
                          backgroundImage: profile.photoUrl != null ? NetworkImage(profile.photoUrl!) : null,
                          child: profile.photoUrl == null
                              ? Text(
                                  displayName[0].toUpperCase(),
                                  style: TextStyle(
                                    fontSize: 48,
                                    fontWeight: FontWeight.bold,
                                    color: Colors.grey.shade600,
                                  ),
                                )
                              : null,
                        ),
                      ),
                      // Verified badge
                      Positioned(
                        bottom: 4,
                        right: 4,
                        child: Container(
                          width: 28,
                          height: 28,
                          decoration: BoxDecoration(
                            color: _primaryOrange,
                            shape: BoxShape.circle,
                            border: Border.all(
                              color: Colors.white,
                              width: 2,
                            ),
                          ),
                          child: const Icon(Icons.check, color: Colors.white, size: 16),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 16),
                  // Name
                  Text(
                    displayName,
                    style: TextStyle(
                      fontSize: 24,
                      fontWeight: FontWeight.bold,
                      color: const Color(0xFF0F172A),
                      letterSpacing: -0.5,
                    ),
                  ),
                  const SizedBox(height: 4),
                  // Bio
                  Text(
                    'Hayvansever 🐾',
                    style: TextStyle(
                      fontSize: 14,
                      color: const Color(0xFF64748B),
                    ),
                    textAlign: TextAlign.center,
                  ),
                ],
              ),
            ),
          ),

          // ─── Stats Card ─────────────────────
          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(24, 20, 24, 0),
              child: Container(
                padding: const EdgeInsets.symmetric(vertical: 16),
                decoration: BoxDecoration(
                  color: const Color(0xFFF1F5F9),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Row(
                  children: [
                    _buildStat('Paylaşım', _posts.length.toString()),
                    _buildStatDivider(),
                    _buildTappableStat('Takipçi', profile.followerCount.toString(),
                      () => _showFollowList(
                        'Takipçiler',
                        () => ref.read(communityRepositoryProvider).getFollowers(widget.userId),
                      ),
                    ),
                    _buildStatDivider(),
                    _buildTappableStat('Takip', profile.followingCount.toString(),
                      () => _showFollowList(
                        'Takip Edilenler',
                        () => ref.read(communityRepositoryProvider).getFollowing(widget.userId),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),

          // ─── Follow Button ───────────────────
          if (!_isOwnProfile)
            SliverToBoxAdapter(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(24, 20, 24, 0),
                child: SizedBox(
                  width: double.infinity,
                  height: 48,
                  child: ElevatedButton(
                    onPressed: _isFollowLoading ? null : _toggleFollow,
                    style: ElevatedButton.styleFrom(
                      backgroundColor: _isFollowing
                          ? (Colors.grey.shade200)
                          : _primaryOrange,
                      foregroundColor: _isFollowing
                          ? (Colors.grey.shade800)
                          : Colors.white,
                      elevation: _isFollowing ? 0 : 4,
                      shadowColor: _isFollowing ? Colors.transparent : _primaryOrange.withOpacity(0.3),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                    ),
                    child: _isFollowLoading
                        ? const SizedBox(
                            width: 22,
                            height: 22,
                            child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white),
                          )
                        : Text(
                            _isFollowing ? 'Takipten Çık' : 'Takip Et',
                            style: const TextStyle(
                              fontWeight: FontWeight.bold,
                              fontSize: 16,
                            ),
                          ),
                  ),
                ),
              ),
            ),

          // ─── Section Title ───────────────────
          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(24, 28, 24, 12),
              child: Text(
                'Önceden paylaştığı gönderiler',
                style: TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.bold,
                  color: const Color(0xFF0F172A),
                ),
              ),
            ),
          ),

          // ─── Posts List ──────────────────────
          if (_posts.isEmpty)
            SliverFillRemaining(
              hasScrollBody: false,
              child: Center(
                child: Padding(
                  padding: const EdgeInsets.all(32),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(Icons.article_outlined, size: 48, color: Colors.grey[400]),
                      const SizedBox(height: 12),
                      Text(
                        'Henüz gönderi paylaşılmamış',
                        style: TextStyle(color: Colors.grey[500], fontSize: 16),
                      ),
                    ],
                  ),
                ),
              ),
            )
          else
            SliverPadding(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              sliver: SliverList(
                delegate: SliverChildBuilderDelegate(
                  (context, index) => Padding(
                    padding: const EdgeInsets.only(bottom: 16),
                    child: PostCard(post: _posts[index]),
                  ),
                  childCount: _posts.length,
                ),
              ),
            ),

          const SliverToBoxAdapter(child: SizedBox(height: 24)),
        ],
      ),
    );
  }

  PreferredSizeWidget _buildAppBar() {
    return AppBar(
      backgroundColor: _bgLight,
      surfaceTintColor: Colors.transparent,
      elevation: 0,
      leading: IconButton(
        icon: Icon(Icons.arrow_back, color: const Color(0xFF0F172A)),
        onPressed: () => context.pop(),
      ),
      title: Text(
        'Peti',
        style: TextStyle(
          fontSize: 18,
          fontWeight: FontWeight.bold,
          color: const Color(0xFF0F172A),
        ),
      ),
      centerTitle: true,
    );
  }

  Widget _buildStat(String label, String value) {
    return Expanded(
      child: Column(
        children: [
          Text(
            value,
            style: TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.bold,
              color: const Color(0xFF0F172A),
            ),
          ),
          const SizedBox(height: 2),
          Text(
            label,
            style: TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w500,
              color: const Color(0xFF64748B),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildTappableStat(String label, String value, VoidCallback onTap) {
    return Expanded(
      child: GestureDetector(
        onTap: onTap,
        child: Column(
          children: [
            Text(
              value,
              style: TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.bold,
                color: const Color(0xFF0F172A),
              ),
            ),
            const SizedBox(height: 2),
            Text(
              label,
              style: TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w500,
                color: const Color(0xFF64748B),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildStatDivider() {
    return Container(
      height: 32,
      width: 1,
      color: const Color(0xFFE2E8F0),
    );
  }
}
