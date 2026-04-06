import 'dart:ui';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:firebase_auth/firebase_auth.dart';
import '../data/pet_repository.dart';
import '../domain/pet.dart';
import 'package:peti_uygulama/src/features/virtual_pet/domain/pet_enums.dart';
import '../../../shared/widgets/ad_banner_widget.dart';

// ─── Design system ──────────────────────────────────────────────────────────
class _C {
  static const Color primary = Color(0xFFF48C25);
  static const Color bgLight = Color(0xFFF8F7F5);
}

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

// ─── Screen ─────────────────────────────────────────────────────────────────
class VirtualPetScreen extends ConsumerStatefulWidget {
  const VirtualPetScreen({super.key});

  @override
  ConsumerState<VirtualPetScreen> createState() => _VirtualPetScreenState();
}

class _VirtualPetScreenState extends ConsumerState<VirtualPetScreen> {
  bool _isReorderMode = false;

  Color get _bg => _C.bgLight;
  Color get _textPrimary => const Color(0xFF0F172A);

  @override
  Widget build(BuildContext context) {
    final petsAsync = ref.watch(userPetsProvider);

    return petsAsync.when(
      data: (pets) {
        if (pets.isEmpty) return _buildEmptyState();
        return _buildPetListView(pets);
      },
      loading: () => Scaffold(
        backgroundColor: _bg,
        body: const Center(child: CircularProgressIndicator()),
      ),
      error: (err, stack) => Scaffold(
        backgroundColor: _bg,
        body: Center(child: Text('Error: $err')),
      ),
    );
  }

  // ═══════════════════════════════════════════════════════════════════════════
  // PET LIST VIEW — cards shown vertically, each scrollable
  // ═══════════════════════════════════════════════════════════════════════════
  Widget _buildPetListView(List<Pet> pets) {
    return Scaffold(
      backgroundColor: _bg,
      body: SafeArea(
        child: Stack(
          children: [
            Column(
              children: [
                _buildHeader(pets),
                Expanded(
                  child: _isReorderMode
                      ? _buildReorderableList(pets)
                      : ListView.builder(
                          padding: const EdgeInsets.fromLTRB(24, 16, 24, 100),
                          itemCount: pets.length,
                          itemBuilder: (context, index) {
                            return Padding(
                              padding: const EdgeInsets.only(bottom: 20),
                              child: _buildPetCard(pets[index]),
                            );
                          },
                        ),
                ),
              ],
            ),

            // ── FAB ────────────────────────────────────────
            Positioned(
              bottom: 80,
              right: 24,
              child: _buildFAB(),
            ),

            // ── Banner Reklam ─────────────────────────────
            Positioned(
              left: 0,
              right: 0,
              bottom: 56,
              child: const Center(child: AdBannerWidget()),
            ),

            // ── Bottom Nav ─────────────────────────────────
            Positioned(
              left: 0,
              right: 0,
              bottom: 0,
              child: _buildBottomNav(),
            ),
          ],
        ),
      ),
    );
  }

  // ─── Single Pet Card ────────────────────────────────────────────────────
  Widget _buildPetCard(Pet pet) {
    // Card height: 60% of screen, clamped
    final screenH = MediaQuery.of(context).size.height;
    final cardHeight = (screenH * 0.58).clamp(360.0, 500.0);

    return GestureDetector(
      onTap: () => context.push('/virtual-pet/details/${pet.id}'),
      child: Container(
        height: cardHeight,
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(32),
          border: Border.all(
            color: _C.primary.withValues(alpha: 0.20),
          ),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.12),
              blurRadius: 25,
              spreadRadius: -5,
              offset: const Offset(0, 20),
            ),
          ],
        ),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(32),
          child: Stack(
            fit: StackFit.expand,
            children: [
              _buildCardBackground(pet),
              _buildGlassOverlay(),
              _buildCardContent(pet),
              _buildMenuButton(pet),
            ],
          ),
        ),
      ),
    );
  }

  // ─── Card Background ────────────────────────────────────────────────────
  Widget _buildCardBackground(Pet pet) {
    if (pet.avatarUrl != null && pet.avatarUrl!.isNotEmpty) {
      return SizedBox.expand(
        child: Image.network(
          pet.avatarUrl!,
          fit: BoxFit.cover,
          width: double.infinity,
          height: double.infinity,
          loadingBuilder: (context, child, loadingProgress) {
            if (loadingProgress == null) return child;
            return _buildPlaceholderBg(pet);
          },
          errorBuilder: (_, __, ___) => _buildPlaceholderBg(pet),
        ),
      );
    }
    return _buildPlaceholderBg(pet);
  }

  Widget _buildPlaceholderBg(Pet pet) {
    return Container(
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: pet.type == PetType.cat
              ? [const Color(0xFF667EEA), const Color(0xFF764BA2)]
              : [const Color(0xFFFF8A65), const Color(0xFFFF6D00)],
        ),
      ),
      child: Center(
        child: Text(
          pet.type.emoji,
          style: const TextStyle(fontSize: 80),
        ),
      ),
    );
  }

  // ─── Glass Overlay ──────────────────────────────────────────────────────
  Widget _buildGlassOverlay() {
    return Container(
      decoration: const BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          stops: [0.0, 0.4, 1.0],
          colors: [
            Colors.transparent,
            Color(0x66000000),
            Color(0xE6000000),
          ],
        ),
      ),
    );
  }

  // ─── Card Content ───────────────────────────────────────────────────────
  Widget _buildCardContent(Pet pet) {
    return Positioned(
      left: 28,
      right: 28,
      bottom: 24,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          // Breed tag
          if (pet.breed != null && pet.breed!.isNotEmpty)
            Container(
              margin: const EdgeInsets.only(bottom: 8),
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
              decoration: BoxDecoration(
                color: _C.primary.withValues(alpha: 0.20),
                borderRadius: BorderRadius.circular(6),
                border: Border.all(
                  color: _C.primary.withValues(alpha: 0.30),
                ),
              ),
              child: Text(
                pet.breed!.toUpperCase(),
                style: _font(
                  fontSize: 10,
                  fontWeight: FontWeight.bold,
                  color: _C.primary,
                  letterSpacing: 1.5,
                ),
              ),
            ),

          // Pet name
          Text(
            pet.name,
            style: _font(
              fontSize: 40,
              fontWeight: FontWeight.bold,
              color: Colors.white,
              letterSpacing: -1.0,
            ),
          ),

          const SizedBox(height: 16),

          // Stats row: Yaş, Kilo, Cinsiyet
          Container(
            padding: const EdgeInsets.only(top: 16),
            decoration: BoxDecoration(
              border: Border(
                top: BorderSide(
                  color: Colors.white.withValues(alpha: 0.10),
                ),
              ),
            ),
            child: Row(
              children: [
                Expanded(
                  child: _statItem(
                    'YAŞ',
                    pet.age != null ? '${pet.age} Yaş' : '-',
                    Colors.white,
                  ),
                ),
                Expanded(
                  child: _statItem(
                    'KİLO',
                    pet.weight != null
                        ? '${pet.weight!.toStringAsFixed(0)} Kilo'
                        : '-',
                    Colors.white,
                  ),
                ),
                Expanded(
                  child: _statItem(
                    'CİNSİYET',
                    pet.gender?.displayName ?? '-',
                    _C.primary,
                  ),
                ),
              ],
            ),
          ),

          // Schedule row: Yemek, Oyun, Yürüyüş
          Container(
            padding: const EdgeInsets.only(top: 12),
            margin: const EdgeInsets.only(top: 4),
            decoration: BoxDecoration(
              border: Border(
                top: BorderSide(
                  color: Colors.white.withValues(alpha: 0.05),
                ),
              ),
            ),
            child: Row(
              children: [
                Expanded(
                  child: _statItem(
                    'YEMEK SAATİ',
                    pet.feedingSchedules.isNotEmpty
                        ? _formatSchedule(pet.feedingSchedules.first.time)
                        : 'Belirtilmedi',
                    _C.primary,
                    small: true,
                  ),
                ),
                Expanded(
                  child: _statItem(
                    'OYUN SAATİ',
                    pet.playSchedules.isNotEmpty
                        ? _formatSchedule(pet.playSchedules.first.time)
                        : 'Belirtilmedi',
                    _C.primary,
                    small: true,
                  ),
                ),
                Expanded(
                  child: _statItem(
                    'YÜRÜYÜŞ SAATİ',
                    pet.walkSchedules.isNotEmpty
                        ? _formatSchedule(pet.walkSchedules.first.time)
                        : 'Belirtilmedi',
                    _C.primary,
                    small: true,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  String _formatSchedule(TimeOfDay time) {
    final h = time.hour.toString().padLeft(2, '0');
    final m = time.minute.toString().padLeft(2, '0');
    return '$h:$m';
  }

  Widget _statItem(
    String label,
    String value,
    Color valueColor, {
    bool small = false,
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: _font(
            fontSize: 10,
            fontWeight: FontWeight.bold,
            color: Colors.white.withValues(alpha: 0.50),
            letterSpacing: -0.3,
          ),
        ),
        const SizedBox(height: 4),
        Text(
          value,
          style: _font(
            fontSize: small ? 13 : 17,
            fontWeight: FontWeight.bold,
            color: valueColor,
          ),
        ),
      ],
    );
  }

  // ─── Three-dot Menu Button ──────────────────────────────────────────────
  Widget _buildMenuButton(Pet pet) {
    return Positioned(
      top: 12,
      right: 12,
      child: Container(
        decoration: BoxDecoration(
          color: Colors.black.withValues(alpha: 0.25),
          shape: BoxShape.circle,
          border: Border.all(
            color: Colors.white.withValues(alpha: 0.20),
          ),
        ),
        child: ClipOval(
          child: BackdropFilter(
            filter: ImageFilter.blur(sigmaX: 10, sigmaY: 10),
            child: PopupMenuButton<String>(
              icon: const Icon(Icons.more_vert, color: Colors.white, size: 22),
              color: Colors.white,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(12),
              ),
              offset: const Offset(0, 48),
              onSelected: (value) {
                if (value == 'edit') {
                  context.push('/virtual-pet/details/${pet.id}');
                } else if (value == 'delete') {
                  _showDeleteDialog(pet);
                }
              },
              itemBuilder: (context) => [
                PopupMenuItem(
                  value: 'edit',
                  child: Row(
                    children: [
                      Icon(Icons.edit_outlined,
                          size: 20, color: _C.primary),
                      const SizedBox(width: 10),
                      Text('Düzenle',
                          style: _font(
                              fontSize: 14,
                              fontWeight: FontWeight.w600,
                              color: _textPrimary)),
                    ],
                  ),
                ),
                PopupMenuItem(
                  value: 'delete',
                  child: Row(
                    children: [
                      const Icon(Icons.delete_outline,
                          size: 20, color: Colors.red),
                      const SizedBox(width: 10),
                      Text('Sil',
                          style: _font(
                              fontSize: 14,
                              fontWeight: FontWeight.w600,
                              color: Colors.red)),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  // ─── Delete Confirmation Dialog ─────────────────────────────────────────
  void _showDeleteDialog(Pet pet) {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        backgroundColor: Colors.white,
        title: Row(
          children: [
            const Icon(Icons.warning_amber_rounded,
                color: Colors.red, size: 28),
            const SizedBox(width: 10),
            Expanded(
              child: Text(
                'Hayvanı Sil',
                style: _font(
                    fontSize: 18,
                    fontWeight: FontWeight.bold,
                    color: _textPrimary),
              ),
            ),
          ],
        ),
        content: Text(
          '"${pet.name}" hayvanınızı gerçekten silmek istiyor musunuz?',
          style: _font(
            fontSize: 15,
            fontWeight: FontWeight.w500,
            color: const Color(0xFF475569),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(),
            child: Text(
              'İptal',
              style: _font(
                  fontSize: 14,
                  fontWeight: FontWeight.w600,
                  color: _textPrimary),
            ),
          ),
          ElevatedButton(
            onPressed: () async {
              Navigator.of(ctx).pop();
              await _deletePet(pet);
            },
            style: ElevatedButton.styleFrom(
              backgroundColor: Colors.red,
              foregroundColor: Colors.white,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(10),
              ),
            ),
            child: Text(
              'Onaylıyorum',
              style: _font(
                  fontSize: 14,
                  fontWeight: FontWeight.bold,
                  color: Colors.white),
            ),
          ),
        ],
      ),
    );
  }

  Future<void> _deletePet(Pet pet) async {
    final user = FirebaseAuth.instance.currentUser;
    if (user == null) return;
    try {
      await ref.read(petRepositoryProvider).deletePet(user.uid, pet.id);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('${pet.name} silindi')),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Silme hatası: $e')),
        );
      }
    }
  }

  // ─── Reorderable List ───────────────────────────────────────────────────
  Widget _buildReorderableList(List<Pet> pets) {
    return ReorderableListView.builder(
      padding: const EdgeInsets.fromLTRB(24, 16, 24, 100),
      itemCount: pets.length,
      onReorder: (oldIndex, newIndex) async {
        if (oldIndex < newIndex) newIndex -= 1;
        if (oldIndex == newIndex) return;

        final user = FirebaseAuth.instance.currentUser;
        if (user == null) return;

        // Create a mutable copy and move the item
        final reordered = List<Pet>.from(pets);
        final movedPet = reordered.removeAt(oldIndex);
        reordered.insert(newIndex, movedPet);

        // Persist new order to Firestore
        try {
          await ref.read(petRepositoryProvider).reorderPets(user.uid, reordered);
        } catch (e) {
          if (mounted) {
            ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(content: Text('Sıralama hatası: $e')),
            );
          }
        }
      },
      proxyDecorator: (child, index, animation) {
        return AnimatedBuilder(
          animation: animation,
          builder: (context, child) {
            return Material(
              elevation: 8,
              color: Colors.transparent,
              borderRadius: BorderRadius.circular(32),
              child: child,
            );
          },
          child: child,
        );
      },
      itemBuilder: (context, index) {
        final pet = pets[index];
        return Padding(
          key: ValueKey(pet.id),
          padding: const EdgeInsets.only(bottom: 20),
          child: _buildReorderCard(pet),
        );
      },
    );
  }

  Widget _buildReorderCard(Pet pet) {
    return Container(
      height: 80,
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: _C.primary.withValues(alpha: 0.15)),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.05),
            blurRadius: 10,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Row(
        children: [
          const SizedBox(width: 12),
          Icon(Icons.drag_handle, color: _C.primary.withValues(alpha: 0.5)),
          const SizedBox(width: 12),
          CircleAvatar(
            radius: 24,
            backgroundImage: (pet.avatarUrl != null && pet.avatarUrl!.isNotEmpty)
                ? NetworkImage(pet.avatarUrl!)
                : null,
            backgroundColor: _C.primary.withValues(alpha: 0.10),
            child: (pet.avatarUrl == null || pet.avatarUrl!.isEmpty)
                ? Text(pet.type.emoji, style: const TextStyle(fontSize: 24))
                : null,
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  pet.name,
                  style: _font(
                    fontSize: 16,
                    fontWeight: FontWeight.bold,
                    color: _textPrimary,
                  ),
                ),
                if (pet.breed != null && pet.breed!.isNotEmpty)
                  Text(
                    pet.breed!,
                    style: _font(
                      fontSize: 12,
                      fontWeight: FontWeight.w500,
                      color: const Color(0xFF64748B),
                    ),
                  ),
              ],
            ),
          ),
          Icon(Icons.reorder, color: _C.primary.withValues(alpha: 0.4)),
          const SizedBox(width: 16),
        ],
      ),
    );
  }

  // ─── FAB ─────────────────────────────────────────────────────────────────
  Widget _buildFAB() {
    return GestureDetector(
      onTap: () => context.push('/virtual-pet/add'),
      child: Container(
        width: 56,
        height: 56,
        decoration: BoxDecoration(
          color: _C.primary,
          shape: BoxShape.circle,
          border: Border.all(
            color: Colors.white,
            width: 4,
          ),
          boxShadow: [
            BoxShadow(
              color: _C.primary.withValues(alpha: 0.35),
              blurRadius: 16,
              offset: const Offset(0, 6),
            ),
          ],
        ),
        child: const Icon(Icons.add, color: Colors.white, size: 30),
      ),
    );
  }

  // ═══════════════════════════════════════════════════════════════════════════
  // HEADER
  // ═══════════════════════════════════════════════════════════════════════════
  Widget _buildHeader([List<Pet>? pets]) {
    final hasPets = pets != null && pets.isNotEmpty;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 8),
      decoration: BoxDecoration(
        color: _bg.withValues(alpha: 0.80),
        border: Border(
          bottom: BorderSide(
            color: _C.primary.withValues(alpha: 0.10),
          ),
        ),
      ),
      child: ClipRect(
        child: BackdropFilter(
          filter: ImageFilter.blur(sigmaX: 12, sigmaY: 12),
          child: Row(
            children: [
              IconButton(
                onPressed: () {
                  if (_isReorderMode) {
                    setState(() => _isReorderMode = false);
                  } else {
                    context.pop();
                  }
                },
                icon: Icon(Icons.arrow_back, color: _textPrimary),
                style: IconButton.styleFrom(shape: const CircleBorder()),
              ),
              const SizedBox(width: 8),
              Text(
                _isReorderMode ? 'Sıralamayı Düzenle' : 'Sanal Hayvan',
                style: _font(
                  fontSize: 20,
                  fontWeight: FontWeight.bold,
                  color: _textPrimary,
                  letterSpacing: -0.5,
                ),
              ),
              const Spacer(),
              if (hasPets)
                IconButton(
                  onPressed: () {
                    setState(() => _isReorderMode = !_isReorderMode);
                  },
                  icon: Icon(
                    _isReorderMode ? Icons.check : Icons.swap_vert,
                    color: _isReorderMode ? _C.primary : _textPrimary,
                  ),
                  style: IconButton.styleFrom(shape: const CircleBorder()),
                ),
            ],
          ),
        ),
      ),
    );
  }

  // ═══════════════════════════════════════════════════════════════════════════
  // BOTTOM NAV
  // ═══════════════════════════════════════════════════════════════════════════
  Widget _buildBottomNav() {
    final navBg = Colors.white;
    final inactiveColor = const Color(0xFF94A3B8);

    return Container(
      padding: const EdgeInsets.only(left: 16, right: 16, top: 12, bottom: 8),
      decoration: BoxDecoration(
        color: navBg,
        border: Border(
          top: BorderSide(
            color: _C.primary.withValues(alpha: 0.10),
          ),
        ),
      ),
      child: SafeArea(
        top: false,
        child: Row(
          children: [
            _navItem(
              icon: Icons.home_outlined,
              label: 'ANA SAYFA',
              color: inactiveColor,
              onTap: () => context.go('/'),
            ),
            _navItem(
              icon: Icons.pets,
              label: 'SANAL HAYVAN',
              color: _C.primary,
              filled: true,
              onTap: () {},
            ),
            _navItem(
              icon: Icons.calendar_month_outlined,
              label: 'RANDEVU',
              color: inactiveColor,
              onTap: () => context.push('/calendar'),
            ),
            _navItem(
              icon: Icons.person_outline,
              label: 'PROFİL',
              color: inactiveColor,
              onTap: () => context.push('/profile'),
            ),
          ],
        ),
      ),
    );
  }

  Widget _navItem({
    required IconData icon,
    required String label,
    required Color color,
    bool filled = false,
    required VoidCallback onTap,
  }) {
    return Expanded(
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: onTap,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, size: 26, color: color),
            const SizedBox(height: 4),
            Text(
              label,
              style: _font(
                fontSize: 10,
                fontWeight: filled ? FontWeight.bold : FontWeight.w500,
                color: color,
                letterSpacing: -0.3,
              ),
            ),
          ],
        ),
      ),
    );
  }

  // ═══════════════════════════════════════════════════════════════════════════
  // EMPTY STATE
  // ═══════════════════════════════════════════════════════════════════════════
  Widget _buildEmptyState() {
    final textSecondary = const Color(0xFF475569);

    return Scaffold(
      backgroundColor: _bg,
      body: SafeArea(
        child: Column(
          children: [
            _buildHeader(),
            Expanded(
              child: Center(
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 24),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Container(
                        width: 192,
                        height: 192,
                        decoration: BoxDecoration(
                          color: _C.primary
                              .withValues(alpha: 0.05),
                          shape: BoxShape.circle,
                        ),
                        child: Stack(
                          alignment: Alignment.center,
                          children: [
                            Container(
                              width: 192,
                              height: 192,
                              decoration: BoxDecoration(
                                shape: BoxShape.circle,
                                color: _C.primary.withValues(alpha: 0.1),
                              ),
                            ),
                            const Icon(
                              Icons.pets,
                              size: 100,
                              color: _C.primary,
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 32),
                      Text(
                        'Henüz Evcil Hayvanınızı\nEklemediniz',
                        textAlign: TextAlign.center,
                        style: _font(
                          fontSize: 24,
                          fontWeight: FontWeight.bold,
                          color: _textPrimary,
                          letterSpacing: -0.5,
                        ),
                      ),
                      const SizedBox(height: 12),
                      Text(
                        'Sanal maceraya başlamak için ilk dostunuzu\nhemen ekleyin.',
                        textAlign: TextAlign.center,
                        style: _font(
                          fontSize: 16,
                          fontWeight: FontWeight.w400,
                          color: textSecondary,
                          height: 1.5,
                        ),
                      ),
                      const SizedBox(height: 32),
                      SizedBox(
                        width: 280,
                        height: 56,
                        child: ElevatedButton.icon(
                          onPressed: () => context.push('/virtual-pet/add'),
                          icon: const Icon(Icons.add, color: Colors.white),
                          label: Text(
                            'Evcil Hayvan Ekle',
                            style: _font(
                              fontSize: 16,
                              fontWeight: FontWeight.bold,
                              color: Colors.white,
                            ),
                          ),
                          style: ElevatedButton.styleFrom(
                            backgroundColor: _C.primary,
                            foregroundColor: Colors.white,
                            elevation: 4,
                            shadowColor: _C.primary.withValues(alpha: 0.3),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(12),
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
            _buildBottomNav(),
          ],
        ),
      ),
    );
  }
}
