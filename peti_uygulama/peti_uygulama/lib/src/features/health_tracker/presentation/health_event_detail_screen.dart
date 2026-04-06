import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import '../data/health_repository.dart';
import '../domain/health_event.dart';
import '../../virtual_pet/data/pet_repository.dart';
import '../../virtual_pet/domain/pet.dart';
import '../../../shared/services/notification_service.dart';

class HealthEventDetailScreen extends ConsumerStatefulWidget {
  final String eventId;
  const HealthEventDetailScreen({super.key, required this.eventId});

  @override
  ConsumerState<HealthEventDetailScreen> createState() =>
      _HealthEventDetailScreenState();
}

class _HealthEventDetailScreenState
    extends ConsumerState<HealthEventDetailScreen> {
  bool _isEditing = false;
  bool _isLoading = false;

  // Editable copies
  late TextEditingController _titleController;
  late TextEditingController _notesController;
  HealthEventType? _editType;
  DateTime? _editDate;
  TimeOfDay? _editTime;
  RepeatType? _editRepeat;
  String? _editPetId;

  static const Color _primary = Color(0xFFEC5B13);
  static const Color _bgLight = Color(0xFFF8F6F6);
  static const Color _cardBg = Colors.white;
  static const Color _textMain = Color(0xFF1E293B);
  static const Color _textSub = Color(0xFF94A3B8);
  static const Color _borderColor = Color(0xFFE2E8F0);

  @override
  void initState() {
    super.initState();
    _titleController = TextEditingController();
    _notesController = TextEditingController();
  }

  @override
  void dispose() {
    _titleController.dispose();
    _notesController.dispose();
    super.dispose();
  }

  void _enterEditMode(HealthEvent event) {
    setState(() {
      _isEditing = true;
      _titleController.text = event.title;
      _notesController.text = event.notes ?? '';
      _editType = event.type;
      _editDate = event.date;
      _editTime = TimeOfDay.fromDateTime(event.date);
      _editRepeat = event.repeatType;
      _editPetId = event.petId;
    });
  }

  void _cancelEdit() {
    setState(() => _isEditing = false);
  }

  @override
  Widget build(BuildContext context) {
    final eventsAsync = ref.watch(healthEventsByPetProvider);
    final petsAsync = ref.watch(userPetsProvider);

    return Scaffold(
      backgroundColor: _bgLight,
      body: eventsAsync.when(
        data: (events) {
          final event = events.where((e) => e.id == widget.eventId).isNotEmpty
              ? events.firstWhere((e) => e.id == widget.eventId)
              : null;

          if (event == null) {
            return SafeArea(
              child: Center(
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Icon(Icons.event_busy, size: 64, color: _textSub),
                    const SizedBox(height: 16),
                    Text('Etkinlik bulunamadı', style: TextStyle(color: _textSub, fontSize: 16)),
                    const SizedBox(height: 16),
                    TextButton(onPressed: () => context.pop(), child: const Text('Geri Dön')),
                  ],
                ),
              ),
            );
          }

          List<Pet> allPets = [];
          Pet? pet;
          petsAsync.whenData((pets) {
            allPets = pets;
            final displayPetId = _isEditing ? (_editPetId ?? event.petId) : event.petId;
            pet = pets.where((p) => p.id == displayPetId).isNotEmpty
                ? pets.firstWhere((p) => p.id == displayPetId)
                : null;
          });

          return Column(
            children: [
              Expanded(
                child: CustomScrollView(
                  slivers: [
                    SliverToBoxAdapter(child: _buildHeader(event)),
                    SliverToBoxAdapter(child: _buildHeroSection(event)),
                    SliverToBoxAdapter(child: _buildDetailsSection(event, pet, allPets)),
                    SliverToBoxAdapter(child: _buildNotesSection(event)),
                    SliverToBoxAdapter(child: _buildDeleteTextButton(event)),
                    const SliverToBoxAdapter(child: SizedBox(height: 100)),
                  ],
                ),
              ),
              _buildBottomBar(event),
            ],
          );
        },
        loading: () => const Center(child: CircularProgressIndicator(color: _primary)),
        error: (e, _) => Center(child: Text('Hata: $e')),
      ),
    );
  }

  // ─── HEADER ───────────────────────────────────────────────────
  Widget _buildHeader(HealthEvent event) {
    return Container(
      decoration: BoxDecoration(
        color: _bgLight.withValues(alpha: 0.9),
        border: Border(bottom: BorderSide(color: _primary.withValues(alpha: 0.1))),
      ),
      child: SafeArea(
        bottom: false,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(8, 8, 8, 12),
          child: Row(
            children: [
              IconButton(
                onPressed: () => context.pop(),
                icon: Icon(Icons.arrow_back, color: _primary),
                style: IconButton.styleFrom(
                  backgroundColor: _primary.withValues(alpha: 0.1),
                  shape: const CircleBorder(),
                ),
              ),
              Expanded(
                child: Text(
                  'Hatırlatıcı Detayı',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontSize: 17,
                    fontWeight: FontWeight.w700,
                    color: _textMain,
                  ),
                ),
              ),
              IconButton(
                onPressed: () => _showDeleteConfirm(event),
                icon: Icon(Icons.delete_outline, color: _textSub),
                style: IconButton.styleFrom(
                  backgroundColor: Colors.red.withValues(alpha: 0.05),
                  shape: const CircleBorder(),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  // ─── HERO SECTION ─────────────────────────────────────────────
  Widget _buildHeroSection(HealthEvent event) {
    final iconData = _getIconForType(_isEditing ? (_editType ?? event.type) : event.type);

    return Padding(
      padding: const EdgeInsets.fromLTRB(24, 24, 24, 0),
      child: Column(
        children: [
          Container(
            width: 96,
            height: 96,
            decoration: BoxDecoration(
              color: _primary.withValues(alpha: 0.1),
              shape: BoxShape.circle,
            ),
            child: Icon(iconData, color: _primary, size: 48),
          ),
          const SizedBox(height: 16),
          Text(
            _isEditing ? _titleController.text : event.title,
            style: TextStyle(
              fontSize: 22,
              fontWeight: FontWeight.w700,
              color: _textMain,
            ),
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: 4),
          Text(
            'Sağlık Hatırlatıcısı',
            style: TextStyle(
              fontSize: 14,
              fontWeight: FontWeight.w500,
              color: _textSub,
            ),
          ),
        ],
      ),
    );
  }

  // ─── DETAILS SECTION ──────────────────────────────────────────
  Widget _buildDetailsSection(HealthEvent event, Pet? pet, List<Pet> allPets) {
    final displayType = _isEditing ? (_editType ?? event.type) : event.type;
    final displayDate = _isEditing ? (_editDate ?? event.date) : event.date;
    final displayTime = _isEditing
        ? (_editTime ?? TimeOfDay.fromDateTime(event.date))
        : TimeOfDay.fromDateTime(event.date);
    final displayRepeat = _isEditing ? (_editRepeat ?? event.repeatType) : event.repeatType;

    final dateStr = DateFormat('d MMMM yyyy').format(displayDate);
    final timeStr = '${displayTime.hour.toString().padLeft(2, '0')}:${displayTime.minute.toString().padLeft(2, '0')}';

    String repeatStr;
    switch (displayRepeat) {
      case RepeatType.daily:
        repeatStr = 'Her gün';
        break;
      case RepeatType.weekly:
        repeatStr = 'Her hafta';
        break;
      case RepeatType.monthly:
        repeatStr = 'Her ay';
        break;
      case RepeatType.none:
        repeatStr = 'Tekrar etmiyor';
        break;
    }

    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 24, 16, 0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _buildSectionLabel('DETAYLAR'),
          const SizedBox(height: 8),

          // Reminder Name
          _buildDetailRow(
            icon: Icons.label_outline,
            label: 'Hatırlatıcı İsmi',
            value: _isEditing ? null : event.title,
            editWidget: _isEditing
                ? TextField(
                    controller: _titleController,
                    style: TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.w600,
                      color: _textMain,
                    ),
                    decoration: InputDecoration(
                      border: InputBorder.none,
                      isDense: true,
                      contentPadding: EdgeInsets.zero,
                      filled: true,
                      fillColor: _cardBg,
                    ),
                    onChanged: (_) => setState(() {}),
                  )
                : null,
          ),
          const SizedBox(height: 8),

          // Pet
          GestureDetector(
            onTap: _isEditing ? () => _showPetPicker(allPets) : null,
            child: _buildPetRow(pet),
          ),
          const SizedBox(height: 8),

          // Category
          _buildCategorySection(displayType),
          const SizedBox(height: 8),

          // Date & Time
          GestureDetector(
            onTap: _isEditing ? () => _pickDate() : null,
            child: _buildDetailRow(
              icon: Icons.calendar_today,
              label: 'Tarih ve Saat',
              value: '$dateStr, $timeStr',
              trailing: _isEditing ? Icon(Icons.edit, size: 16, color: _primary) : null,
            ),
          ),
          const SizedBox(height: 8),

          // Repeat
          GestureDetector(
            onTap: _isEditing ? () => _pickRepeat() : null,
            child: _buildDetailRow(
              icon: Icons.event_repeat,
              label: 'Tekrarlama',
              value: repeatStr,
              trailing: _isEditing ? Icon(Icons.edit, size: 16, color: _primary) : null,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildDetailRow({
    required IconData icon,
    required String label,
    String? value,
    Widget? editWidget,
    Widget? trailing,
  }) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: _cardBg,
        borderRadius: BorderRadius.circular(14),
        boxShadow: [
          BoxShadow(color: Colors.black.withValues(alpha: 0.03), blurRadius: 6, offset: const Offset(0, 2)),
        ],
      ),
      child: Row(
        children: [
          Container(
            width: 48,
            height: 48,
            decoration: BoxDecoration(
              color: _primary.withValues(alpha: 0.1),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Icon(icon, color: _primary, size: 22),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(label, style: TextStyle(fontSize: 11, color: _textSub)),
                const SizedBox(height: 2),
                editWidget ??
                    Text(
                      value ?? '',
                      style: TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w600,
                        color: _textMain,
                      ),
                    ),
              ],
            ),
          ),
          if (trailing != null) trailing,
        ],
      ),
    );
  }

  Widget _buildPetRow(Pet? pet) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: _cardBg,
        borderRadius: BorderRadius.circular(14),
        boxShadow: [
          BoxShadow(color: Colors.black.withValues(alpha: 0.03), blurRadius: 6, offset: const Offset(0, 2)),
        ],
      ),
      child: Row(
        children: [
          Container(
            width: 48,
            height: 48,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              border: Border.all(color: _primary.withValues(alpha: 0.2), width: 2),
            ),
            child: ClipOval(
              child: pet?.avatarUrl != null
                  ? Image.network(
                      pet!.avatarUrl!,
                      fit: BoxFit.cover,
                      errorBuilder: (_, __, ___) =>
                          Icon(Icons.pets, color: _primary, size: 24),
                    )
                  : Icon(Icons.pets, color: _primary, size: 24),
            ),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('Evcil Hayvan', style: TextStyle(fontSize: 11, color: _textSub)),
                const SizedBox(height: 2),
                Text(
                  pet?.name ?? 'Bilinmeyen',
                  style: TextStyle(fontSize: 14, fontWeight: FontWeight.w600, color: _textMain),
                ),
              ],
            ),
          ),
          if (_isEditing)
            Icon(Icons.edit, size: 16, color: _primary),
        ],
      ),
    );
  }

  void _showPetPicker(List<Pet> pets) {
    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.transparent,
      builder: (ctx) {
        return Container(
          decoration: const BoxDecoration(
            color: _cardBg,
            borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
          ),
          padding: const EdgeInsets.fromLTRB(24, 12, 24, 32),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 40,
                height: 4,
                decoration: BoxDecoration(color: _borderColor, borderRadius: BorderRadius.circular(2)),
              ),
              const SizedBox(height: 20),
              Text('Evcil Hayvan Seç', style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700, color: _textMain)),
              const SizedBox(height: 16),
              ...pets.map((p) {
                final isSelected = (_editPetId ?? '') == p.id;
                return ListTile(
                  leading: CircleAvatar(
                    backgroundImage: p.avatarUrl != null ? NetworkImage(p.avatarUrl!) : null,
                    backgroundColor: _primary.withValues(alpha: 0.1),
                    child: p.avatarUrl == null ? Icon(Icons.pets, color: _primary, size: 20) : null,
                  ),
                  title: Text(p.name, style: TextStyle(fontWeight: FontWeight.w600, color: isSelected ? _primary : _textMain)),
                  trailing: isSelected ? Icon(Icons.check_circle, color: _primary) : null,
                  onTap: () {
                    setState(() => _editPetId = p.id);
                    Navigator.pop(ctx);
                  },
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                );
              }),
            ],
          ),
        );
      },
    );
  }

  // ─── CATEGORY SECTION ─────────────────────────────────────────
  Widget _buildCategorySection(HealthEventType currentType) {
    final categories = [
      _CatChip(HealthEventType.vetVisit, 'Veteriner', Icons.medical_services),
      _CatChip(HealthEventType.vaccination, 'Aşılama', Icons.vaccines),
      _CatChip(HealthEventType.grooming, 'Tıraş', Icons.content_cut),
      _CatChip(HealthEventType.medication, 'İlaç', Icons.medication),
      _CatChip(HealthEventType.other, 'Diğer', Icons.more_horiz),
    ];

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: _cardBg,
        borderRadius: BorderRadius.circular(14),
        boxShadow: [
          BoxShadow(color: Colors.black.withValues(alpha: 0.03), blurRadius: 6, offset: const Offset(0, 2)),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            _isEditing ? 'KATEGORİ DEĞİŞTİR' : 'KATEGORİ',
            style: TextStyle(
              fontSize: 11,
              fontWeight: FontWeight.w700,
              letterSpacing: 1.0,
              color: _textSub,
            ),
          ),
          const SizedBox(height: 12),
          Wrap(
            spacing: 10,
            runSpacing: 10,
            children: categories.map((cat) {
              final isSelected = currentType == cat.type;
              return GestureDetector(
                onTap: _isEditing ? () => setState(() => _editType = cat.type) : null,
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 200),
                  padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                  decoration: BoxDecoration(
                    color: isSelected ? _primary : _cardBg,
                    borderRadius: BorderRadius.circular(50),
                    border: Border.all(
                      color: isSelected ? _primary : _borderColor,
                    ),
                    boxShadow: isSelected
                        ? [BoxShadow(color: _primary.withValues(alpha: 0.2), blurRadius: 8, offset: const Offset(0, 2))]
                        : [],
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(cat.icon, size: 18, color: isSelected ? Colors.white : _textSub),
                      const SizedBox(width: 6),
                      Text(
                        cat.label,
                        style: TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.w600,
                          color: isSelected ? Colors.white : _textMain,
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

  // ─── NOTES SECTION ────────────────────────────────────────────
  Widget _buildNotesSection(HealthEvent event) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 24, 16, 0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _buildSectionLabel('NOTLAR'),
          const SizedBox(height: 8),
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(16),
            constraints: const BoxConstraints(minHeight: 80),
            decoration: BoxDecoration(
              color: _cardBg,
              borderRadius: BorderRadius.circular(14),
              boxShadow: [
                BoxShadow(color: Colors.black.withValues(alpha: 0.03), blurRadius: 6, offset: const Offset(0, 2)),
              ],
            ),
            child: _isEditing
                ? TextField(
                    controller: _notesController,
                    maxLines: 3,
                    style: TextStyle(fontSize: 14, color: _textMain, height: 1.5),
                    decoration: InputDecoration(
                      hintText: 'Not ekle...',
                      hintStyle: TextStyle(color: _textSub),
                      border: InputBorder.none,
                      isDense: true,
                      contentPadding: EdgeInsets.zero,
                      filled: true,
                      fillColor: _cardBg,
                    ),
                  )
                : Text(
                    (event.notes != null && event.notes!.isNotEmpty) ? event.notes! : 'Not yok',
                    style: TextStyle(
                      fontSize: 14,
                      color: (event.notes != null && event.notes!.isNotEmpty) ? _textMain : _textSub,
                      height: 1.5,
                    ),
                  ),
          ),
        ],
      ),
    );
  }

  // ─── DELETE TEXT BUTTON ────────────────────────────────────────
  Widget _buildDeleteTextButton(HealthEvent event) {
    return Padding(
      padding: const EdgeInsets.only(top: 24),
      child: Center(
        child: TextButton.icon(
          onPressed: () => _showDeleteConfirm(event),
          icon: const Icon(Icons.delete_forever, size: 18, color: Colors.red),
          label: const Text(
            'Hatırlatıcıyı Tamamen Sil',
            style: TextStyle(
              color: Colors.red,
              fontWeight: FontWeight.w600,
              fontSize: 13,
            ),
          ),
        ),
      ),
    );
  }

  // ─── BOTTOM BAR ───────────────────────────────────────────────
  Widget _buildBottomBar(HealthEvent event) {
    return Container(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 16),
      decoration: BoxDecoration(
        color: _bgLight.withValues(alpha: 0.95),
        border: Border(top: BorderSide(color: _primary.withValues(alpha: 0.1))),
      ),
      child: SafeArea(
        top: false,
        child: _isEditing
            ? Row(
                children: [
                  Expanded(
                    child: OutlinedButton(
                      onPressed: _cancelEdit,
                      style: OutlinedButton.styleFrom(
                        foregroundColor: _textSub,
                        side: BorderSide(color: _borderColor),
                        padding: const EdgeInsets.symmetric(vertical: 16),
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                      ),
                      child: const Text('İptal', style: TextStyle(fontWeight: FontWeight.w700, fontSize: 14)),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    flex: 2,
                    child: ElevatedButton(
                      onPressed: _isLoading ? null : () => _saveChanges(event),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: _primary,
                        foregroundColor: Colors.white,
                        padding: const EdgeInsets.symmetric(vertical: 16),
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                        elevation: 4,
                        shadowColor: _primary.withValues(alpha: 0.3),
                      ),
                      child: _isLoading
                          ? const SizedBox(height: 20, width: 20, child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2))
                          : const Text('Kaydet', style: TextStyle(fontWeight: FontWeight.w700, fontSize: 14)),
                    ),
                  ),
                ],
              )
            : Row(
                children: [
                  Expanded(
                    child: OutlinedButton(
                      onPressed: () => _enterEditMode(event),
                      style: OutlinedButton.styleFrom(
                        foregroundColor: _primary,
                        side: BorderSide(color: _primary.withValues(alpha: 0.3), width: 2),
                        padding: const EdgeInsets.symmetric(vertical: 16),
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                      ),
                      child: const Text('Düzenle', style: TextStyle(fontWeight: FontWeight.w700, fontSize: 14)),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    flex: 2,
                    child: ElevatedButton(
                      onPressed: _isLoading ? null : () => _markComplete(event),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: _primary,
                        foregroundColor: Colors.white,
                        padding: const EdgeInsets.symmetric(vertical: 16),
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                        elevation: 4,
                        shadowColor: _primary.withValues(alpha: 0.3),
                      ),
                      child: const Text('Tamamlandı Olarak İşaretle', style: TextStyle(fontWeight: FontWeight.w700, fontSize: 14)),
                    ),
                  ),
                ],
              ),
      ),
    );
  }

  // ─── HELPERS ──────────────────────────────────────────────────
  Widget _buildSectionLabel(String text) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 4),
      child: Text(
        text,
        style: TextStyle(
          fontSize: 12,
          fontWeight: FontWeight.w700,
          letterSpacing: 1.0,
          color: _textSub,
        ),
      ),
    );
  }

  IconData _getIconForType(HealthEventType type) {
    switch (type) {
      case HealthEventType.vaccination:
        return Icons.vaccines;
      case HealthEventType.medication:
        return Icons.medication;
      case HealthEventType.grooming:
        return Icons.content_cut;
      case HealthEventType.vetVisit:
        return Icons.medical_services;
      case HealthEventType.other:
        return Icons.more_horiz;
    }
  }

  // ─── ACTIONS ──────────────────────────────────────────────────
  Future<void> _pickDate() async {
    final picked = await showDatePicker(
      context: context,
      initialDate: _editDate ?? DateTime.now(),
      firstDate: DateTime(2020),
      lastDate: DateTime(2030),
    );
    if (picked != null) {
      setState(() => _editDate = picked);
      // Then pick time
      if (mounted) {
        final timePicked = await showTimePicker(
          context: context,
          initialTime: _editTime ?? TimeOfDay.now(),
          builder: (context, child) {
            return MediaQuery(
              data: MediaQuery.of(context).copyWith(alwaysUse24HourFormat: true),
              child: child!,
            );
          },
        );
        if (timePicked != null) {
          setState(() => _editTime = timePicked);
        }
      }
    }
  }

  void _pickRepeat() {
    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.transparent,
      builder: (ctx) {
        return Container(
          decoration: const BoxDecoration(
            color: _cardBg,
            borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
          ),
          padding: const EdgeInsets.fromLTRB(24, 12, 24, 32),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 40,
                height: 4,
                decoration: BoxDecoration(color: _borderColor, borderRadius: BorderRadius.circular(2)),
              ),
              const SizedBox(height: 20),
              Text('Tekrarlama', style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700, color: _textMain)),
              const SizedBox(height: 16),
              ..._buildRepeatOptions(ctx),
            ],
          ),
        );
      },
    );
  }

  List<Widget> _buildRepeatOptions(BuildContext ctx) {
    final options = [
      (RepeatType.none, 'Tekrar etmiyor', Icons.close),
      (RepeatType.daily, 'Her gün', Icons.today),
      (RepeatType.weekly, 'Her hafta', Icons.view_week),
      (RepeatType.monthly, 'Her ay', Icons.calendar_month),
    ];
    return options.map((opt) {
      final isSelected = _editRepeat == opt.$1;
      return ListTile(
        leading: Icon(opt.$3, color: isSelected ? _primary : _textSub),
        title: Text(opt.$2, style: TextStyle(fontWeight: FontWeight.w600, color: isSelected ? _primary : _textMain)),
        trailing: isSelected ? Icon(Icons.check_circle, color: _primary) : null,
        onTap: () {
          setState(() => _editRepeat = opt.$1);
          Navigator.pop(ctx);
        },
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      );
    }).toList();
  }

  Future<void> _saveChanges(HealthEvent event) async {
    setState(() => _isLoading = true);

    final newDate = DateTime(
      (_editDate ?? event.date).year,
      (_editDate ?? event.date).month,
      (_editDate ?? event.date).day,
      (_editTime ?? TimeOfDay.fromDateTime(event.date)).hour,
      (_editTime ?? TimeOfDay.fromDateTime(event.date)).minute,
    );

    final updated = event.copyWith(
      title: _titleController.text.isNotEmpty ? _titleController.text : event.title,
      petId: _editPetId ?? event.petId,
      type: _editType ?? event.type,
      date: newDate,
      repeatType: _editRepeat ?? event.repeatType,
      notes: _notesController.text.isEmpty ? null : _notesController.text,
    );

    await ref.read(healthRepositoryProvider).addEvent(updated);

    if (mounted) {
      setState(() {
        _isLoading = false;
        _isEditing = false;
      });
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Hatırlatıcı güncellendi!')),
      );
    }
  }

  Future<void> _markComplete(HealthEvent event) async {
    setState(() => _isLoading = true);
    await ref.read(healthRepositoryProvider).toggleComplete(event.id, true);
    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Tamamlandı olarak işaretlendi!')),
      );
      context.pop();
    }
  }

  void _showDeleteConfirm(HealthEvent event) {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Hatırlatıcıyı Sil'),
        content: const Text('Bu hatırlatıcı kalıcı olarak silinecektir. Emin misiniz?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('İptal'),
          ),
          TextButton(
            onPressed: () async {
              Navigator.pop(ctx);
              await ref.read(healthRepositoryProvider).deleteEvent(event.id);
              if (event.notificationId != null) {
                await NotificationService().cancelNotification(event.notificationId!);
              }
              if (mounted) context.pop();
            },
            child: const Text('Sil', style: TextStyle(color: Colors.red)),
          ),
        ],
      ),
    );
  }
}

class _CatChip {
  final HealthEventType type;
  final String label;
  final IconData icon;
  const _CatChip(this.type, this.label, this.icon);
}
