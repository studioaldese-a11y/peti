import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:image_picker/image_picker.dart';
import 'package:image_cropper/image_cropper.dart';
import '../../auth/data/auth_repository.dart';
import '../../auth/data/user_repository.dart';
import '../data/firebase_community_repository.dart';
import '../domain/community_providers.dart';
import '../domain/forum_config.dart';
import '../domain/forum_models.dart';
import '../../calendar/domain/calendar_data.dart';

class CreatePostScreen extends ConsumerStatefulWidget {
  const CreatePostScreen({super.key});

  @override
  ConsumerState<CreatePostScreen> createState() => _CreatePostScreenState();
}

class _CreatePostScreenState extends ConsumerState<CreatePostScreen> {
  final _titleController = TextEditingController();
  final _contentController = TextEditingController();
  bool _isLoading = false;
  File? _selectedImage;
  final _picker = ImagePicker();
  String? _selectedTag;
  DateTime? _bannedUntil;
  int _violationCount = 0;
  bool _checkingBan = true;

  @override
  void initState() {
    super.initState();
    _checkBanStatus();
  }

  Future<void> _checkBanStatus() async {
    final user = ref.read(authStateChangesProvider).value;
    if (user == null) {
      setState(() => _checkingBan = false);
      return;
    }
    try {
      final repo = ref.read(communityRepositoryProvider);
      final banEnd = await repo.getUserBanStatus(user.uid);
      final violations = await repo.getUserViolationCount(user.uid);
      if (mounted) {
        setState(() {
          _bannedUntil = banEnd;
          _violationCount = violations;
          _checkingBan = false;
        });
      }
    } catch (_) {
      if (mounted) setState(() => _checkingBan = false);
    }
  }

  Future<void> _pickImage(ImageSource source) async {
    try {
      final picked = await _picker.pickImage(
        source: source,
        maxWidth: 2048, // Daha büyük al, cropper'da küçültülecek
        maxHeight: 2048,
        imageQuality: 90,
      );
      if (picked != null) {
        // Kırpma ekranını aç
        final cropped = await _cropImage(picked.path);
        if (cropped != null) {
          setState(() => _selectedImage = File(cropped.path));
        }
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Fotoğraf seçilemedi: $e')),
        );
      }
    }
  }

  Future<CroppedFile?> _cropImage(String imagePath) async {
    return await ImageCropper().cropImage(
      sourcePath: imagePath,
      maxWidth: 1080,
      maxHeight: 1080,
      aspectRatio: const CropAspectRatio(ratioX: 1, ratioY: 1),
      compressQuality: 85,
      uiSettings: [
        AndroidUiSettings(
          toolbarTitle: 'Fotoğrafı Kırp',
          toolbarColor: Theme.of(context).primaryColor,
          statusBarColor: Theme.of(context).primaryColor,
          toolbarWidgetColor: Colors.white,
          activeControlsWidgetColor: Theme.of(context).primaryColor,
          initAspectRatio: CropAspectRatioPreset.square,
          lockAspectRatio: true,
          hideBottomControls: false,
          showCropGrid: true,
        ),
        IOSUiSettings(
          title: 'Fotoğrafı Kırp',
          aspectRatioLockEnabled: true,
          resetAspectRatioEnabled: false,
          aspectRatioPickerButtonHidden: true,
        ),
      ],
    );
  }

  void _showImagePickerOptions() {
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
                  backgroundColor: Colors.blue,
                  child: Icon(Icons.camera_alt, color: Colors.white),
                ),
                title: const Text('Kamera'),
                subtitle: const Text('Fotoğraf çek'),
                onTap: () {
                  Navigator.pop(context);
                  _pickImage(ImageSource.camera);
                },
              ),
              ListTile(
                leading: const CircleAvatar(
                  backgroundColor: Colors.green,
                  child: Icon(Icons.photo_library, color: Colors.white),
                ),
                title: const Text('Galeri'),
                subtitle: const Text('Galeriden seç'),
                onTap: () {
                  Navigator.pop(context);
                  _pickImage(ImageSource.gallery);
                },
              ),
            ],
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final activePet = ref.watch(activePetProvider);
    final user = ref.watch(authStateChangesProvider).value;
    const primaryOrange = Color(0xFFEC5B13);

    // Loading state
    if (_checkingBan) {
      return Scaffold(
        appBar: AppBar(title: const Text('Gönderi Oluştur')),
        body: const Center(child: CircularProgressIndicator()),
      );
    }

    // Ban screen
    if (_bannedUntil != null) {
      final remaining = _bannedUntil!.difference(DateTime.now());
      final hours = remaining.inHours;
      final minutes = remaining.inMinutes % 60;
      return Scaffold(
        appBar: AppBar(title: const Text('Gönderi Oluştur')),
        body: Center(
          child: Padding(
            padding: const EdgeInsets.all(32),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(Icons.block, size: 80, color: Colors.red[400]),
                const SizedBox(height: 24),
                const Text(
                  'Gönderi Paylaşma Engeli',
                  style: TextStyle(fontSize: 22, fontWeight: FontWeight.bold),
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: 12),
                Text(
                  'Topluluk kurallarına aykırı içerik paylaştığınız için gönderi paylaşmanız geçici olarak engellendi.',
                  style: TextStyle(color: Colors.grey[700], fontSize: 14),
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: 24),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 12),
                  decoration: BoxDecoration(
                    color: Colors.red[50],
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: Colors.red[200]!),
                  ),
                  child: Text(
                    hours > 0 ? 'Kalan süre: $hours saat $minutes dakika' : 'Kalan süre: $minutes dakika',
                    style: TextStyle(fontSize: 16, fontWeight: FontWeight.w600, color: Colors.red[700]),
                  ),
                ),
              ],
            ),
          ),
        ),
      );
    }

    // Get user profile for display
    final profileAsync = ref.watch(currentUserProfileProvider);
    final userName = profileAsync.asData?.value?.username
        ?? profileAsync.asData?.value?.firstName
        ?? 'Kullanıcı';

    return Scaffold(
      // AppBar: "Gönderi Oluştur" + orange "Paylaş" pill button
      appBar: AppBar(
        title: const Text('Gönderi Oluştur', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 20)),
        actions: [
          Padding(
            padding: const EdgeInsets.only(right: 12),
            child: Center(
              child: GestureDetector(
                onTap: _isLoading
                    ? null
                    : () async {
                        if (_titleController.text.isEmpty || user == null || _selectedTag == null) {
                          ScaffoldMessenger.of(context).showSnackBar(
                            const SnackBar(content: Text('Lütfen etiket seçin ve başlık girin')),
                          );
                          return;
                        }

                        // Re-check ban before posting
                        final banEnd = await ref.read(communityRepositoryProvider).getUserBanStatus(user.uid);
                        if (banEnd != null && mounted) {
                          setState(() => _bannedUntil = banEnd);
                          return;
                        }

                        setState(() => _isLoading = true);

                        try {
                          final userProfile = await ref.read(userRepositoryProvider).getUser(user.uid);
                          final authorName = userProfile?.username ?? userProfile?.firstName ?? 'Kullanıcı';

                          final post = ForumPost(
                            id: '',
                            channelId: _selectedTag!,
                            userId: user.uid,
                            authorName: authorName,
                            petId: activePet?.id,
                            petName: activePet?.name,
                            petImageUrl: activePet?.imageUrl,
                            title: _titleController.text.trim(),
                            content: _contentController.text.trim(),
                            createdAt: DateTime.now(),
                            imageStatus: _selectedImage != null ? 'pending' : null,
                            weekTag: _selectedTag == 'weekly_active'
                                ? CalendarDataProvider.getCurrentWeek()?.name
                                : null,
                          );

                          final postId = await ref.read(communityRepositoryProvider).createPost(_selectedTag!, post);

                          // Upload image if selected
                          if (_selectedImage != null) {
                            await ref.read(communityRepositoryProvider).uploadPostImage(
                              _selectedTag!,
                              postId,
                              _selectedImage!,
                            );
                          }

                          if (mounted) {
                             ScaffoldMessenger.of(context).showSnackBar(
                              SnackBar(
                                content: Text(
                                  _selectedImage != null
                                      ? 'Gönderi paylaşıldı! Fotoğraf denetleniyor...'
                                      : 'Gönderi paylaşıldı!',
                                ),
                              ),
                            );
                            context.pop();
                          }
                        } catch (e) {
                           if (mounted) {
                            ScaffoldMessenger.of(context).showSnackBar(
                              SnackBar(content: Text('Gönderi paylaşılamadı: $e')),
                            );
                          }
                        } finally {
                          if (mounted) setState(() => _isLoading = false);
                        }
                      },
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 10),
                  decoration: BoxDecoration(
                    color: primaryOrange,
                    borderRadius: BorderRadius.circular(9999),
                  ),
                  child: _isLoading
                      ? const SizedBox(width: 20, height: 20, child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white))
                      : const Text('Paylaş', style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 15)),
                ),
              ),
            ),
          ),
        ],
      ),
      backgroundColor: const Color(0xFFF2EFED),
      body: Column(
        children: [
          Expanded(
            child: SingleChildScrollView(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // Violation warning banner
                  if (_violationCount > 0)
                    Container(
                      width: double.infinity,
                      margin: const EdgeInsets.fromLTRB(16, 16, 16, 0),
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: Colors.amber[50],
                        borderRadius: BorderRadius.circular(8),
                        border: Border.all(color: Colors.amber[300]!),
                      ),
                      child: Row(
                        children: [
                          Icon(Icons.warning_amber_rounded, color: Colors.amber[800], size: 20),
                          const SizedBox(width: 8),
                          Expanded(
                            child: Text(
                              'Uyarı: $_violationCount/3 ihlal hakkınız kullanıldı. 3. ihlalde gönderi paylaşma engeli uygulanır.',
                              style: TextStyle(color: Colors.amber[900], fontSize: 12),
                            ),
                          ),
                        ],
                      ),
                    ),

                  // User Profile Section
                  Padding(
                    padding: const EdgeInsets.fromLTRB(16, 20, 16, 8),
                    child: Container(
                      padding: const EdgeInsets.all(16),
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(color: primaryOrange.withValues(alpha: 0.05)),
                      ),
                      child: Row(
                        children: [
                          CircleAvatar(
                            radius: 28,
                            backgroundColor: Colors.grey[200],
                            child: Icon(
                              activePet != null ? Icons.pets : Icons.person,
                              size: 28,
                              color: Colors.grey[600],
                            ),
                          ),
                          const SizedBox(width: 14),
                          Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                'GÖNDEREN',
                                style: TextStyle(
                                  fontSize: 13,
                                  fontWeight: FontWeight.w700,
                                  color: primaryOrange,
                                  letterSpacing: 1.2,
                                ),
                              ),
                              const SizedBox(height: 2),
                              Text(
                                activePet != null ? '${userName} (${activePet.name})' : userName,
                                style: const TextStyle(fontSize: 19, fontWeight: FontWeight.w800),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                  ),

                  // Tag Selection
                  Padding(
                    padding: const EdgeInsets.fromLTRB(16, 16, 16, 4),
                    child: Text(
                      'ETİKET SEÇİN',
                      style: TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w800,
                        color: Colors.grey[500],
                        letterSpacing: 1.5,
                      ),
                    ),
                  ),
                  SizedBox(
                    height: 48,
                    child: Builder(
                      builder: (context) {
                        final profileData = ref.watch(currentUserProfileProvider);
                        final isAdmin = profileData.asData?.value?.isAdmin ?? false;

                        final availableTags = TagConfig.tags.entries.where((entry) {
                          if (TagConfig.isAdminOnly(entry.key) && !isAdmin) return false;
                          if (TagConfig.isReadOnly(entry.key)) return false;
                          return true;
                        }).toList();

                        return ListView.separated(
                          scrollDirection: Axis.horizontal,
                          padding: const EdgeInsets.symmetric(horizontal: 16),
                          itemCount: availableTags.length,
                          separatorBuilder: (_, __) => const SizedBox(width: 8),
                          itemBuilder: (context, index) {
                            final entry = availableTags[index];
                            final isSelected = _selectedTag == entry.key;
                            final isAdminTag = TagConfig.isAdminOnly(entry.key);
                            return GestureDetector(
                              onTap: () => setState(() => _selectedTag = isSelected ? null : entry.key),
                              child: Container(
                                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                                decoration: BoxDecoration(
                                  color: isSelected ? primaryOrange.withValues(alpha: 0.1) : Colors.transparent,
                                  borderRadius: BorderRadius.circular(9999),
                                  border: Border.all(
                                    color: isSelected
                                        ? primaryOrange
                                        : (Colors.grey[300]!),
                                    width: 2,
                                  ),
                                ),
                                alignment: Alignment.center,
                                child: Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    if (isAdminTag) ...[
                                      const Icon(Icons.verified, size: 14, color: Colors.amber),
                                      const SizedBox(width: 4),
                                    ],
                                    Text(
                                      '#${entry.value.toLowerCase()}',
                                      style: TextStyle(
                                        fontSize: 15,
                                        fontWeight: FontWeight.w700,
                                        color: isSelected
                                            ? primaryOrange
                                            : (Colors.grey[600]),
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
                  ),

                  const SizedBox(height: 20),

                  // Title Input
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 16),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'BAŞLIK',
                          style: TextStyle(
                            fontSize: 14,
                            fontWeight: FontWeight.w800,
                            color: Colors.grey[500],
                            letterSpacing: 1.5,
                          ),
                        ),
                        const SizedBox(height: 8),
                        TextField(
                          controller: _titleController,
                          decoration: InputDecoration(
                            hintText: 'Gönderine dikkat çekici bir başlık ekle',
                            filled: true,
                            fillColor: Colors.white,
                            border: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(12),
                              borderSide: BorderSide(color: Colors.grey[200]!),
                            ),
                            enabledBorder: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(12),
                              borderSide: BorderSide(color: Colors.grey[200]!, width: 2),
                            ),
                            focusedBorder: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(12),
                              borderSide: const BorderSide(color: primaryOrange, width: 2),
                            ),
                            contentPadding: const EdgeInsets.all(16),
                            hintStyle: TextStyle(color: Colors.grey[400], fontSize: 16),
                          ),
                          style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w500),
                        ),
                      ],
                    ),
                  ),

                  const SizedBox(height: 20),

                  // Content Textarea
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 16),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'GÖNDERİ İÇERİĞİ',
                          style: TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.bold,
                            color: Colors.grey[500],
                            letterSpacing: 1.5,
                          ),
                        ),
                        const SizedBox(height: 8),
                        TextField(
                          controller: _contentController,
                          maxLines: null,
                          minLines: 5,
                          decoration: InputDecoration(
                            hintText: 'Neler düşünüyorsun? Pet dostun hakkında bir şeyler paylaş...',
                            filled: true,
                            fillColor: Colors.white,
                            border: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(12),
                              borderSide: BorderSide(color: Colors.grey[200]!),
                            ),
                            enabledBorder: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(12),
                              borderSide: BorderSide(color: Colors.grey[200]!, width: 2),
                            ),
                            focusedBorder: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(12),
                              borderSide: const BorderSide(color: primaryOrange, width: 2),
                            ),
                            contentPadding: const EdgeInsets.all(16),
                            hintStyle: TextStyle(color: Colors.grey[400], fontSize: 16),
                          ),
                          style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w500),
                        ),
                      ],
                    ),
                  ),

                  const SizedBox(height: 20),

                  // Photo Upload Area
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 16),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'FOTOĞRAF EKLE',
                          style: TextStyle(
                            fontSize: 14,
                            fontWeight: FontWeight.w800,
                            color: Colors.grey[500],
                            letterSpacing: 1.5,
                          ),
                        ),
                        const SizedBox(height: 8),
                        Row(
                          children: [
                            // Upload button
                            GestureDetector(
                              onTap: _showImagePickerOptions,
                              child: Container(
                                width: 100,
                                height: 100,
                                decoration: BoxDecoration(
                                  borderRadius: BorderRadius.circular(12),
                                  border: Border.all(
                                    color: Colors.grey[300]!,
                                    width: 2,
                                  ),
                                ),
                                child: Column(
                                  mainAxisAlignment: MainAxisAlignment.center,
                                  children: [
                                    Icon(Icons.add_a_photo_outlined, size: 32, color: Colors.grey[400]),
                                    const SizedBox(height: 4),
                                    Text(
                                      'YÜKLE',
                                      style: TextStyle(
                                        fontSize: 12,
                                        fontWeight: FontWeight.w800,
                                        color: Colors.grey[400],
                                        letterSpacing: 0.5,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ),
                            // Selected image preview
                            if (_selectedImage != null) ...[
                              const SizedBox(width: 12),
                              Stack(
                                children: [
                                  ClipRRect(
                                    borderRadius: BorderRadius.circular(12),
                                    child: Image.file(
                                      _selectedImage!,
                                      width: 100,
                                      height: 100,
                                      fit: BoxFit.cover,
                                    ),
                                  ),
                                  Positioned(
                                    top: 4,
                                    right: 4,
                                    child: GestureDetector(
                                      onTap: () => setState(() => _selectedImage = null),
                                      child: Container(
                                        width: 24,
                                        height: 24,
                                        decoration: BoxDecoration(
                                          color: Colors.black54,
                                          shape: BoxShape.circle,
                                        ),
                                        child: const Icon(Icons.close, color: Colors.white, size: 14),
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            ],
                          ],
                        ),
                      ],
                    ),
                  ),

                  const SizedBox(height: 24),
                ],
              ),
            ),
          ),

          // Footer
          Padding(
            padding: const EdgeInsets.all(16),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(Icons.info_outline, size: 14, color: Colors.grey[400]),
                const SizedBox(width: 4),
                Text(
                  'Topluluk kurallarına uymayı unutmayın.',
                  style: TextStyle(fontSize: 12, color: Colors.grey[400]),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
