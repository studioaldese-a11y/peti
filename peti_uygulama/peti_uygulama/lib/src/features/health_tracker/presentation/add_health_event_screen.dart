import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import 'package:uuid/uuid.dart';
import 'package:firebase_auth/firebase_auth.dart';
import '../../../shared/services/notification_service.dart';
import '../data/health_repository.dart';
import '../domain/health_event.dart';
import '../../virtual_pet/data/pet_repository.dart';
import '../../virtual_pet/domain/pet.dart';

class AddHealthEventScreen extends ConsumerStatefulWidget {
  const AddHealthEventScreen({super.key});

  @override
  ConsumerState<AddHealthEventScreen> createState() =>
      _AddHealthEventScreenState();
}

class _AddHealthEventScreenState extends ConsumerState<AddHealthEventScreen> {
  final _titleController = TextEditingController();
  final _notesController = TextEditingController();
  DateTime _selectedDate = DateTime.now();
  TimeOfDay _selectedTime = TimeOfDay.now();
  HealthEventType _selectedType = HealthEventType.vaccination;
  RepeatType _repeatType = RepeatType.none;
  bool _isRepeat = false;
  bool _isLoading = false;
  String? _selectedPetIdLocal;

  // Design colors
  static const Color _primary = Color(0xFFF48C25);
  static const Color _bgLight = Color(0xFFF8F7F5);
  static const Color _textMain = Color(0xFF1C140D);
  static const Color _textSub = Color(0xFF64748B);
  static const Color _borderColor = Color(0xFFE2E8F0);
  static const Color _cardBg = Colors.white;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final globalPetId = ref.read(selectedPetIdProvider);
      if (globalPetId != null) {
        setState(() => _selectedPetIdLocal = globalPetId);
      }
    });
  }

  @override
  void dispose() {
    _titleController.dispose();
    _notesController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final petsAsync = ref.watch(userPetsProvider);

    return Scaffold(
      backgroundColor: _bgLight,
      body: SafeArea(
        child: Column(
          children: [
            // Top Navigation
            _buildTopNav(),
            // Scrollable Content
            Expanded(
              child: SingleChildScrollView(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // Pet Selection
                    _buildPetSelection(petsAsync),
                    // Reminder Name
                    _buildReminderName(),
                    // Category Grid
                    _buildCategoryGrid(),
                    // Date & Time
                    _buildDateTimePicker(),
                    // Repeat Toggle
                    _buildRepeatToggle(),
                    // Notes
                    _buildNotesSection(),
                    const SizedBox(height: 24),
                  ],
                ),
              ),
            ),
            // Action Button
            _buildActionButton(),
          ],
        ),
      ),
    );
  }

  // ─── TOP NAV ────────────────────────────────────────────────
  Widget _buildTopNav() {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 4),
      child: Row(
        children: [
          GestureDetector(
            onTap: () => context.pop(),
            child: Container(
              width: 40,
              height: 40,
              decoration: BoxDecoration(
                color: const Color(0xFFF1F5F9),
                borderRadius: BorderRadius.circular(10),
              ),
              child: const Icon(Icons.arrow_back, color: _textMain, size: 20),
            ),
          ),
          Expanded(
            child: Text(
              'Yeni Hatırlatıcı Ekle',
              textAlign: TextAlign.center,
              style: const TextStyle(
                fontSize: 17,
                fontWeight: FontWeight.w700,
                color: _textMain,
              ),
            ),
          ),
          const SizedBox(width: 40), // Balance spacer
        ],
      ),
    );
  }

  // ─── PET SELECTION ──────────────────────────────────────────
  Widget _buildPetSelection(AsyncValue<List<Pet>> petsAsync) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _buildSectionHeader('EVCİL HAYVAN SEÇ'),
          const SizedBox(height: 12),
          SizedBox(
            height: 100,
            child: petsAsync.when(
              data: (pets) {
                if (pets.isEmpty) {
                  return Center(
                    child: Text(
                      'Henüz hayvan eklenmemiş',
                      style: TextStyle(color: _textSub, fontSize: 13),
                    ),
                  );
                }
                // Auto-select first pet if none selected
                if (_selectedPetIdLocal == null && pets.isNotEmpty) {
                  WidgetsBinding.instance.addPostFrameCallback((_) {
                    setState(() => _selectedPetIdLocal = pets.first.id);
                  });
                }
                return ListView.separated(
                  scrollDirection: Axis.horizontal,
                  itemCount: pets.length,
                  separatorBuilder: (_, __) => const SizedBox(width: 16),
                  itemBuilder: (_, index) {
                    final pet = pets[index];
                    final isSelected = pet.id == _selectedPetIdLocal;
                    return GestureDetector(
                      onTap: () => setState(() => _selectedPetIdLocal = pet.id),
                      child: SizedBox(
                        width: 72,
                        child: Column(
                          children: [
                            Stack(
                              children: [
                                Container(
                                  width: 64,
                                  height: 64,
                                  decoration: BoxDecoration(
                                    shape: BoxShape.circle,
                                    border: Border.all(
                                      color: isSelected ? _primary : Colors.transparent,
                                      width: 3,
                                    ),
                                  ),
                                  child: ClipOval(
                                    child: pet.avatarUrl != null
                                        ? Image.network(
                                            pet.avatarUrl!,
                                            fit: BoxFit.cover,
                                            errorBuilder: (_, __, ___) => Container(
                                              color: _primary.withValues(alpha: 0.1),
                                              child: Icon(Icons.pets, color: _primary, size: 28),
                                            ),
                                          )
                                        : Container(
                                            color: _primary.withValues(alpha: 0.1),
                                            child: Icon(Icons.pets, color: _primary, size: 28),
                                          ),
                                  ),
                                ),
                                if (isSelected)
                                  Positioned(
                                    bottom: 0,
                                    right: 0,
                                    child: Container(
                                      width: 20,
                                      height: 20,
                                      decoration: BoxDecoration(
                                        color: _primary,
                                        shape: BoxShape.circle,
                                        border: Border.all(color: _bgLight, width: 2),
                                      ),
                                      child: const Icon(Icons.check, color: Colors.white, size: 12),
                                    ),
                                  ),
                              ],
                            ),
                            const SizedBox(height: 6),
                            Text(
                              pet.name,
                              style: TextStyle(
                                fontSize: 12,
                                fontWeight: FontWeight.w700,
                                color: isSelected ? _primary : _textSub,
                              ),
                              overflow: TextOverflow.ellipsis,
                            ),
                          ],
                        ),
                      ),
                    );
                  },
                );
              },
              loading: () => const Center(child: CircularProgressIndicator(color: _primary)),
              error: (e, _) => Center(child: Text('Hata: $e')),
            ),
          ),
        ],
      ),
    );
  }

  // ─── REMINDER NAME ──────────────────────────────────────────
  Widget _buildReminderName() {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _buildSectionHeader('HATIRLATICI İSMİ'),
          const SizedBox(height: 12),
          Container(
            decoration: BoxDecoration(
              color: _cardBg,
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: _borderColor),
            ),
            child: TextField(
              controller: _titleController,
              style: const TextStyle(fontSize: 14, color: _textMain),
              decoration: InputDecoration(
                hintText: 'Örn: Karma aşı randevusu...',
                hintStyle: TextStyle(color: _textSub.withValues(alpha: 0.6), fontSize: 14),
                border: InputBorder.none,
                filled: true,
                fillColor: _cardBg,
                contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
              ),
            ),
          ),
        ],
      ),
    );
  }

  // ─── CATEGORY GRID ──────────────────────────────────────────
  Widget _buildCategoryGrid() {
    final categories = [
      _CategoryItem(HealthEventType.vaccination, 'Aşı', 'Vaccination', Icons.vaccines),
      _CategoryItem(HealthEventType.medication, 'İlaç', 'Medicine', Icons.medication),
      _CategoryItem(HealthEventType.grooming, 'Tıraş', 'Grooming', Icons.content_cut),
      _CategoryItem(HealthEventType.vetVisit, 'Veteriner', 'Vet Visit', Icons.medical_services),
      _CategoryItem(HealthEventType.other, 'Diğer', 'Other', Icons.more_horiz),
    ];

    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _buildSectionHeader('KATEGORİ SEÇ'),
          const SizedBox(height: 12),
          GridView.builder(
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
              crossAxisCount: 2,
              crossAxisSpacing: 12,
              mainAxisSpacing: 12,
              childAspectRatio: 1.5,
            ),
            itemCount: categories.length,
            itemBuilder: (_, index) {
              final cat = categories[index];
              final isSelected = _selectedType == cat.type;
              return GestureDetector(
                onTap: () => setState(() => _selectedType = cat.type),
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 200),
                  decoration: BoxDecoration(
                    color: isSelected ? _primary.withValues(alpha: 0.05) : _cardBg,
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(
                      color: isSelected ? _primary : _borderColor,
                      width: isSelected ? 2 : 1,
                    ),
                  ),
                  padding: const EdgeInsets.all(14),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Container(
                        padding: const EdgeInsets.all(8),
                        decoration: BoxDecoration(
                          color: isSelected ? _primary.withValues(alpha: 0.15) : const Color(0xFFF1F5F9),
                          borderRadius: BorderRadius.circular(10),
                        ),
                        child: Icon(
                          cat.icon,
                          color: isSelected ? _primary : _textSub,
                          size: 22,
                        ),
                      ),
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            cat.label,
                            style: TextStyle(
                              fontSize: 14,
                              fontWeight: FontWeight.w700,
                              color: _textMain,
                            ),
                          ),
                          Text(
                            cat.subtitle,
                            style: TextStyle(fontSize: 11, color: _textSub),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              );
            },
          ),
        ],
      ),
    );
  }

  // ─── DATE & TIME ────────────────────────────────────────────
  Widget _buildDateTimePicker() {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 20, 16, 0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _buildSectionHeader('ZAMANLAMA'),
          const SizedBox(height: 12),
          Row(
            children: [
              // Date
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('Tarih', style: TextStyle(fontSize: 11, fontWeight: FontWeight.w600, color: _textSub)),
                    const SizedBox(height: 6),
                    GestureDetector(
                      onTap: () async {
                        final picked = await showDatePicker(
                          context: context,
                          initialDate: _selectedDate,
                          firstDate: DateTime(2020),
                          lastDate: DateTime(2030),
                        );
                        if (picked != null) setState(() => _selectedDate = picked);
                      },
                      child: Container(
                        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
                        decoration: BoxDecoration(
                          color: _cardBg,
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(color: _borderColor),
                        ),
                        child: Row(
                          children: [
                            Icon(Icons.calendar_today, color: _primary, size: 16),
                            const SizedBox(width: 8),
                            Text(
                              DateFormat('d MMM yyyy').format(_selectedDate),
                              style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w500, color: _textMain),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 16),
              // Time
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('Saat', style: TextStyle(fontSize: 11, fontWeight: FontWeight.w600, color: _textSub)),
                    const SizedBox(height: 6),
                    GestureDetector(
                      onTap: () async {
                        final picked = await showTimePicker(
                          context: context,
                          initialTime: _selectedTime,
                          builder: (context, child) {
                            return MediaQuery(
                              data: MediaQuery.of(context).copyWith(alwaysUse24HourFormat: true),
                              child: child!,
                            );
                          },
                        );
                        if (picked != null) setState(() => _selectedTime = picked);
                      },
                      child: Container(
                        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
                        decoration: BoxDecoration(
                          color: _cardBg,
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(color: _borderColor),
                        ),
                        child: Row(
                          children: [
                            Icon(Icons.schedule, color: _primary, size: 16),
                            const SizedBox(width: 8),
                            Text(
                              '${_selectedTime.hour.toString().padLeft(2, '0')}:${_selectedTime.minute.toString().padLeft(2, '0')}',
                              style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w500, color: _textMain),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  // ─── REPEAT TOGGLE ──────────────────────────────────────────
  Widget _buildRepeatToggle() {
    String repeatLabel;
    switch (_repeatType) {
      case RepeatType.daily:
        repeatLabel = 'Her gün';
        break;
      case RepeatType.weekly:
        repeatLabel = 'Her hafta aynı gün';
        break;
      case RepeatType.monthly:
        repeatLabel = 'Her ay aynı gün';
        break;
      case RepeatType.none:
        repeatLabel = 'Tekrar yok';
        break;
    }

    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 0),
      child: Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: _cardBg,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: _borderColor),
        ),
        child: Column(
          children: [
            Row(
              children: [
                Icon(Icons.replay, color: _textSub, size: 22),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        'Tekrarlansın mı?',
                        style: TextStyle(fontSize: 14, fontWeight: FontWeight.w700, color: _textMain),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        repeatLabel,
                        style: TextStyle(fontSize: 12, color: _textSub),
                      ),
                    ],
                  ),
                ),
                Switch(
                  value: _isRepeat,
                  onChanged: (val) {
                    setState(() {
                      _isRepeat = val;
                      if (val && _repeatType == RepeatType.none) {
                        _repeatType = RepeatType.monthly;
                      }
                      if (!val) {
                        _repeatType = RepeatType.none;
                      }
                    });
                  },
                  activeColor: _primary,
                  activeTrackColor: _primary.withValues(alpha: 0.4),
                ),
              ],
            ),
            // Repeat options (shown when repeat is on)
            if (_isRepeat) ...[
              const SizedBox(height: 12),
              Row(
                children: [
                  _buildRepeatChip('Her gün', RepeatType.daily),
                  const SizedBox(width: 8),
                  _buildRepeatChip('Her hafta', RepeatType.weekly),
                  const SizedBox(width: 8),
                  _buildRepeatChip('Her ay', RepeatType.monthly),
                ],
              ),
            ],
          ],
        ),
      ),
    );
  }

  Widget _buildRepeatChip(String label, RepeatType type) {
    final isSelected = _repeatType == type;
    return Expanded(
      child: GestureDetector(
        onTap: () => setState(() => _repeatType = type),
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 200),
          padding: const EdgeInsets.symmetric(vertical: 10),
          decoration: BoxDecoration(
            color: isSelected ? _primary : const Color(0xFFF1F5F9),
            borderRadius: BorderRadius.circular(10),
          ),
          child: Text(
            label,
            textAlign: TextAlign.center,
            style: TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w600,
              color: isSelected ? Colors.white : _textSub,
            ),
          ),
        ),
      ),
    );
  }

  // ─── NOTES ──────────────────────────────────────────────────
  Widget _buildNotesSection() {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _buildSectionHeader('NOT EKLE (OPSİYONEL)'),
          const SizedBox(height: 12),
          Container(
            decoration: BoxDecoration(
              color: _cardBg,
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: _borderColor),
            ),
            child: TextField(
              controller: _notesController,
              maxLines: 2,
              style: const TextStyle(fontSize: 14, color: _textMain),
              decoration: InputDecoration(
                hintText: 'Örn: Karma aşı randevusu...',
                hintStyle: TextStyle(color: _textSub.withValues(alpha: 0.6), fontSize: 14),
                border: InputBorder.none,
                filled: true,
                fillColor: _cardBg,
                contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
              ),
            ),
          ),
        ],
      ),
    );
  }

  // ─── ACTION BUTTON ──────────────────────────────────────────
  Widget _buildActionButton() {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 16),
      child: SizedBox(
        width: double.infinity,
        height: 54,
        child: ElevatedButton(
          onPressed: _isLoading ? null : _saveEvent,
          style: ElevatedButton.styleFrom(
            backgroundColor: _primary,
            foregroundColor: Colors.white,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(14),
            ),
            elevation: 4,
            shadowColor: _primary.withValues(alpha: 0.3),
          ),
          child: _isLoading
              ? const SizedBox(
                  height: 22,
                  width: 22,
                  child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2),
                )
              : Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: const [
                    Icon(Icons.notification_add, size: 20),
                    SizedBox(width: 8),
                    Text(
                      'Alarmı Oluştur',
                      style: TextStyle(fontSize: 15, fontWeight: FontWeight.w700),
                    ),
                  ],
                ),
        ),
      ),
    );
  }

  // ─── HELPERS ────────────────────────────────────────────────
  Widget _buildSectionHeader(String title) {
    return Text(
      title,
      style: const TextStyle(
        fontSize: 12,
        fontWeight: FontWeight.w700,
        letterSpacing: 1.0,
        color: _textSub,
      ),
    );
  }

  // ─── SAVE EVENT ─────────────────────────────────────────────
  Future<void> _saveEvent() async {
    if (_titleController.text.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Lütfen bir başlık girin')),
      );
      return;
    }

    if (_selectedPetIdLocal == null || _selectedPetIdLocal!.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Lütfen bir hayvan seçin')),
      );
      return;
    }

    setState(() => _isLoading = true);

    final eventDate = DateTime(
      _selectedDate.year,
      _selectedDate.month,
      _selectedDate.day,
      _selectedTime.hour,
      _selectedTime.minute,
    );

    // Geçmiş tarih kontrolü
    if (eventDate.isBefore(DateTime.now())) {
      setState(() => _isLoading = false);
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Geçmiş bir tarih ve saat için alarm oluşturamazsınız!'),
          backgroundColor: Colors.red,
        ),
      );
      return;
    }

    final user = FirebaseAuth.instance.currentUser;
    if (user == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Kullanıcı giriş yapmamış')),
      );
      setState(() => _isLoading = false);
      return;
    }

    final notificationId = DateTime.now().millisecondsSinceEpoch.remainder(100000);

    // Pet ismini al
    String petName = '';
    final petsAsync = ref.read(userPetsProvider);
    petsAsync.whenData((pets) {
      final match = pets.where((p) => p.id == _selectedPetIdLocal);
      if (match.isNotEmpty) petName = match.first.name;
    });

    // Kategori etiketini belirle
    String categoryLabel;
    switch (_selectedType) {
      case HealthEventType.vaccination:
        categoryLabel = 'Aşı';
        break;
      case HealthEventType.medication:
        categoryLabel = 'İlaç';
        break;
      case HealthEventType.grooming:
        categoryLabel = 'Tıraş';
        break;
      case HealthEventType.vetVisit:
        categoryLabel = 'Veteriner';
        break;
      case HealthEventType.other:
        categoryLabel = 'Diğer';
        break;
    }

    final newEvent = HealthEvent(
      id: const Uuid().v4(),
      userId: user.uid,
      petId: _selectedPetIdLocal!,
      title: _titleController.text,
      type: _selectedType,
      date: eventDate,
      repeatType: _repeatType,
      notes: _notesController.text.isEmpty ? null : _notesController.text,
      notificationId: notificationId,
      petName: petName,
      categoryLabel: categoryLabel,
    );

    // Firestore'a kaydet
    await ref.read(healthRepositoryProvider).addEvent(newEvent);

    // Bildirim zamanla (sadece gelecekte ise)
    if (eventDate.isAfter(DateTime.now())) {
      await NotificationService().scheduleNotification(
        id: notificationId,
        title: newEvent.title,
        body: newEvent.notes ?? 'Hayvanınızın sağlık olayı zamanı!',
        scheduledDate: eventDate,
        petName: petName,
        categoryLabel: categoryLabel,
        notes: newEvent.notes,
      );

      // Onay bildirimi göster (anlık)
      final timeStr = '${eventDate.hour.toString().padLeft(2, '0')}:${eventDate.minute.toString().padLeft(2, '0')}';
      await NotificationService().showInstantNotification(
        id: notificationId + 1,
        title: '✅ Alarm Kuruldu',
        body: '$petName için "${newEvent.title}" alarmı saat $timeStr\'de çalacak.',
      );
    }

    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Alarm başarıyla oluşturuldu!')),
      );
      context.pop();
    }
  }
}

// Helper class for category items
class _CategoryItem {
  final HealthEventType type;
  final String label;
  final String subtitle;
  final IconData icon;

  const _CategoryItem(this.type, this.label, this.subtitle, this.icon);
}
