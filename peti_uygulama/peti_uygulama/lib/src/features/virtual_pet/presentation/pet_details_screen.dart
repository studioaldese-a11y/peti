import 'dart:io';
import 'dart:ui';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_storage/firebase_storage.dart';
import 'package:image_picker/image_picker.dart';
import 'package:uuid/uuid.dart';
import '../domain/pet.dart';
import '../domain/pet_schedule.dart';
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
class PetDetailsScreen extends ConsumerStatefulWidget {
  final String petId;
  const PetDetailsScreen({super.key, required this.petId});

  @override
  ConsumerState<PetDetailsScreen> createState() => _PetDetailsScreenState();
}

class _PetDetailsScreenState extends ConsumerState<PetDetailsScreen> {
  final _formKey = GlobalKey<FormState>();
  final _nameController = TextEditingController();
  final _breedController = TextEditingController();
  final _ageController = TextEditingController();
  final _weightController = TextEditingController();

  PetType _selectedType = PetType.cat;
  PetGender? _selectedGender;
  File? _newProfileImage;
  String? _existingAvatarUrl;
  bool _isLoading = false;
  bool _isInitialized = false;

  // Habits
  int _walkFrequency = 0;
  int _feedFrequency = 0;
  int _playFrequency = 0;
  List<PetSchedule> _walkSchedules = [];
  List<PetSchedule> _feedSchedules = [];
  List<PetSchedule> _playSchedules = [];

  Color get _bg => _C.bgLight;
  Color get _textPrimary => const Color(0xFF0F172A);
  Color get _textSecondary => const Color(0xFF475569);
  Color get _inputBg => Colors.white;
  Color get _inputBorder => _C.primary.withValues(alpha: 0.20);

  @override
  void dispose() {
    _nameController.dispose();
    _breedController.dispose();
    _ageController.dispose();
    _weightController.dispose();
    super.dispose();
  }

  void _initFromPet(Pet pet) {
    if (_isInitialized) return;
    _isInitialized = true;
    _nameController.text = pet.name;
    _breedController.text = pet.breed ?? '';
    _ageController.text = pet.age?.toString() ?? '';
    _weightController.text = pet.weight?.toString() ?? '';
    _selectedType = pet.type;
    _selectedGender = pet.gender;
    _existingAvatarUrl = pet.avatarUrl;
    _walkFrequency = pet.walkSchedules.length;
    _feedFrequency = pet.feedingSchedules.length;
    _playFrequency = pet.playSchedules.length;
    _walkSchedules = List.from(pet.walkSchedules);
    _feedSchedules = List.from(pet.feedingSchedules);
    _playSchedules = List.from(pet.playSchedules);
  }

  // ─── Image Picker ───────────────────────────────────────────────────────
  Future<void> _pickImage() async {
    final picker = ImagePicker();
    final picked = await picker.pickImage(
      source: ImageSource.gallery,
      maxWidth: 512,
      maxHeight: 512,
      imageQuality: 80,
    );
    if (picked != null) {
      setState(() => _newProfileImage = File(picked.path));
    }
  }

  Future<String?> _uploadProfileImage() async {
    if (_newProfileImage == null) return _existingAvatarUrl;
    final user = FirebaseAuth.instance.currentUser;
    if (user == null) return _existingAvatarUrl;
    try {
      final ref = FirebaseStorage.instance
          .ref()
          .child('pet_profiles')
          .child(user.uid)
          .child('${widget.petId}.jpg');
      await ref.putFile(_newProfileImage!);
      return await ref.getDownloadURL();
    } catch (_) {
      return _existingAvatarUrl;
    }
  }

  // ─── Set Time Dialog ────────────────────────────────────────────────────
  Future<void> _showSetTimeDialog(
    String label,
    List<PetSchedule> current,
    int frequency,
    void Function(List<PetSchedule>) onUpdate,
  ) async {
    if (frequency <= 0) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Lütfen önce $label sıklığını ayarlayın')),
      );
      return;
    }

    // Collect times for each slot
    List<PetSchedule> schedules = List.from(current);
    // Ensure we have the right number of schedules
    while (schedules.length < frequency) {
      schedules.add(PetSchedule(
        id: const Uuid().v4(),
        time: const TimeOfDay(hour: 8, minute: 0),
        notificationId: DateTime.now().millisecondsSinceEpoch ~/ 1000,
      ));
    }
    if (schedules.length > frequency) {
      schedules = schedules.sublist(0, frequency);
    }

    for (int i = 0; i < frequency; i++) {
      final picked = await showTimePicker(
        context: context,
        initialTime: schedules[i].time,
        helpText: '$label - ${i + 1}. saat',
      );
      if (picked == null) return; // cancelled
      schedules[i] = schedules[i].copyWith(time: picked);
    }
    onUpdate(schedules);
  }

  // ─── Save ───────────────────────────────────────────────────────────────
  Future<void> _save() async {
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

      final avatarUrl = await _uploadProfileImage();

      final updatedPet = Pet(
        id: widget.petId,
        userId: user.uid,
        name: _nameController.text,
        type: _selectedType,
        breed: _breedController.text.isEmpty ? null : _breedController.text,
        avatarUrl: avatarUrl,
        age: int.tryParse(_ageController.text),
        weight: double.tryParse(_weightController.text),
        gender: _selectedGender,
        feedingSchedules: _feedSchedules,
        walkSchedules: _walkSchedules,
        playSchedules: _playSchedules,
        createdAt: DateTime.now(),
        lastInteraction: DateTime.now(),
      );

      await ref.read(petRepositoryProvider).updatePet(user.uid, updatedPet);

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Değişiklikler kaydedildi!')),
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

  // ─── Input decoration ───────────────────────────────────────────────────
  InputDecoration _inputDeco({String? hint}) {
    return InputDecoration(
      hintText: hint,
      hintStyle: _font(
        fontSize: 15,
        fontWeight: FontWeight.w400,
        color: _textSecondary.withValues(alpha: 0.5),
      ),
      filled: true,
      fillColor: _inputBg,
      contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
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
    );
  }

  // ─── Build ──────────────────────────────────────────────────────────────
  @override
  Widget build(BuildContext context) {
    final petsAsync = ref.watch(userPetsProvider);

    return petsAsync.when(
      data: (pets) {
        final pet = pets.where((p) => p.id == widget.petId).firstOrNull;
        if (pet == null) {
          return Scaffold(
            backgroundColor: _bg,
            body: const Center(child: Text('Pet bulunamadı')),
          );
        }
        _initFromPet(pet);
        return _buildContent(pet);
      },
      loading: () => Scaffold(
        backgroundColor: _bg,
        body: const Center(child: CircularProgressIndicator()),
      ),
      error: (e, _) => Scaffold(
        backgroundColor: _bg,
        body: Center(child: Text('Hata: $e')),
      ),
    );
  }

  Widget _buildContent(Pet pet) {
    return Scaffold(
      backgroundColor: _bg,
      body: SafeArea(
        child: Stack(
          children: [
            Column(
              children: [
                _buildHeader(),
                Expanded(
                  child: Form(
                    key: _formKey,
                    child: ListView(
                      padding: const EdgeInsets.only(bottom: 100),
                      children: [
                        _buildProfileSection(),
                        const SizedBox(height: 8),
                        _buildNameField(),
                        _buildTypeBreedRow(),
                        _buildAgeWeightRow(),
                        _buildGenderField(),
                        const SizedBox(height: 24),
                        _buildHabitsSection(),
                      ],
                    ),
                  ),
                ),
              ],
            ),
            // Sticky save
            Positioned(
              left: 0,
              right: 0,
              bottom: 0,
              child: _buildSaveButton(),
            ),
          ],
        ),
      ),
    );
  }

  // ─── Header ─────────────────────────────────────────────────────────────
  Widget _buildHeader() {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 8),
      decoration: BoxDecoration(
        color: _bg,
        border: Border(
          bottom: BorderSide(color: _C.primary.withValues(alpha: 0.10)),
        ),
      ),
      child: Row(
        children: [
          IconButton(
            onPressed: () => context.pop(),
            icon: Icon(Icons.arrow_back, color: _textPrimary),
          ),
          Expanded(
            child: Text(
              'Pet Details',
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

  // ─── Profile ────────────────────────────────────────────────────────────
  Widget _buildProfileSection() {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 20),
      child: Center(
        child: Column(
          children: [
            Stack(
              children: [
                Container(
                  padding: const EdgeInsets.all(4),
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    border: Border.all(
                      color: _C.primary.withValues(alpha: 0.20),
                      width: 4,
                    ),
                  ),
                  child: GestureDetector(
                    onTap: _pickImage,
                    child: CircleAvatar(
                      radius: 64,
                      backgroundImage: _newProfileImage != null
                          ? FileImage(_newProfileImage!)
                          : (_existingAvatarUrl != null &&
                                  _existingAvatarUrl!.isNotEmpty
                              ? NetworkImage(_existingAvatarUrl!) as ImageProvider
                              : null),
                      backgroundColor:
                          _C.primary.withValues(alpha: 0.10),
                      child: (_newProfileImage == null &&
                              (_existingAvatarUrl == null ||
                                  _existingAvatarUrl!.isEmpty))
                          ? Icon(Icons.pets,
                              size: 48,
                              color: _C.primary.withValues(alpha: 0.5))
                          : null,
                    ),
                  ),
                ),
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
                        border: Border.all(color: _bg, width: 2),
                        boxShadow: [
                          BoxShadow(
                            color: Colors.black.withValues(alpha: 0.15),
                            blurRadius: 8,
                            offset: const Offset(0, 2),
                          ),
                        ],
                      ),
                      child:
                          const Icon(Icons.edit, color: Colors.white, size: 16),
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            Text(
              _nameController.text.isNotEmpty
                  ? _nameController.text
                  : 'Pet Name',
              style: _font(
                fontSize: 20,
                fontWeight: FontWeight.bold,
                color: _textPrimary,
              ),
            ),
          ],
        ),
      ),
    );
  }

  // ─── Label ──────────────────────────────────────────────────────────────
  Widget _label(String text) {
    return Padding(
      padding: const EdgeInsets.only(left: 4, bottom: 6),
      child: Text(
        text,
        style: _font(
          fontSize: 13,
          fontWeight: FontWeight.w600,
          color: const Color(0xFF334155),
        ),
      ),
    );
  }

  // ─── Name ───────────────────────────────────────────────────────────────
  Widget _buildNameField() {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _label('Pet Name'),
          TextFormField(
            controller: _nameController,
            style: _font(
                fontSize: 15,
                fontWeight: FontWeight.w500,
                color: _textPrimary),
            decoration: _inputDeco(hint: 'Enter name'),
            onChanged: (_) => setState(() {}),
            validator: (v) =>
                (v == null || v.isEmpty) ? 'İsim gerekli' : null,
          ),
        ],
      ),
    );
  }

  // ─── Type + Breed ───────────────────────────────────────────────────────
  Widget _buildTypeBreedRow() {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Type dropdown
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                _label('Type'),
                DropdownButtonFormField<PetType>(
                  value: _selectedType,
                  items: PetType.values.map((t) {
                    return DropdownMenuItem(
                      value: t,
                      child: Text(t.displayName,
                          style: _font(
                              fontSize: 15,
                              fontWeight: FontWeight.w500,
                              color: _textPrimary)),
                    );
                  }).toList(),
                  onChanged: (v) {
                    if (v != null) setState(() => _selectedType = v);
                  },
                  decoration: _inputDeco(),
                ),
              ],
            ),
          ),
          const SizedBox(width: 12),
          // Breed
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                _label('Breed'),
                TextFormField(
                  controller: _breedController,
                  style: _font(
                      fontSize: 15,
                      fontWeight: FontWeight.w500,
                      color: _textPrimary),
                  decoration: _inputDeco(hint: 'Enter breed'),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  // ─── Age + Weight ───────────────────────────────────────────────────────
  Widget _buildAgeWeightRow() {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                _label('Age'),
                TextFormField(
                  controller: _ageController,
                  keyboardType: TextInputType.number,
                  style: _font(
                      fontSize: 15,
                      fontWeight: FontWeight.w500,
                      color: _textPrimary),
                  decoration: _inputDeco(hint: 'e.g. 2'),
                ),
              ],
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                _label('Weight'),
                TextFormField(
                  controller: _weightController,
                  keyboardType:
                      const TextInputType.numberWithOptions(decimal: true),
                  style: _font(
                      fontSize: 15,
                      fontWeight: FontWeight.w500,
                      color: _textPrimary),
                  decoration: _inputDeco(hint: 'e.g. 10kg'),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  // ─── Gender ─────────────────────────────────────────────────────────────
  Widget _buildGenderField() {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _label('Gender'),
          Row(
            children: PetGender.values.map((g) {
              final selected = _selectedGender == g;
              final isMale = g == PetGender.male;
              return Expanded(
                child: Padding(
                  padding: EdgeInsets.only(right: isMale ? 8 : 0, left: isMale ? 0 : 0),
                  child: GestureDetector(
                    onTap: () => setState(() => _selectedGender = g),
                    child: AnimatedContainer(
                      duration: const Duration(milliseconds: 200),
                      height: 48,
                      decoration: BoxDecoration(
                        color: selected
                            ? _C.primary.withValues(alpha: 0.10)
                            : _inputBg,
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(
                          color: selected ? _C.primary : _inputBorder,
                          width: selected ? 1.5 : 1,
                        ),
                      ),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Icon(
                            isMale ? Icons.male : Icons.female,
                            size: 18,
                            color: selected ? _C.primary : _textSecondary,
                          ),
                          const SizedBox(width: 6),
                          Text(
                            g.displayName,
                            style: _font(
                              fontSize: 14,
                              fontWeight:
                                  selected ? FontWeight.bold : FontWeight.w500,
                              color:
                                  selected ? _C.primary : _textSecondary,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              );
            }).toList(),
          ),
        ],
      ),
    );
  }

  // ─── Habits Section ─────────────────────────────────────────────────────
  Widget _buildHabitsSection() {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon(Icons.auto_fix_high, color: _C.primary, size: 22),
              const SizedBox(width: 8),
              Text(
                'Habits Settings',
                style: _font(
                  fontSize: 18,
                  fontWeight: FontWeight.bold,
                  color: _textPrimary,
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          Container(
            padding: const EdgeInsets.all(20),
            decoration: BoxDecoration(
              color: _C.primary.withValues(alpha: 0.05),
              borderRadius: BorderRadius.circular(16),
              border: Border.all(
                color: _C.primary.withValues(alpha: 0.10),
              ),
            ),
            child: Column(
              children: [
                _buildHabitSlider(
                  icon: Icons.directions_walk,
                  label: 'Walking Frequency',
                  value: _walkFrequency,
                  max: 10,
                  schedules: _walkSchedules,
                  onChanged: (v) => setState(() => _walkFrequency = v),
                  onSetTime: () => _showSetTimeDialog(
                    'Walking',
                    _walkSchedules,
                    _walkFrequency,
                    (s) => setState(() => _walkSchedules = s),
                  ),
                ),
                const SizedBox(height: 24),
                _buildHabitSlider(
                  icon: Icons.restaurant,
                  label: 'Feeding Frequency',
                  value: _feedFrequency,
                  max: 5,
                  schedules: _feedSchedules,
                  onChanged: (v) => setState(() => _feedFrequency = v),
                  onSetTime: () => _showSetTimeDialog(
                    'Feeding',
                    _feedSchedules,
                    _feedFrequency,
                    (s) => setState(() => _feedSchedules = s),
                  ),
                ),
                const SizedBox(height: 24),
                _buildHabitSlider(
                  icon: Icons.sports_esports,
                  label: 'Play Frequency',
                  value: _playFrequency,
                  max: 10,
                  schedules: _playSchedules,
                  onChanged: (v) => setState(() => _playFrequency = v),
                  onSetTime: () => _showSetTimeDialog(
                    'Play',
                    _playSchedules,
                    _playFrequency,
                    (s) => setState(() => _playSchedules = s),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildHabitSlider({
    required IconData icon,
    required String label,
    required int value,
    required int max,
    required List<PetSchedule> schedules,
    required ValueChanged<int> onChanged,
    required VoidCallback onSetTime,
  }) {
    String freqText;
    if (value == 0) {
      freqText = 'None';
    } else if (value == 1) {
      freqText = 'Once Daily';
    } else {
      freqText = '${value}x Daily';
    }

    return Column(
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Row(
              children: [
                Icon(icon, color: _C.primary, size: 20),
                const SizedBox(width: 8),
                Text(
                  label,
                  style: _font(
                    fontSize: 14,
                    fontWeight: FontWeight.w500,
                    color: const Color(0xFF1E293B),
                  ),
                ),
              ],
            ),
            Text(
              freqText,
              style: _font(
                fontSize: 13,
                fontWeight: FontWeight.bold,
                color: _C.primary,
              ),
            ),
          ],
        ),
        const SizedBox(height: 8),
        SliderTheme(
          data: SliderThemeData(
            activeTrackColor: _C.primary,
            inactiveTrackColor: _C.primary.withValues(alpha: 0.20),
            thumbColor: _C.primary,
            overlayColor: _C.primary.withValues(alpha: 0.10),
            trackHeight: 6,
          ),
          child: Slider(
            value: value.toDouble(),
            min: 0,
            max: max.toDouble(),
            divisions: max,
            onChanged: (v) => onChanged(v.round()),
          ),
        ),
        const SizedBox(height: 4),
        SizedBox(
          width: double.infinity,
          child: ElevatedButton.icon(
            onPressed: onSetTime,
            icon: const Icon(Icons.schedule, size: 16),
            label: Text(
              'Set Time',
              style: _font(
                fontSize: 12,
                fontWeight: FontWeight.bold,
                color: Colors.white,
              ),
            ),
            style: ElevatedButton.styleFrom(
              backgroundColor: _C.primary,
              foregroundColor: Colors.white,
              padding: const EdgeInsets.symmetric(vertical: 10),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(12),
              ),
              elevation: 1,
            ),
          ),
        ),
        // Show selected times
        if (schedules.isNotEmpty) ...
          [
            const SizedBox(height: 10),
            Wrap(
              spacing: 8,
              runSpacing: 6,
              children: schedules.map((s) {
                final h = s.time.hour.toString().padLeft(2, '0');
                final m = s.time.minute.toString().padLeft(2, '0');
                return Container(
                  padding: const EdgeInsets.symmetric(
                      horizontal: 12, vertical: 6),
                  decoration: BoxDecoration(
                    color: _C.primary.withValues(alpha: 0.12),
                    borderRadius: BorderRadius.circular(20),
                    border: Border.all(
                      color: _C.primary.withValues(alpha: 0.25),
                    ),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(Icons.access_time,
                          size: 14, color: _C.primary),
                      const SizedBox(width: 4),
                      Text(
                        '$h:$m',
                        style: _font(
                          fontSize: 13,
                          fontWeight: FontWeight.bold,
                          color: _C.primary,
                        ),
                      ),
                    ],
                  ),
                );
              }).toList(),
            ),
          ],
      ],
    );
  }

  // ─── Save Button ────────────────────────────────────────────────────────
  Widget _buildSaveButton() {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: _bg.withValues(alpha: 0.80),
      ),
      child: ClipRect(
        child: BackdropFilter(
          filter: ImageFilter.blur(sigmaX: 12, sigmaY: 12),
          child: SizedBox(
            width: double.infinity,
            height: 56,
            child: ElevatedButton(
              onPressed: _isLoading ? null : _save,
              style: ElevatedButton.styleFrom(
                backgroundColor: _C.primary,
                foregroundColor: Colors.white,
                elevation: 4,
                shadowColor: _C.primary.withValues(alpha: 0.20),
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
                        const Icon(Icons.save, color: Colors.white, size: 20),
                        const SizedBox(width: 8),
                        Text(
                          'Save Changes',
                          style: _font(
                            fontSize: 16,
                            fontWeight: FontWeight.bold,
                            color: Colors.white,
                          ),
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
