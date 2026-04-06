import 'package:flutter/material.dart';
import '../../../shared/widgets/ad_banner_widget.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../auth/data/auth_repository.dart';
import '../data/firebase_community_repository.dart';
import 'community_feed_screen.dart';
import 'notifications_screen.dart';
import 'user_profile_screen.dart';

class CommunityMainScreen extends ConsumerStatefulWidget {
  const CommunityMainScreen({super.key});

  @override
  ConsumerState<CommunityMainScreen> createState() =>
      _CommunityMainScreenState();
}

class _CommunityMainScreenState extends ConsumerState<CommunityMainScreen> {
  int _currentIndex = 0;

  static const Color _primaryOrange = Color(0xFFEC5B13);

  @override
  Widget build(BuildContext context) {
    final user = ref.watch(authStateChangesProvider).value;

    return Scaffold(
      body: IndexedStack(
        index: _currentIndex,
        children: [
          const CommunityFeedScreen(),
          NotificationsScreen(onBack: () => setState(() => _currentIndex = 0)),
          if (user != null)
            UserProfileScreen(userId: user.uid)
          else
            const Center(child: Text('Giriş yapmanız gerekiyor')),
        ],
      ),
      bottomNavigationBar: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          const AdBannerWidget(),
          Container(
        decoration: BoxDecoration(
          color: Colors.white,
          boxShadow: [
            BoxShadow(
              color: Colors.black.withOpacity(0.06),
              blurRadius: 12,
              offset: const Offset(0, -2),
            ),
          ],
        ),
        child: BottomNavigationBar(
          currentIndex: _currentIndex,
          onTap: (index) => setState(() => _currentIndex = index),
          type: BottomNavigationBarType.fixed,
          backgroundColor: Colors.white,
          selectedItemColor: _primaryOrange,
          unselectedItemColor: Colors.grey[400],
          selectedFontSize: 12,
          unselectedFontSize: 12,
          elevation: 0,
          items: [
            const BottomNavigationBarItem(
              icon: Icon(Icons.home_outlined),
              activeIcon: Icon(Icons.home),
              label: 'Ana Sayfa',
            ),
            BottomNavigationBarItem(
              icon: _buildInboxIcon(),
              activeIcon: _buildInboxIcon(isActive: true),
              label: 'Gelen Kutusu',
            ),
            const BottomNavigationBarItem(
              icon: Icon(Icons.person_outline),
              activeIcon: Icon(Icons.person),
              label: 'Profil',
            ),
          ],
        ),
      ),
        ],
      ),
    );
  }

  Widget _buildInboxIcon({bool isActive = false}) {
    final user = ref.watch(authStateChangesProvider).value;
    final icon = Icon(
      isActive ? Icons.mail : Icons.mail_outline,
    );

    if (user == null) return icon;

    return StreamBuilder<int>(
      stream: ref
          .read(communityRepositoryProvider)
          .watchUnreadNotificationCount(user.uid),
      builder: (context, snapshot) {
        final unreadCount = snapshot.data ?? 0;
        return Stack(
          clipBehavior: Clip.none,
          children: [
            icon,
            if (unreadCount > 0)
              Positioned(
                right: -6,
                top: -4,
                child: Container(
                  padding: const EdgeInsets.all(3),
                  decoration: const BoxDecoration(
                    color: _primaryOrange,
                    shape: BoxShape.circle,
                  ),
                  constraints:
                      const BoxConstraints(minWidth: 16, minHeight: 16),
                  child: Text(
                    unreadCount > 9 ? '9+' : '$unreadCount',
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 9,
                      fontWeight: FontWeight.bold,
                    ),
                    textAlign: TextAlign.center,
                  ),
                ),
              ),
          ],
        );
      },
    );
  }
}
