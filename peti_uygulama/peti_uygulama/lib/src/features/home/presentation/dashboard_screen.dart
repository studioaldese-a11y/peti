import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:google_fonts/google_fonts.dart';
import '../../../shared/widgets/ad_banner_widget.dart';

// ─── Dashboard-only warm color palette ───────────────────────────────────────
class _C {
  static const Color primary = Color(0xFFF48C25);
  static const Color primaryLight = Color(0xFFFFAD5C);

  // Light mode
  static const Color bgLight = Color(0xFFF8F7F5);
  static const Color surfaceLight = Color(0xFFFFFFFF);
  static const Color textPrimaryLight = Color(0xFF1C140D);
  static const Color textSecondaryLight = Color(0xFF9C7349);
  static const Color iconBgLight = Color(0xFFFFF3E0); // orange-100 equiv
  // Border
  static const Color borderLight = Color(0xFFF0F0F0);}

// ─── Plus Jakarta Sans text style helper ─────────────────────────────────────
TextStyle _font({
  double fontSize = 14,
  FontWeight fontWeight = FontWeight.w700,
  Color? color,
  double? height,
  double? letterSpacing,
}) {
  return GoogleFonts.plusJakartaSans(
    fontSize: fontSize,
    fontWeight: fontWeight,
    color: color,
    height: height,
    letterSpacing: letterSpacing,
  );
}

class DashboardScreen extends ConsumerStatefulWidget {
  const DashboardScreen({super.key});

  @override
  ConsumerState<DashboardScreen> createState() => _DashboardScreenState();
}

class _DashboardScreenState extends ConsumerState<DashboardScreen> {
  int _selectedNavIndex = 0;

  @override
  Widget build(BuildContext context) {

    const bg = _C.bgLight;
    const surface = _C.surfaceLight;
    const textPrimary = _C.textPrimaryLight;
    const textSecondary = _C.textSecondaryLight;
    const iconBg = _C.iconBgLight;
    const borderColor = _C.borderLight;

    return Scaffold(
      backgroundColor: bg,
      body: Stack(
        children: [
          // Background pattern image
          Positioned.fill(
            child: Opacity(
              opacity: 0.15,
              child: Image.asset(
                'assets/images/arkaplan.jpg',
                fit: BoxFit.cover,
                repeat: ImageRepeat.repeat,
              ),
            ),
          ),
          SafeArea(
        bottom: false,
        child: Column(
          children: [
            // ─── Header ──────────────────────────────────────
            Padding(
              padding: const EdgeInsets.fromLTRB(24, 16, 24, 0),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Hoşgeldin,',
                            style: _font(
                              fontSize: 14,
                              fontWeight: FontWeight.w500,
                              color: textSecondary,
                            ),
                          ),
                          Text(
                            'Peti',
                            style: _font(
                              fontSize: 30,
                              fontWeight: FontWeight.bold,
                              color: textPrimary,
                              letterSpacing: -0.5,
                            ),
                          ),
                        ],
                      ),
                      // Dark mode toggle
                      GestureDetector(
                        onTap: () {
                          // Theme toggle removed
                        },
                        child: Container(
                          width: 40,
                          height: 40,
                          decoration: BoxDecoration(
                            color: surface,
                            shape: BoxShape.circle,
                            boxShadow: [
                              BoxShadow(
                                color: Colors.black.withOpacity(0.06),
                                blurRadius: 8,
                                offset: const Offset(0, 2),
                              ),
                            ],
                          ),
                          child: AnimatedSwitcher(
                            duration: const Duration(milliseconds: 300),
                            transitionBuilder: (child, animation) {
                              return RotationTransition(
                                turns: Tween(begin: 0.5, end: 1.0).animate(animation),
                                child: FadeTransition(opacity: animation, child: child),
                              );
                            },
                            child: Icon(
                              Icons.notifications_none_rounded,
                              
                              color: textPrimary,
                              size: 22,
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 16),

                  // ─── Search bar ──────────────────────────────
                  Container(
                    height: 48,
                    decoration: BoxDecoration(
                      color: surface,
                      borderRadius: BorderRadius.circular(16),
                      boxShadow: [
                        BoxShadow(
                          color: Colors.black.withOpacity(0.04),
                          blurRadius: 8,
                          offset: const Offset(0, 2),
                        ),
                      ],
                    ),
                    child: Row(
                      children: [
                        const SizedBox(width: 16),
                        Icon(Icons.search, size: 20, color: textSecondary),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Text(
                            'Hizmet, ürün veya veteriner ara...',
                            style: _font(
                              fontSize: 14,
                              color: textSecondary,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 16),

            // ─── Scrollable Content ──────────────────────────
            Expanded(
              child: SingleChildScrollView(
                padding: const EdgeInsets.only(bottom: 100),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // ─── Banner ──────────────────────────────
                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 24),
                      child: Container(
                        decoration: BoxDecoration(
                          gradient: const LinearGradient(
                            colors: [_C.primary, _C.primaryLight],
                            begin: Alignment.centerLeft,
                            end: Alignment.centerRight,
                          ),
                          borderRadius: BorderRadius.circular(16),
                          boxShadow: [
                            BoxShadow(
                              color: _C.primary.withOpacity(0.35),
                              blurRadius: 16,
                              offset: const Offset(0, 6),
                            ),
                          ],
                        ),
                        child: Stack(
                          children: [
                            // Decorative paw icon
                            Positioned(
                              bottom: -12,
                              right: -12,
                              child: Icon(
                                Icons.pets,
                                size: 120,
                                color: Colors.white.withOpacity(0.15),
                              ),
                            ),
                            Padding(
                              padding: const EdgeInsets.all(20),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Container(
                                    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                                    decoration: BoxDecoration(
                                      color: Colors.white.withOpacity(0.2),
                                      borderRadius: BorderRadius.circular(20),
                                    ),
                                    child: Text(
                                      'Premium',
                                      style: _font(
                                        color: Colors.white,
                                        fontSize: 12,
                                        fontWeight: FontWeight.w600,
                                      ),
                                    ),
                                  ),
                                  const SizedBox(height: 8),
                                  Text(
                                    'Peti Plus\'a Geçin',
                                    style: _font(
                                      color: Colors.white,
                                      fontSize: 20,
                                      fontWeight: FontWeight.bold,
                                    ),
                                  ),
                                  const SizedBox(height: 4),
                                  SizedBox(
                                    width: 200,
                                    child: Text(
                                      'Sınırsız veteriner danışmanlığı ve özel indirimler.',
                                      style: _font(
                                        color: Colors.white.withOpacity(0.9),
                                        fontSize: 12,
                                        fontWeight: FontWeight.w500,
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                    const SizedBox(height: 24),

                    // ─── Services title ──────────────────────
                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 24),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Text(
                            'Hizmetler',
                            style: _font(
                              fontSize: 18,
                              fontWeight: FontWeight.bold,
                              color: textPrimary,
                            ),
                          ),
                          Text(
                            'Tümünü gör',
                            style: _font(
                              fontSize: 14,
                              fontWeight: FontWeight.w600,
                              color: _C.primary,
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 12),

                    // ─── Services grid ───────────────────────
                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 24),
                      child: GridView.count(
                        crossAxisCount: 2,
                        mainAxisSpacing: 12,
                        crossAxisSpacing: 12,
                        childAspectRatio: 1.35,
                        shrinkWrap: true,
                        physics: const NeverScrollableScrollPhysics(),
                        children: [
                          _ServiceCard(
                            icon: Icons.storefront_outlined,
                            title: 'Market',
                            subtitle: 'Mama ve aksesuarlar',
                            surface: surface,
                            iconBg: iconBg,
                            textPrimary: textPrimary,
                            textSecondary: textSecondary,
                            onTap: () => context.push('/market'),
                          ),
                          _ServiceCard(
                            icon: Icons.groups_outlined,
                            title: 'Topluluk',
                            subtitle: 'Soru ve cevaplar',
                            surface: surface,
                            iconBg: iconBg,
                            textPrimary: textPrimary,
                            textSecondary: textSecondary,
                            onTap: () => context.push('/community'),
                          ),
                          _ServiceCard(
                            icon: Icons.local_taxi_outlined,
                            title: 'Pet Taksi',
                            subtitle: 'Hızlı ulaşım',
                            surface: surface,
                            iconBg: iconBg,
                            textPrimary: textPrimary,
                            textSecondary: textSecondary,
                            onTap: () => context.push('/pet-taxi'),
                          ),
                          _ServiceCard(
                            icon: Icons.smart_toy_outlined,
                            title: 'Yapay Zeka',
                            subtitle: '7/24 Asistan',
                            surface: surface,
                            iconBg: iconBg,
                            textPrimary: textPrimary,
                            textSecondary: textSecondary,
                            onTap: () => context.push('/ai-chat'),
                          ),
                          _ServiceCard(
                            icon: Icons.monitor_heart_outlined,
                            title: 'Sağlık Takibi',
                            subtitle: 'Aşı ve kontroller',
                            surface: surface,
                            iconBg: iconBg,
                            textPrimary: textPrimary,
                            textSecondary: textSecondary,
                            onTap: () => context.push('/health'),
                          ),
                          _ServiceCard(
                            icon: Icons.pets_outlined,
                            title: 'Sanal Hayvan',
                            subtitle: 'Eğlence',
                            surface: surface,
                            iconBg: iconBg,
                            textPrimary: textPrimary,
                            textSecondary: textSecondary,
                            onTap: () => context.push('/virtual-pet'),
                          ),
                          _ServiceCard(
                            icon: Icons.sports_esports_outlined,
                            title: 'Pet Oyun',
                            subtitle: 'Milo ile oyna',
                            surface: surface,
                            iconBg: iconBg,
                            textPrimary: textPrimary,
                            textSecondary: textSecondary,
                            onTap: () => context.push('/pet-oyun'),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),

            // ─── Banner Reklam ──────────────────────────────
            const Center(child: AdBannerWidget()),
            // ─── Bottom Navigation Bar ──────────────────────
            _buildBottomNavBar(surface, textPrimary, textSecondary, borderColor, bg),
          ],
        ),
      ),
        ],
      ),
    );
  }

  // ─── Bottom Navigation Builder ─────────────────────────────────────────────
  Widget _buildBottomNavBar(
    Color surface,
    Color textPrimary,
    Color textSecondary,
    Color borderColor,
    Color bg,
  ) {
    return Container(
      decoration: BoxDecoration(
        color: surface,
        border: Border(
          top: BorderSide(color: borderColor, width: 1),
        ),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.05),
            blurRadius: 20,
            offset: const Offset(0, -5),
          ),
        ],
      ),
      padding: EdgeInsets.only(
        left: 16,
        right: 16,
        top: 12,
        bottom: MediaQuery.of(context).padding.bottom + 12,
      ),
      child: Row(
        children: [
          // Ana Sayfa
          _buildNavItem(
            icon: Icons.home_rounded,
            label: 'Ana Sayfa',
            index: 0,
            filled: true,
            textPrimary: textPrimary,
            textSecondary: textSecondary,
          ),
          // Harita
          _buildNavItem(
            icon: Icons.map_outlined,
            label: 'Harita',
            index: 1,
            filled: false,
            textPrimary: textPrimary,
            textSecondary: textSecondary,
          ),
          // Center FAB
          Expanded(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Transform.translate(
                  offset: const Offset(0, -20),
                  child: Container(
                    width: 56,
                    height: 56,
                    decoration: BoxDecoration(
                      color: _C.primary,
                      shape: BoxShape.circle,
                      boxShadow: [
                        BoxShadow(
                          color: _C.primary.withOpacity(0.4),
                          blurRadius: 12,
                          offset: const Offset(0, 4),
                        ),
                      ],
                      border: Border.all(
                        color: bg,
                        width: 4,
                      ),
                    ),
                    child: const Icon(Icons.add, color: Colors.white, size: 28),
                  ),
                ),
              ],
            ),
          ),
          // Takvim
          _buildNavItem(
            icon: Icons.calendar_today_outlined,
            label: 'Takvim',
            index: 3,
            filled: false,
            textPrimary: textPrimary,
            textSecondary: textSecondary,
          ),
          // Profil
          _buildNavItem(
            icon: Icons.person_outline,
            label: 'Profil',
            index: 4,
            filled: false,
            textPrimary: textPrimary,
            textSecondary: textSecondary,
          ),
        ],
      ),
    );
  }

  Widget _buildNavItem({
    required IconData icon,
    required String label,
    required int index,
    required bool filled,
    required Color textPrimary,
    required Color textSecondary,
  }) {
    final isSelected = _selectedNavIndex == index;
    return Expanded(
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: () {
          if (index == 1) {
            // Harita → Market (placeholder)
            return;
          }
          if (index == 3) {
            // Takvim
            context.push('/calendar');
            return;
          }
          if (index == 4) {
            // Profil
            context.push('/profile');
            return;
          }
          setState(() {
            _selectedNavIndex = index;
          });
        },
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              icon,
              size: 26,
              color: isSelected ? _C.primary : textSecondary,
            ),
            const SizedBox(height: 2),
            Text(
              label,
              style: _font(
                fontSize: 10,
                fontWeight: isSelected ? FontWeight.w600 : FontWeight.w500,
                color: isSelected ? _C.primary : textSecondary,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// ─── Service Card Widget ─────────────────────────────────────────────────────
class _ServiceCard extends StatelessWidget {
  final IconData icon;
  final String title;
  final String subtitle;
  final Color surface;
  final Color iconBg;
  final Color textPrimary;
  final Color textSecondary;  final VoidCallback onTap;

  const _ServiceCard({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.surface,
    required this.iconBg,
    required this.textPrimary,
    required this.textSecondary,    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: surface,
          borderRadius: BorderRadius.circular(16),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withOpacity(0.04),
              blurRadius: 8,
              offset: const Offset(0, 2),
            ),
          ],
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Container(
              width: 48,
              height: 48,
              decoration: BoxDecoration(
                color: iconBg,
                shape: BoxShape.circle,
              ),
              child: Icon(icon, size: 26, color: _C.primary),
            ),
            const SizedBox(height: 12),
            Text(
              title,
              style: _font(
                fontSize: 14,
                fontWeight: FontWeight.w800,
                color: textPrimary,
                height: 1.2,
              ),
            ),
            const SizedBox(height: 2),
            Text(
              subtitle,
              style: _font(
                fontSize: 10,
                fontWeight: FontWeight.w600,
                color: textSecondary,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
