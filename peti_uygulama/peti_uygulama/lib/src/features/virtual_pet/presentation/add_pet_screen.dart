import 'dart:io';
import 'dart:ui';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:uuid/uuid.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_storage/firebase_storage.dart';
import 'package:image_picker/image_picker.dart';
import '../domain/pet.dart';
import 'package:peti_uygulama/src/features/virtual_pet/domain/pet_enums.dart';
import '../data/pet_repository.dart';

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
class AddPetScreen extends ConsumerStatefulWidget {
  const AddPetScreen({super.key});

  @override
  ConsumerState<AddPetScreen> createState() => _AddPetScreenState();
}

class _AddPetScreenState extends ConsumerState<AddPetScreen> {
  final _formKey = GlobalKey<FormState>();
  final _nameController = TextEditingController();
  final _breedController = TextEditingController();
  final _ageController = TextEditingController();
  final _weightController = TextEditingController();

  PetType _selectedType = PetType.cat;
  PetGender? _selectedGender;
  File? _profileImage;
  bool _isLoading = false;

  @override
  void dispose() {
    _nameController.dispose();
    _breedController.dispose();
    _ageController.dispose();
    _weightController.dispose();
    super.dispose();
  }

  // ─── Image picker ────────────────────────────────────────────────────────
  Future<void> _pickImage() async {
    final picker = ImagePicker();
    final picked = await picker.pickImage(
      source: ImageSource.gallery,
      maxWidth: 512,
      maxHeight: 512,
      imageQuality: 80,
    );
    if (picked != null) {
      setState(() {
        _profileImage = File(picked.path);
      });
    }
  }

  Future<String?> _uploadProfileImage(String petId) async {
    if (_profileImage == null) return null;
    final user = FirebaseAuth.instance.currentUser;
    if (user == null) return null;

    final ref = FirebaseStorage.instance
        .ref()
        .child('pet_profiles')
        .child(user.uid)
        .child('$petId.jpg');

    await ref.putFile(_profileImage!);
    return await ref.getDownloadURL();
  }

  // ─── Save ────────────────────────────────────────────────────────────────
  Future<void> _savePet() async {
    if (!_formKey.currentState!.validate()) return;

    if (_selectedGender == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Lütfen cinsiyet seçin')),
      );
      return;
    }

    setState(() => _isLoading = true);

    try {
      final user = FirebaseAuth.instance.currentUser;
      if (user == null) throw Exception('User not logged in');

      final petId = const Uuid().v4();
      final now = DateTime.now();

      String? avatarUrl;
      if (_profileImage != null) {
        try {
          avatarUrl = await _uploadProfileImage(petId);
        } catch (_) {
          // Storage permission may fail — continue without avatar
        }
      }

      final pet = Pet(
        id: petId,
        userId: user.uid,
        name: _nameController.text,
        type: _selectedType,
        breed: _breedController.text.isEmpty ? null : _breedController.text,
        avatarUrl: avatarUrl,
        age: int.parse(_ageController.text),
        weight: double.parse(_weightController.text),
        gender: _selectedGender,
        feedingSchedules: [],
        walkSchedules: [],
        playSchedules: [],
        createdAt: now,
        lastInteraction: now,
      );

      await ref.read(petRepositoryProvider).addPet(user.uid, pet);

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('${pet.name} başarıyla eklendi!')),
        );
        context.pop();
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Hata: $e')),
        );
      }
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  // ─── Helpers ─────────────────────────────────────────────────────────────
  Color get _bg => _C.bgLight;
  Color get _textPrimary =>
      const Color(0xFF0F172A);
  Color get _textSecondary =>
      const Color(0xFF475569);
  Color get _inputBg =>
      Colors.white;
  Color get _inputBorder =>
      const Color(0xFFE2E8F0);
  Color get _segmentBg =>
      const Color(0xFFF1F5F9);

  InputDecoration _inputDecoration({String? hint, String? suffix}) {
    return InputDecoration(
      hintText: hint,
      hintStyle: _font(
        fontSize: 15,
        fontWeight: FontWeight.w400,
        color: _textSecondary.withValues(alpha: 0.6),
      ),
      suffixText: suffix,
      suffixStyle: _font(
        fontSize: 14,
        fontWeight: FontWeight.w400,
        color: const Color(0xFF94A3B8),
      ),
      filled: true,
      fillColor: _inputBg,
      contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: BorderSide(color: _inputBorder),
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: BorderSide(color: _inputBorder),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: const BorderSide(color: _C.primary, width: 1.5),
      ),
      errorBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: const BorderSide(color: Colors.red),
      ),
      focusedErrorBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: const BorderSide(color: Colors.red, width: 1.5),
      ),
    );
  }

  // ─── Build ───────────────────────────────────────────────────────────────
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: _bg,
      body: SafeArea(
        child: Stack(
          children: [
            Column(
              children: [
                // ── Header ─────────────────────────────────
                _buildHeader(),

                // ── Content ────────────────────────────────
                Expanded(
                  child: Form(
                    key: _formKey,
                    child: ListView(
                      padding: const EdgeInsets.only(bottom: 100),
                      children: [
                        const SizedBox(height: 16),
                        _buildProfileSection(),
                        const SizedBox(height: 28),
                        _buildNameField(),
                        const SizedBox(height: 20),
                        _buildTypeGrid(),
                        const SizedBox(height: 20),
                        _buildAgeWeightRow(),
                        const SizedBox(height: 20),
                        _buildGenderField(),
                        const SizedBox(height: 20),
                        _buildBreedField(),
                      ],
                    ),
                  ),
                ),
              ],
            ),

            // ── Sticky Save ────────────────────────────────
            Positioned(
              left: 0,
              right: 0,
              bottom: 0,
              child: _buildStickyButton(),
            ),
          ],
        ),
      ),
    );
  }

  // ─── Header ──────────────────────────────────────────────────────────────
  Widget _buildHeader() {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 8),
      decoration: BoxDecoration(
        color: _bg.withValues(alpha: 0.8),
      ),
      child: Row(
        children: [
          IconButton(
            onPressed: () => context.pop(),
            icon: Icon(Icons.arrow_back, color: _textPrimary),
            style: IconButton.styleFrom(shape: const CircleBorder()),
          ),
          Expanded(
            child: Text(
              'Evcil Hayvan Ekle',
              textAlign: TextAlign.center,
              style: _font(
                fontSize: 18,
                fontWeight: FontWeight.bold,
                color: _textPrimary,
                letterSpacing: -0.3,
              ),
            ),
          ),
          const SizedBox(width: 48),
        ],
      ),
    );
  }

  // ─── Profile photo ───────────────────────────────────────────────────────
  Widget _buildProfileSection() {
    return Center(
      child: Column(
        children: [
          Stack(
            children: [
              // Dashed border circle with photo
              GestureDetector(
                onTap: _pickImage,
                child: Container(
                  width: 128,
                  height: 128,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: _C.primary.withValues(alpha: 0.10),
                    border: Border.all(
                      color: _C.primary.withValues(alpha: 0.30),
                      width: 2,
                      // Note: Flutter doesn't support dashed borders natively,
                      // so we use a solid border with reduced opacity for similar effect
                    ),
                    image: _profileImage != null
                        ? DecorationImage(
                            image: FileImage(_profileImage!),
                            fit: BoxFit.cover,
                          )
                        : null,
                  ),
                  child: _profileImage == null
                      ? Center(
                          child: Icon(
                            Icons.pets,
                            size: 48,
                            color: _C.primary.withValues(alpha: 0.5),
                          ),
                        )
                      : null,
                ),
              ),
              // "+" button overlay at bottom-right
              Positioned(
                bottom: 0,
                right: 0,
                child: GestureDetector(
                  onTap: _pickImage,
                  child: Container(
                    width: 36,
                    height: 36,
                    decoration: BoxDecoration(
                      color: _C.primary,
                      shape: BoxShape.circle,
                      border: Border.all(color: _bg, width: 4),
                    ),
                    child: const Icon(Icons.add, color: Colors.white, size: 18),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Text(
            'Fotoğraf Ekle',
            style: _font(
              fontSize: 14,
              fontWeight: FontWeight.bold,
              color: _C.primary,
            ),
          ),
        ],
      ),
    );
  }

  // ─── Field label ─────────────────────────────────────────────────────────
  Widget _label(String text) {
    return Padding(
      padding: const EdgeInsets.only(left: 4, bottom: 8),
      child: Text(
        text,
        style: _font(
          fontSize: 13,
          fontWeight: FontWeight.w600,
          color: _textPrimary,
        ),
      ),
    );
  }

  // ─── Pet Name ────────────────────────────────────────────────────────────
  Widget _buildNameField() {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _label('Evcil Hayvan Adı'),
          TextFormField(
            controller: _nameController,
            style: _font(fontSize: 15, fontWeight: FontWeight.w500, color: _textPrimary),
            decoration: _inputDecoration(hint: 'Dostunuzun adını girin'),
            validator: (value) {
              if (value == null || value.isEmpty) return 'Lütfen pet ismi girin';
              return null;
            },
          ),
        ],
      ),
    );
  }

  // ─── Type Grid (3 columns) ──────────────────────────────────────────────
  Widget _buildTypeGrid() {
    // Define the pet type items with their icons and labels
    final types = <_PetTypeItem>[
      _PetTypeItem(type: PetType.cat, icon: Icons.pets, label: 'Kedi'),
      _PetTypeItem(type: PetType.dog, icon: null, label: 'Köpek', emoji: '🐕'),
    ];

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _label('Tür'),
          GridView.count(
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            crossAxisCount: 3,
            mainAxisSpacing: 12,
            crossAxisSpacing: 12,
            childAspectRatio: 1.1,
            children: types.map((item) {
              final isSelected = _selectedType == item.type;
              return GestureDetector(
                onTap: () => setState(() => _selectedType = item.type),
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 200),
                  decoration: BoxDecoration(
                    color: isSelected
                        ? _C.primary.withValues(alpha: 0.05)
                        : _inputBg,
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(
                      color: isSelected ? _C.primary : _inputBorder,
                      width: isSelected ? 2 : 1,
                    ),
                  ),
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      if (item.icon != null)
                        Icon(
                          item.icon,
                          size: 28,
                          color: isSelected ? _C.primary : _textSecondary,
                        )
                      else if (item.emoji != null)
                        Text(
                          item.emoji!,
                          style: const TextStyle(fontSize: 24),
                        ),
                      const SizedBox(height: 6),
                      Text(
                        item.label,
                        style: _font(
                          fontSize: 12,
                          fontWeight: FontWeight.bold,
                          color: isSelected ? _textPrimary : _textSecondary,
                        ),
                      ),
                    ],
                  ),
                ),
              );
            }).toList(),
          ),
        ],
      ),
    );
  }

  // ─── Age + Weight row ────────────────────────────────────────────────────
  Widget _buildAgeWeightRow() {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Age
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                _label('Yaş'),
                TextFormField(
                  controller: _ageController,
                  style: _font(fontSize: 15, fontWeight: FontWeight.w500, color: _textPrimary),
                  decoration: _inputDecoration(hint: '0', suffix: 'Yıl'),
                  keyboardType: TextInputType.number,
                  validator: (value) {
                    if (value == null || value.isEmpty) return 'Yaş girin';
                    final age = int.tryParse(value);
                    if (age == null || age < 0 || age > 30) return 'Geçersiz';
                    return null;
                  },
                ),
              ],
            ),
          ),
          const SizedBox(width: 16),
          // Weight
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                _label('Ağırlık'),
                TextFormField(
                  controller: _weightController,
                  style: _font(fontSize: 15, fontWeight: FontWeight.w500, color: _textPrimary),
                  decoration: _inputDecoration(hint: '0.0', suffix: 'kg'),
                  keyboardType: const TextInputType.numberWithOptions(decimal: true),
                  validator: (value) {
                    if (value == null || value.isEmpty) return 'Girin';
                    final w = double.tryParse(value);
                    if (w == null || w <= 0 || w > 200) return 'Geçersiz';
                    return null;
                  },
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  // ─── Gender segmented control ────────────────────────────────────────────
  Widget _buildGenderField() {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _label('Cinsiyet'),
          Container(
            padding: const EdgeInsets.all(4),
            decoration: BoxDecoration(
              color: _segmentBg,
              borderRadius: BorderRadius.circular(12),
            ),
            child: Row(
              children: PetGender.values.map((gender) {
                final isSelected = _selectedGender == gender;
                final isMale = gender == PetGender.male;
                return Expanded(
                  child: GestureDetector(
                    onTap: () => setState(() => _selectedGender = gender),
                    child: AnimatedContainer(
                      duration: const Duration(milliseconds: 200),
                      padding: const EdgeInsets.symmetric(vertical: 12),
                      decoration: BoxDecoration(
                        color: isSelected
                            ? (Colors.white)
                            : Colors.transparent,
                        borderRadius: BorderRadius.circular(8),
                        boxShadow: isSelected
                            ? [
                                BoxShadow(
                                  color: Colors.black.withValues(alpha: 0.06),
                                  blurRadius: 4,
                                  offset: const Offset(0, 1),
                                ),
                              ]
                            : null,
                      ),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Icon(
                            isMale ? Icons.male : Icons.female,
                            size: 18,
                            color: isSelected
                                ? _C.primary
                                : const Color(0xFF64748B),
                          ),
                          const SizedBox(width: 6),
                          Text(
                            gender.displayName,
                            style: _font(
                              fontSize: 14,
                              fontWeight:
                                  isSelected ? FontWeight.bold : FontWeight.w600,
                              color: isSelected
                                  ? _C.primary
                                  : const Color(0xFF64748B),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                );
              }).toList(),
            ),
          ),
        ],
      ),
    );
  }

  // ─── Breed (optional) ────────────────────────────────────────────────────
  Widget _buildBreedField() {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _label('Irk (Opsiyonel)'),
          TextFormField(
            controller: _breedController,
            style: _font(fontSize: 15, fontWeight: FontWeight.w500, color: _textPrimary),
            decoration: _inputDecoration(hint: 'Örn: Scottish Fold'),
          ),
        ],
      ),
    );
  }

  // ─── Sticky save button ──────────────────────────────────────────────────
  Widget _buildStickyButton() {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: _bg.withValues(alpha: 0.90),
        border: Border(
          top: BorderSide(
            color: const Color(0xFFF1F5F9),
          ),
        ),
      ),
      child: ClipRect(
        child: BackdropFilter(
          filter: ImageFilter.blur(sigmaX: 12, sigmaY: 12),
          child: SizedBox(
            width: double.infinity,
            height: 56,
            child: ElevatedButton(
              onPressed: _isLoading ? null : _savePet,
              style: ElevatedButton.styleFrom(
                backgroundColor: _C.primary,
                foregroundColor: Colors.white,
                elevation: 4,
                shadowColor: _C.primary.withValues(alpha: 0.2),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
              ),
              child: _isLoading
                  ? const SizedBox(
                      width: 24,
                      height: 24,
                      child: CircularProgressIndicator(
                        strokeWidth: 2.5,
                        color: Colors.white,
                      ),
                    )
                  : Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Text(
                          'Kaydet',
                          style: _font(
                            fontSize: 16,
                            fontWeight: FontWeight.bold,
                            color: Colors.white,
                          ),
                        ),
                        const SizedBox(width: 8),
                        const Icon(
                          Icons.check_circle,
                          color: Colors.white,
                          size: 22,
                        ),
                      ],
                    ),
            ),
          ),
        ),
      ),
    );
  }
}

// ─── Helper class for type grid ─────────────────────────────────────────────
class _PetTypeItem {
  final PetType type;
  final IconData? icon;
  final String? emoji;
  final String label;

  const _PetTypeItem({
    required this.type,
    this.icon,
    this.emoji,
    required this.label,
  });
}
