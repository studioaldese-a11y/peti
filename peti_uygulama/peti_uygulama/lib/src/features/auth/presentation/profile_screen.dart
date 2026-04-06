import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:image_picker/image_picker.dart';
import 'package:image_cropper/image_cropper.dart';
import 'package:firebase_storage/firebase_storage.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import '../data/auth_repository.dart';
import '../data/user_repository.dart';
import '../../virtual_pet/data/pet_repository.dart';
import '../../virtual_pet/domain/pet.dart';
import '../../virtual_pet/domain/pet_enums.dart';
import '../../../shared/theme/app_colors.dart';

class ProfileScreen extends ConsumerStatefulWidget {
  const ProfileScreen({super.key});

  @override
  ConsumerState<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends ConsumerState<ProfileScreen> {
  bool _isUploadingPhoto = false;

  static const Color primary = Color(0xFFf48c25);
  static const Color bgLight = Color(0xFFf8f7f5);
  static const Color surfaceLight = Color(0xFFffffff);
  static const Color textMain = Color(0xFF1c140d);  static const Color textSecondary = Color(0xFF9c7349);
  void _showError(String msg) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(msg), backgroundColor: Colors.red));
  }

  void _showSuccess(String msg) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(msg), backgroundColor: Colors.green));
  }

  Future<void> _changeProfilePhoto() async {
    try {
      final picker = ImagePicker();
      final picked = await picker.pickImage(
        source: ImageSource.gallery,
        maxWidth: 1080,
        maxHeight: 1080,
        imageQuality: 90,
      );
      if (picked == null) return;

      final cropped = await ImageCropper().cropImage(
        sourcePath: picked.path,
        aspectRatio: const CropAspectRatio(ratioX: 1, ratioY: 1),
        compressQuality: 85,
        maxWidth: 512,
        maxHeight: 512,
        uiSettings: [
          AndroidUiSettings(
            toolbarTitle: 'Profil Fotoğrafı',
            toolbarColor: primary,
            statusBarColor: primary,
            toolbarWidgetColor: Colors.white,
            activeControlsWidgetColor: primary,
            lockAspectRatio: true,
            hideBottomControls: false,
            showCropGrid: true,
          ),
          IOSUiSettings(
            title: 'Profil Fotoğrafı',
            aspectRatioLockEnabled: true,
            resetAspectRatioEnabled: false,
          ),
        ],
      );
      if (cropped == null) return;

      final file = File(cropped.path);
      final confirmed = await _showPhotoConfirmation(file);
      if (confirmed != true) return;

      setState(() => _isUploadingPhoto = true);

      final user = ref.read(authStateChangesProvider).value;
      if (user == null) throw Exception('Oturum açılmamış');

      final firestore = FirebaseFirestore.instance;
      await firestore.collection('profile_photo_moderation').doc(user.uid).delete().catchError((_) {});

      final storageRef = FirebaseStorage.instance
          .ref()
          .child('profile_pictures')
          .child('pending')
          .child(user.uid)
          .child('photo.jpg');

      await storageRef.putFile(
        file,
        SettableMetadata(contentType: 'image/jpeg'),
      );

      String? moderationStatus;
      for (int i = 0; i < 15; i++) {
        await Future.delayed(const Duration(seconds: 2));
        final doc = await firestore
            .collection('profile_photo_moderation')
            .doc(user.uid)
            .get();
        if (doc.exists) {
          moderationStatus = doc.data()?['status'] as String?;
          if (moderationStatus != null) break;
        }
      }

      if (!mounted) return;

      setState(() => _isUploadingPhoto = false);
      if (moderationStatus == 'approved') {
        final modDoc = await firestore
            .collection('profile_photo_moderation')
            .doc(user.uid)
            .get();
        final newUrl = modDoc.data()?['photoUrl'] as String?;
        if (newUrl != null) {
          imageCache.clear();
          imageCache.clearLiveImages();
        }
        ref.invalidate(currentUserProfileProvider);
        _showSuccess('Profil fotoğrafı güncellendi!');
      } else if (moderationStatus == 'rejected') {
        _showError('Bu fotoğraf uygunsuz içerik barındırıyor.');
      } else {
        _showError('Fotoğraf denetimi zaman aşımına uğradı. Lütfen tekrar deneyin.');
      }
    } catch (e) {
      if (mounted) {
        setState(() => _isUploadingPhoto = false);
        _showError('Fotoğraf yüklenemedi: $e');
      }
    }
  }

  Future<bool?> _showPhotoConfirmation(File imageFile) {
    return showDialog<bool>(
      context: context,
      barrierDismissible: false,
      builder: (ctx) {
        final dlgTheme = Theme.of(ctx);
        return Dialog(
          backgroundColor: dlgTheme.colorScheme.surface,
          insetPadding: const EdgeInsets.all(24),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Text(
                  'Profil Fotoğrafı',
                  style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
                ),
                const SizedBox(height: 8),
                Text(
                  'Bu fotoğrafı profil resminiz olarak kullanmak istiyor musunuz?',
                  textAlign: TextAlign.center,
                  style: TextStyle(color: Colors.grey[600], fontSize: 14),
                ),
                const SizedBox(height: 24),
                Container(
                  width: 200,
                  height: 200,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    boxShadow: [
                      BoxShadow(
                        color: primary.withOpacity(0.25),
                        blurRadius: 20,
                        offset: const Offset(0, 8),
                      ),
                    ],
                    image: DecorationImage(
                      image: FileImage(imageFile),
                      fit: BoxFit.cover,
                    ),
                  ),
                ),
                const SizedBox(height: 32),
                Row(
                  children: [
                    Expanded(
                      child: OutlinedButton(
                        onPressed: () => Navigator.of(ctx).pop(false),
                        style: OutlinedButton.styleFrom(
                          padding: const EdgeInsets.symmetric(vertical: 14),
                          side: BorderSide(color: Colors.grey[300]!),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(12),
                          ),
                        ),
                        child: const Text('İptal', style: TextStyle(fontWeight: FontWeight.w600, color: Colors.grey)),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: ElevatedButton(
                        onPressed: () => Navigator.of(ctx).pop(true),
                        style: ElevatedButton.styleFrom(
                          backgroundColor: primary,
                          foregroundColor: Colors.white,
                          padding: const EdgeInsets.symmetric(vertical: 14),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(12),
                          ),
                          elevation: 0,
                        ),
                        child: const Text('Onayla', style: TextStyle(fontWeight: FontWeight.bold)),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  void _showBlockedUsers() {
    final user = ref.read(authStateChangesProvider).value;
    if (user == null) return;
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
            color: surfaceLight,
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
                  'Engellediklerim',
                  style: TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.bold,
                    color: textMain,
                  ),
                ),
              ),
              Divider(height: 1, color: Colors.grey[200]),
              Expanded(
                child: _BlockedUsersList(
                  userId: user.uid,
                  scrollController: scrollController,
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
    final profileAsync = ref.watch(currentUserProfileProvider);
    final petAsync = ref.watch(userPetsProvider);
    final currentBg = bgLight;
    final currentSurface = surfaceLight;
    final currentTextMain = textMain;
    final currentTextSec = textSecondary;

    return Scaffold(
      backgroundColor: currentBg,
      body: SafeArea(
        child: Column(
          children: [
            // Top Bar
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 8.0, vertical: 8.0),
              child: Row(
                children: [
                  IconButton(
                    icon: Icon(Icons.arrow_back, color: currentTextMain),
                    onPressed: () => context.pop(),
                  ),
                  Expanded(
                    child: Text(
                      'Profilim',
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.bold,
                        color: currentTextMain,
                      ),
                    ),
                  ),
                  const SizedBox(width: 48), // Balance for centering
                ],
              ),
            ),
            
            // Main Content
            Expanded(
              child: profileAsync.when(
                loading: () => const Center(child: CircularProgressIndicator(color: primary)),
                error: (e, _) => Center(child: Text('Hata: $e')),
                data: (profile) {
                  if (profile == null) return const Center(child: Text('Profil bulunamadı.'));

                  final nameDisplay = '${profile.firstName ?? ''} ${profile.lastName ?? ''}'.trim();
                  final displayName = nameDisplay.isEmpty ? (profile.username ?? 'Kullanıcı') : nameDisplay;

                  return RefreshIndicator(
                    color: primary,
                    onRefresh: () async {
                      ref.invalidate(currentUserProfileProvider);
                      ref.invalidate(userPetsProvider);
                    },
                    child: ListView(
                      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                      children: [
                        // Avatar Section
                        Center(
                          child: Column(
                            children: [
                              GestureDetector(
                                onTap: _isUploadingPhoto ? null : _changeProfilePhoto,
                                child: Stack(
                                  children: [
                                    Container(
                                      width: 120,
                                      height: 120,
                                      decoration: BoxDecoration(
                                        shape: BoxShape.circle,
                                        border: Border.all(color: currentSurface, width: 4),
                                        boxShadow: [
                                          BoxShadow(
                                            color: Colors.black.withOpacity(0.1),
                                            blurRadius: 10,
                                            offset: const Offset(0, 4),
                                          ),
                                        ],
                                        image: profile.photoUrl != null
                                            ? DecorationImage(
                                                image: NetworkImage(profile.photoUrl!),
                                                fit: BoxFit.cover,
                                              )
                                            : null,
                                      ),
                                      child: profile.photoUrl == null
                                          ? Container(
                                              decoration: BoxDecoration(
                                                shape: BoxShape.circle,
                                                color: Colors.grey.shade300,
                                              ),
                                              child: const Center(
                                                child: Icon(Icons.person, size: 60, color: Colors.grey),
                                              ),
                                            )
                                          : null,
                                    ),
                                    Positioned(
                                      bottom: 0,
                                      right: 0,
                                      child: Container(
                                        padding: const EdgeInsets.all(8),
                                        decoration: BoxDecoration(
                                          color: primary,
                                          shape: BoxShape.circle,
                                          boxShadow: [
                                            BoxShadow(color: Colors.black.withOpacity(0.2), blurRadius: 4),
                                          ],
                                        ),
                                        child: _isUploadingPhoto
                                            ? const SizedBox(width: 14, height: 14, child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2))
                                            : const Icon(Icons.edit, size: 14, color: Colors.white),
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                              const SizedBox(height: 16),
                              Text(
                                displayName,
                                style: TextStyle(fontSize: 24, fontWeight: FontWeight.bold, color: currentTextMain),
                              ),
                              const SizedBox(height: 4),
                              Text(
                                '@${profile.username ?? 'kullanıcı'}',
                                style: TextStyle(fontSize: 14, color: currentTextSec),
                              ),
                              const SizedBox(height: 8),
                              Container(
                                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
                                decoration: BoxDecoration(
                                  color: primary.withOpacity(0.1),
                                  borderRadius: BorderRadius.circular(20),
                                ),
                                child: Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    const Icon(Icons.verified, size: 14, color: primary),
                                    const SizedBox(width: 4),
                                    Text(
                                      profile.isAdmin ? 'ADMİN' : 'PREMİUM ÜYE',
                                      style: const TextStyle(fontSize: 10, fontWeight: FontWeight.bold, color: primary, letterSpacing: 0.5),
                                    ),
                                  ],
                                ),
                              ),
                            ],
                          ),
                        ),
                        
                        const SizedBox(height: 32),

                        // Pet Card
                        Container(
                          padding: const EdgeInsets.all(20),
                          decoration: BoxDecoration(
                            color: currentSurface,
                            borderRadius: BorderRadius.circular(24),
                            border: Border.all(color: primary.withOpacity(0.05)),
                            boxShadow: [
                              BoxShadow(color: Colors.black.withOpacity(0.02), blurRadius: 10, offset: const Offset(0, 4)),
                            ],
                          ),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Row(
                                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                children: [
                                  Text('Evcil Hayvanlarım', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: currentTextMain)),
                                  GestureDetector(
                                    onTap: () => context.push('/virtual-pet'),
                                    child: const Row(
                                      children: [
                                        Text('Tümünü gör', style: TextStyle(color: primary, fontSize: 13, fontWeight: FontWeight.w500)),
                                        Icon(Icons.chevron_right, size: 18, color: primary),
                                      ],
                                    ),
                                  ),
                                ],
                              ),
                              const SizedBox(height: 16),
                              
                              petAsync.when(
                                loading: () => const Center(child: Padding(padding: EdgeInsets.all(20), child: CircularProgressIndicator(color: primary))),
                                error: (_, __) => _buildEmptyPetState(currentTextMain, currentTextSec),
                                data: (petList) {
                                  if (petList.isEmpty) {
                                    return _buildEmptyPetState(currentTextMain, currentTextSec);
                                  }
                                  final pet = petList.first;
                                  return Row(
                                    children: [
                                      Container(
                                        width: 80,
                                        height: 80,
                                        decoration: BoxDecoration(
                                          borderRadius: BorderRadius.circular(20),
                                          color: primary.withOpacity(0.1),
                                          image: pet.avatarUrl != null && pet.avatarUrl!.isNotEmpty
                                              ? DecorationImage(
                                                  image: NetworkImage(pet.avatarUrl!),
                                                  fit: BoxFit.cover,
                                                )
                                              : null,
                                        ),
                                        child: Center(
                                            child: pet.avatarUrl != null && pet.avatarUrl!.isNotEmpty
                                              ? null 
                                              : Text(
                                                  pet.type == PetType.cat ? '🐱' : '🐶',
                                                  style: const TextStyle(fontSize: 40),
                                                ),
                                        ),
                                      ),
                                      const SizedBox(width: 16),
                                      Expanded(
                                        child: Column(
                                          crossAxisAlignment: CrossAxisAlignment.start,
                                          children: [
                                            Row(
                                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                              children: [
                                                Expanded(
                                                  child: Column(
                                                    crossAxisAlignment: CrossAxisAlignment.start,
                                                    children: [
                                                      Text(pet.name, style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: currentTextMain)),
                                                      Text(pet.type == PetType.cat ? 'Kedi' : 'Köpek', style: TextStyle(fontSize: 14, color: currentTextSec)),
                                                    ],
                                                  ),
                                                ),
                                                Container(
                                                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                                                  decoration: BoxDecoration(
                                                    color: Colors.blue.withOpacity(0.1),
                                                    borderRadius: BorderRadius.circular(8),
                                                  ),
                                                  child: Text(pet.gender?.displayName ?? 'Bilinmiyor', style: const TextStyle(fontSize: 12, fontWeight: FontWeight.bold, color: Colors.blue)),
                                                ),
                                              ],
                                            ),
                                            const SizedBox(height: 12),
                                            Row(
                                              children: [
                                                Column(
                                                  crossAxisAlignment: CrossAxisAlignment.start,
                                                  children: [
                                                    Text('YAŞ', style: TextStyle(fontSize: 10, color: currentTextSec, letterSpacing: 0.5)),
                                                    Text(pet.age != null ? '${pet.age} Yıl' : '-', style: TextStyle(fontSize: 14, fontWeight: FontWeight.w500, color: currentTextMain)),
                                                  ],
                                                ),
                                                const SizedBox(width: 16),
                                                Container(width: 1, height: 24, color: primary.withOpacity(0.1)),
                                                const SizedBox(width: 16),
                                                Column(
                                                  crossAxisAlignment: CrossAxisAlignment.start,
                                                  children: [
                                                    Text('AĞIRLIK', style: TextStyle(fontSize: 10, color: currentTextSec, letterSpacing: 0.5)),
                                                    Text(pet.weight != null ? '${pet.weight!.toStringAsFixed(0)} kg' : '-', style: TextStyle(fontSize: 14, fontWeight: FontWeight.w500, color: currentTextMain)),
                                                  ],
                                                ),
                                              ],
                                            ),
                                          ],
                                        ),
                                      ),
                                    ],
                                  );
                                },
                              ),

                              const SizedBox(height: 16),
                              Divider(color: primary.withOpacity(0.05)),
                              const SizedBox(height: 12),
                              Row(
                                children: [
                                  Expanded(
                                    child: FilledButton.tonalIcon(
                                      onPressed: () => context.push('/health'),
                                      icon: const Icon(Icons.medical_services, size: 18, color: primary),
                                      label: Text('Sağlık Takibi', style: TextStyle(color: currentTextMain)),
                                      style: FilledButton.styleFrom(
                                        backgroundColor: currentBg,
                                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                                        padding: const EdgeInsets.symmetric(vertical: 12),
                                      ),
                                    ),
                                  ),
                                  const SizedBox(width: 12),
                                  Expanded(
                                      child: FilledButton.tonalIcon(
                                        onPressed: () {
                                          petAsync.maybeWhen(
                                            data: (pets) {
                                              if (pets.isNotEmpty) {
                                                context.push('/virtual-pet/details/${pets.first.id}');
                                              }
                                            },
                                            orElse: () {},
                                          );
                                        },
                                        icon: const Icon(Icons.edit, size: 18, color: primary),
                                        label: Text('Düzenle', style: TextStyle(color: currentTextMain)),
                                      style: FilledButton.styleFrom(
                                        backgroundColor: currentBg,
                                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                                        padding: const EdgeInsets.symmetric(vertical: 12),
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            ],
                          ),
                        ),

                        const SizedBox(height: 24),

                        // Quick Access Grid
                        Padding(
                          padding: const EdgeInsets.only(left: 4, bottom: 12),
                          child: Text('Hızlı Erişim', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: currentTextMain)),
                        ),
                        
                        Row(
                          children: [
                            Expanded(child: _buildQuickAccessCard(
                              title: 'Sanal Hayvan',
                              subtitle: 'Durum: Mutlu 😊',
                              icon: Icons.pets,
                              iconBgColor: Colors.orange.withOpacity(0.15),
                              iconColor: primary,
                              onTap: () => context.push('/virtual-pet'),
                            )),
                            const SizedBox(width: 12),
                            Expanded(child: _buildQuickAccessCard(
                              title: 'Ayarlar',
                              subtitle: 'Uygulama & Hesap',
                              icon: Icons.settings,
                              iconBgColor: Colors.grey.withOpacity(0.15),
                              iconColor: Colors.grey.shade600,
                              onTap: () => context.push('/profile-settings'),
                            )),
                          ],
                        ),
                        const SizedBox(height: 12),
                        Row(
                          children: [
                            Expanded(child: _buildQuickAccessCard(
                              title: 'Engellediklerim',
                              subtitle: 'Gizlilik',
                              icon: Icons.block,
                              iconBgColor: Colors.red.withOpacity(0.1),
                              iconColor: Colors.red.shade400,
                              onTap: _showBlockedUsers,
                            )),
                            const SizedBox(width: 12),
                            Expanded(child: _buildQuickAccessCard(
                              title: 'Çıkış Yap',
                              subtitle: 'Oturumu Kapat',
                              icon: Icons.logout,
                              iconBgColor: Colors.red.withOpacity(0.1),
                              iconColor: Colors.red,
                              onTap: () async {
                                await ref.read(authRepositoryProvider).signOut();
                                if (context.mounted) context.go('/login');
                              },
                            )),
                          ],
                        ),

                        const SizedBox(height: 24),

                        // Banner
                        Container(
                          padding: const EdgeInsets.all(16),
                          decoration: BoxDecoration(
                            gradient: const LinearGradient(
                              colors: [primary, Color(0xFFFB923C)], // primary to orange-400
                            ),
                            borderRadius: BorderRadius.circular(16),
                            boxShadow: [
                              BoxShadow(color: primary.withOpacity(0.3), blurRadius: 10, offset: const Offset(0, 4)),
                            ],
                          ),
                          child: Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  const Text("Peti Plus'a Geç", style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: Colors.white)),
                                  const SizedBox(height: 4),
                                  Text("Sınırsız veteriner danışmanlığı", style: TextStyle(fontSize: 13, color: Colors.white.withOpacity(0.9))),
                                ],
                              ),
                              ElevatedButton(
                                onPressed: () {},
                                style: ElevatedButton.styleFrom(
                                  backgroundColor: Colors.white,
                                  foregroundColor: primary,
                                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                                ),
                                child: const Text('İncele', style: TextStyle(fontWeight: FontWeight.bold)),
                              ),
                            ],
                          ),
                        ),
                        
                        const SizedBox(height: 90), // Bottom padding for nav bar logic if any
                      ],
                    ),
                  );
                },
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildEmptyPetState(Color textMain, Color textSec) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 16),
      child: Row(
        children: [
          Container(
            width: 56,
            height: 56,
            decoration: BoxDecoration(
              color: primary.withOpacity(0.1),
              borderRadius: BorderRadius.circular(16),
            ),
            child: const Icon(Icons.pets, color: primary, size: 28),
          ),
          const SizedBox(width: 16),
          Expanded(
            child: Text(
              'Henüz hiç evcil hayvanınız yok.',
              style: TextStyle(
                fontSize: 15,
                fontWeight: FontWeight.w500,
                color: textSec,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildMockPetCard(Color textMain, Color textSec) {
    return Row(
      children: [
        Container(
          width: 80,
          height: 80,
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(20),
            color: bgLight,
            image: const DecorationImage(
              image: NetworkImage('https://images.unsplash.com/photo-1552053831-71594a27632d?auto=format&fit=crop&q=80&w=150'),
              fit: BoxFit.cover,
            ),
          ),
        ),
        const SizedBox(width: 16),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text('Boncuk', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: textMain)),
                        Text('Golden Retriever', style: TextStyle(fontSize: 14, color: textSec)),
                      ],
                    ),
                  ),
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                    decoration: BoxDecoration(
                      color: Colors.blue.withOpacity(0.1),
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: const Text('Erkek', style: TextStyle(fontSize: 12, fontWeight: FontWeight.bold, color: Colors.blue)),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              Row(
                children: [
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('YAŞ', style: TextStyle(fontSize: 10, color: textSec, letterSpacing: 0.5)),
                      Text('3 Yıl', style: TextStyle(fontSize: 14, fontWeight: FontWeight.w500, color: textMain)),
                    ],
                  ),
                  const SizedBox(width: 16),
                  Container(width: 1, height: 24, color: primary.withOpacity(0.1)),
                  const SizedBox(width: 16),
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('AĞIRLIK', style: TextStyle(fontSize: 10, color: textSec, letterSpacing: 0.5)),
                      Text('28 kg', style: TextStyle(fontSize: 14, fontWeight: FontWeight.w500, color: textMain)),
                    ],
                  ),
                ],
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildQuickAccessCard({
    required String title,
    required String subtitle,
    required IconData icon,
    required Color iconBgColor,
    required Color iconColor,
    required VoidCallback onTap,
  }) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: surfaceLight,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(color: primary.withOpacity(0.05)),
          boxShadow: [
            BoxShadow(color: Colors.black.withOpacity(0.02), blurRadius: 8, offset: const Offset(0, 4)),
          ],
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Container(
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(
                color: iconBgColor,
                shape: BoxShape.circle,
              ),
              child: Icon(icon, color: iconColor, size: 24),
            ),
            const SizedBox(height: 12),
            Text(title, style: TextStyle(fontSize: 15, fontWeight: FontWeight.bold, color: textMain)),
            const SizedBox(height: 4),
            RichText(
              text: TextSpan(
                style: TextStyle(fontSize: 12, color: textSecondary),
                children: _parseSubtitle(subtitle),
              ),
            ),
          ],
        ),
      ),
    );
  }

  List<TextSpan> _parseSubtitle(String text) {
    if (text.contains('Mutlu 😊')) {
      final parts = text.split('Mutlu 😊');
      return [
        TextSpan(text: parts[0]),
        const TextSpan(text: 'Mutlu 😊', style: TextStyle(color: Colors.green, fontWeight: FontWeight.w500)),
        TextSpan(text: parts.length > 1 ? parts[1] : ''),
      ];
    }
    return [TextSpan(text: text)];
  }
}

// ─── Blocked Users List Widget ───

class _BlockedUsersList extends StatefulWidget {
  final String userId;
  final ScrollController scrollController;
  const _BlockedUsersList({
    required this.userId,
    required this.scrollController,  });

  @override
  State<_BlockedUsersList> createState() => _BlockedUsersListState();
}

class _BlockedUsersListState extends State<_BlockedUsersList> {
  List<Map<String, dynamic>> _blockedUsers = [];
  bool _isLoading = true;
  final Set<String> _unblocking = {};

  @override
  void initState() {
    super.initState();
    _loadBlockedUsers();
  }

  Future<void> _loadBlockedUsers() async {
    try {
      final firestore = FirebaseFirestore.instance;
      final snapshot = await firestore
          .collection('users')
          .doc(widget.userId)
          .collection('blocked_users')
          .get();

      final List<Map<String, dynamic>> users = [];
      for (final doc in snapshot.docs) {
        final userDoc = await firestore.collection('users').doc(doc.id).get();
        if (userDoc.exists) {
          users.add({
            'uid': doc.id,
            'username': userDoc.data()?['username'] ?? 'Kullanıcı',
            'firstName': userDoc.data()?['firstName'] ?? '',
            'photoUrl': userDoc.data()?['photoUrl'],
          });
        }
      }

      if (mounted) {
        setState(() {
          _blockedUsers = users;
          _isLoading = false;
        });
      }
    } catch (e) {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  Future<void> _unblockUser(String targetUid) async {
    setState(() => _unblocking.add(targetUid));

    try {
      final firestore = FirebaseFirestore.instance;
      await firestore
          .collection('users')
          .doc(widget.userId)
          .collection('blocked_users')
          .doc(targetUid)
          .delete();

      if (mounted) {
        setState(() {
          _blockedUsers.removeWhere((u) => u['uid'] == targetUid);
          _unblocking.remove(targetUid);
        });
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Engel kaldırıldı')),
        );
      }
    } catch (e) {
      if (mounted) {
        setState(() => _unblocking.remove(targetUid));
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Hata: $e')),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_isLoading) {
      return const Center(child: CircularProgressIndicator(color: Color(0xFFF48C25)));
    }

    if (_blockedUsers.isEmpty) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(32),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(Icons.check_circle_outline, size: 48, color: Colors.grey[400]),
              const SizedBox(height: 12),
              Text(
                'Engellenen kullanıcı yok',
                style: TextStyle(color: Colors.grey[500], fontSize: 15),
              ),
            ],
          ),
        ),
      );
    }

    return ListView.builder(
      controller: widget.scrollController,
      itemCount: _blockedUsers.length,
      itemBuilder: (context, index) {
        final user = _blockedUsers[index];
        final username = user['username'] as String;
        final uid = user['uid'] as String;
        final isUnblocking = _unblocking.contains(uid);

        return ListTile(
          leading: CircleAvatar(
            backgroundColor: const Color(0xFFF48C25).withOpacity(0.1),
            child: Text(
              username[0].toUpperCase(),
              style: const TextStyle(fontWeight: FontWeight.bold, color: Color(0xFFF48C25)),
            ),
          ),
          title: Text(
            '@$username',
            style: TextStyle(
              fontWeight: FontWeight.w600,
              color: Colors.grey[900],
            ),
          ),
          trailing: SizedBox(
            width: 110,
            height: 34,
            child: ElevatedButton(
              onPressed: isUnblocking ? null : () => _unblockUser(uid),
              style: ElevatedButton.styleFrom(
                backgroundColor: Colors.grey[100],
                foregroundColor: Colors.grey[800],
                elevation: 0,
                padding: const EdgeInsets.symmetric(horizontal: 12),
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
              ),
              child: isUnblocking
                  ? const SizedBox(width: 16, height: 16, child: CircularProgressIndicator(strokeWidth: 2))
                  : const Text('Engeli Kaldır', style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600)),
            ),
          ),
        );
      },
    );
  }
}
