import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import 'package:table_calendar/table_calendar.dart';
import 'package:fl_chart/fl_chart.dart';
import 'package:uuid/uuid.dart';
import 'package:firebase_auth/firebase_auth.dart';
import '../../../shared/services/notification_service.dart';
import '../data/health_repository.dart';
import '../data/activity_repository.dart';
import '../domain/health_event.dart';
import '../domain/activity_log.dart';
import '../../virtual_pet/data/pet_repository.dart';
import '../../virtual_pet/domain/pet.dart';
import '../../../shared/widgets/ad_banner_widget.dart';

class HealthDashboardScreen extends ConsumerStatefulWidget {
  const HealthDashboardScreen({super.key});

  @override
  ConsumerState<HealthDashboardScreen> createState() =>
      _HealthDashboardScreenState();
}

class _HealthDashboardScreenState
    extends ConsumerState<HealthDashboardScreen> {
  DateTime _focusedDay = DateTime.now();
  DateTime? _selectedDay;

  // Renk Paleti
  static const Color _primaryOrange = Color(0xFFF48C25);
  static const Color _bgLight = Color(0xFFF8F7F5);
  static const Color _surfaceLight = Color(0xFFFFFFFF);
  static const Color _textMain = Color(0xFF1C140D);
  static const Color _textSub = Color(0xFF9C7349);
  static const Color _borderLight = Color(0xFFF4EDE7);

  @override
  void initState() {
    super.initState();
    _selectedDay = _focusedDay;
  }

  @override
  Widget build(BuildContext context) {
    final petsAsync = ref.watch(userPetsProvider);
    final selectedPetId = ref.watch(selectedPetIdProvider);
    final eventsAsync = ref.watch(healthEventsByPetProvider);

    return Scaffold(
      backgroundColor: _bgLight,
      body: petsAsync.when(
        data: (pets) {
          // İlk yüklemede otomatik olarak ilk hayvanı seç
          if (selectedPetId == null && pets.isNotEmpty) {
            WidgetsBinding.instance.addPostFrameCallback((_) {
              ref.read(selectedPetIdProvider.notifier).select(pets.first.id);
            });
          }

          final selectedPet = pets.where((p) => p.id == selectedPetId).isNotEmpty
              ? pets.firstWhere((p) => p.id == selectedPetId)
              : (pets.isNotEmpty ? pets.first : null);

          return CustomScrollView(
            slivers: [
              // Header
              SliverToBoxAdapter(child: _buildHeader(context, selectedPet)),
              // Calendar
              SliverToBoxAdapter(
                child: eventsAsync.when(
                  data: (events) => _buildCalendar(events),
                  loading: () => const SizedBox.shrink(),
                  error: (_, __) => const SizedBox.shrink(),
                ),
              ),
              // Upcoming
              SliverToBoxAdapter(
                child: eventsAsync.when(
                  data: (events) => _buildUpcoming(events),
                  loading: () => const Padding(
                    padding: EdgeInsets.all(24),
                    child: Center(child: CircularProgressIndicator(color: _primaryOrange)),
                  ),
                  error: (e, _) => Padding(
                    padding: const EdgeInsets.all(24),
                    child: Center(child: Text('Hata: $e')),
                  ),
                ),
              ),
              // Banner Reklam
              const SliverToBoxAdapter(
                child: Padding(
                  padding: EdgeInsets.symmetric(horizontal: 16, vertical: 4),
                  child: Center(child: AdBannerWidget()),
                ),
              ),
              // Health Tracking
              SliverToBoxAdapter(
                child: _buildHealthTracking(selectedPet),
              ),
              // Bottom Spacing
              const SliverToBoxAdapter(child: SizedBox(height: 100)),
            ],
          );
        },
        loading: () => const Center(child: CircularProgressIndicator(color: _primaryOrange)),
        error: (e, _) => Center(child: Text('Hata: $e')),
      ),
    );
  }

  // ─── HEADER ───────────────────────────────────────────────────
  Widget _buildHeader(BuildContext context, Pet? selectedPet) {
    final now = DateTime.now();
    final dateStr = DateFormat('MMMM d, yyyy').format(now);

    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 56, 24, 8),
      child: Row(
        children: [
          // Geri butonu
          _buildHeaderButton(
            icon: Icons.arrow_back,
            color: _primaryOrange,
            onTap: () => context.go('/'),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Calendar & Health',
                  style: TextStyle(
                    fontSize: 24,
                    fontWeight: FontWeight.w800,
                    color: _textMain,
                    letterSpacing: -0.5,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  selectedPet != null ? '${selectedPet.name} • $dateStr' : dateStr,
                  style: TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w500,
                    color: _textSub,
                  ),
                ),
              ],
            ),
          ),
          Row(
            children: [
              // Add Alarm button
              _buildHeaderButton(
                icon: Icons.alarm_add,
                color: _primaryOrange,
                onTap: () => context.push('/health/add'),
              ),
              const SizedBox(width: 10),
              // Notification button
              _buildHeaderButton(
                icon: Icons.notifications_outlined,
                color: _primaryOrange,
                onTap: () {},
              ),
              const SizedBox(width: 10),
              // Pet Selector button (Pati butonu)
              _buildHeaderButton(
                icon: Icons.pets,
                color: _textMain,
                onTap: () => _showPetSelector(context),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildHeaderButton({
    required IconData icon,
    required Color color,
    required VoidCallback onTap,
  }) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        width: 42,
        height: 42,
        decoration: BoxDecoration(
          color: _surfaceLight,
          shape: BoxShape.circle,
          boxShadow: [
            BoxShadow(
              color: Colors.black.withOpacity(0.04),
              blurRadius: 8,
              offset: const Offset(0, 2),
            ),
          ],
          border: Border.all(color: _borderLight, width: 1),
        ),
        child: Icon(icon, color: color, size: 20),
      ),
    );
  }

  // ─── PET SELECTOR BOTTOM SHEET ──────────────────────────────
  void _showPetSelector(BuildContext context) {
    final petsAsync = ref.read(userPetsProvider);
    final currentPetId = ref.read(selectedPetIdProvider);

    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.transparent,
      isScrollControlled: true,
      builder: (ctx) {
        return Container(
          decoration: const BoxDecoration(
            color: _surfaceLight,
            borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
          ),
          padding: const EdgeInsets.fromLTRB(24, 12, 24, 32),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              // Handle
              Container(
                width: 40,
                height: 4,
                decoration: BoxDecoration(
                  color: _borderLight,
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
              const SizedBox(height: 20),
              Row(
                children: [
                  Icon(Icons.pets, color: _primaryOrange, size: 22),
                  const SizedBox(width: 10),
                  Text(
                    'Hayvanını Seç',
                    style: TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.w700,
                      color: _textMain,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 16),
              petsAsync.when(
                data: (pets) {
                  if (pets.isEmpty) {
                    return Padding(
                      padding: const EdgeInsets.symmetric(vertical: 32),
                      child: Column(
                        children: [
                          Icon(Icons.pets, size: 48, color: _textSub.withOpacity(0.3)),
                          const SizedBox(height: 12),
                          Text(
                            'Henüz hayvan eklenmemiş',
                            style: TextStyle(color: _textSub, fontSize: 14),
                          ),
                        ],
                      ),
                    );
                  }
                  return Column(
                    children: pets.map((pet) {
                      final isSelected = pet.id == currentPetId;
                      return GestureDetector(
                        onTap: () {
                          ref.read(selectedPetIdProvider.notifier).select(pet.id);
                          Navigator.pop(ctx);
                        },
                        child: AnimatedContainer(
                          duration: const Duration(milliseconds: 200),
                          margin: const EdgeInsets.only(bottom: 10),
                          padding: const EdgeInsets.all(14),
                          decoration: BoxDecoration(
                            color: isSelected
                                ? _primaryOrange.withOpacity(0.08)
                                : _bgLight,
                            borderRadius: BorderRadius.circular(16),
                            border: Border.all(
                              color: isSelected ? _primaryOrange : _borderLight,
                              width: isSelected ? 2 : 1,
                            ),
                          ),
                          child: Row(
                            children: [
                              // Avatar
                              Container(
                                width: 48,
                                height: 48,
                                decoration: BoxDecoration(
                                  color: _primaryOrange.withOpacity(0.1),
                                  borderRadius: BorderRadius.circular(14),
                                ),
                                child: pet.avatarUrl != null
                                    ? ClipRRect(
                                        borderRadius: BorderRadius.circular(14),
                                        child: Image.network(
                                          pet.avatarUrl!,
                                          fit: BoxFit.cover,
                                          errorBuilder: (_, __, ___) =>
                                              Icon(Icons.pets, color: _primaryOrange),
                                        ),
                                      )
                                    : Icon(Icons.pets, color: _primaryOrange),
                              ),
                              const SizedBox(width: 14),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      pet.name,
                                      style: TextStyle(
                                        fontSize: 15,
                                        fontWeight: FontWeight.w700,
                                        color: _textMain,
                                      ),
                                    ),
                                    const SizedBox(height: 2),
                                    Text(
                                      '${pet.breed ?? pet.type.name} • ${pet.weight != null ? '${pet.weight} kg' : ''}',
                                      style: TextStyle(
                                        fontSize: 12,
                                        color: _textSub,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                              if (isSelected)
                                Container(
                                  padding: const EdgeInsets.all(4),
                                  decoration: BoxDecoration(
                                    color: _primaryOrange,
                                    shape: BoxShape.circle,
                                  ),
                                  child: const Icon(Icons.check, color: Colors.white, size: 14),
                                ),
                            ],
                          ),
                        ),
                      );
                    }).toList(),
                  );
                },
                loading: () => const Padding(
                  padding: EdgeInsets.all(32),
                  child: CircularProgressIndicator(color: _primaryOrange),
                ),
                error: (e, _) => Text('Hata: $e'),
              ),
            ],
          ),
        );
      },
    );
  }

  // ─── CALENDAR ─────────────────────────────────────────────────
  Widget _buildCalendar(List<HealthEvent> events) {
    // Group events by day for marker dots
    Map<DateTime, List<HealthEvent>> eventsMap = {};
    for (var e in events) {
      final key = DateTime(e.date.year, e.date.month, e.date.day);
      if (eventsMap[key] == null) eventsMap[key] = [];
      eventsMap[key]!.add(e);
    }

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
      child: Container(
        decoration: BoxDecoration(
          color: _surfaceLight,
          borderRadius: BorderRadius.circular(20),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withOpacity(0.03),
              blurRadius: 12,
              offset: const Offset(0, 4),
            ),
          ],
          border: Border.all(color: _borderLight),
        ),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(20),
          child: TableCalendar<HealthEvent>(
            firstDay: DateTime.utc(2020, 1, 1),
            lastDay: DateTime.utc(2030, 12, 31),
            focusedDay: _focusedDay,
            selectedDayPredicate: (day) => isSameDay(_selectedDay, day),
            onDaySelected: (selectedDay, focusedDay) {
              setState(() {
                _selectedDay = selectedDay;
                _focusedDay = focusedDay;
              });
            },
            eventLoader: (day) {
              final key = DateTime(day.year, day.month, day.day);
              return eventsMap[key] ?? [];
            },
            headerStyle: HeaderStyle(
              formatButtonVisible: false,
              titleCentered: true,
              titleTextStyle: TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.w700,
                color: _textMain,
              ),
              leftChevronIcon: Icon(Icons.chevron_left, color: _textSub, size: 20),
              rightChevronIcon: Icon(Icons.chevron_right, color: _textSub, size: 20),
            ),
            daysOfWeekStyle: DaysOfWeekStyle(
              weekdayStyle: TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: _textSub),
              weekendStyle: TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: _textSub),
            ),
            calendarStyle: CalendarStyle(
              todayDecoration: BoxDecoration(
                color: _primaryOrange.withOpacity(0.15),
                shape: BoxShape.circle,
              ),
              todayTextStyle: TextStyle(
                color: _primaryOrange,
                fontWeight: FontWeight.w700,
              ),
              selectedDecoration: BoxDecoration(
                color: _primaryOrange,
                shape: BoxShape.circle,
                boxShadow: [
                  BoxShadow(
                    color: _primaryOrange.withOpacity(0.3),
                    blurRadius: 8,
                    offset: const Offset(0, 2),
                  ),
                ],
              ),
              selectedTextStyle: const TextStyle(
                color: Colors.white,
                fontWeight: FontWeight.w700,
              ),
              defaultTextStyle: TextStyle(
                color: _textMain,
                fontWeight: FontWeight.w500,
              ),
              weekendTextStyle: TextStyle(
                color: _textMain,
                fontWeight: FontWeight.w500,
              ),
              outsideTextStyle: TextStyle(
                color: _textSub.withOpacity(0.4),
              ),
              markerDecoration: BoxDecoration(
                color: _primaryOrange,
                shape: BoxShape.circle,
              ),
              markerSize: 5,
              markersMaxCount: 1,
            ),
          ),
        ),
      ),
    );
  }

  String _monthName(int month) {
    const months = ['Ocak', 'Şubat', 'Mart', 'Nisan', 'Mayıs', 'Haziran',
      'Temmuz', 'Ağustos', 'Eylül', 'Ekim', 'Kasım', 'Aralık'];
    return months[month - 1];
  }

  // ─── UPCOMING ─────────────────────────────────────────────────
  Widget _buildUpcoming(List<HealthEvent> events) {
    final selected = _selectedDay ?? DateTime.now();
    final dayEvents = events.where((e) =>
      !e.isCompleted &&
      e.date.year == selected.year &&
      e.date.month == selected.month &&
      e.date.day == selected.day
    ).toList();
    dayEvents.sort((a, b) => a.date.compareTo(b.date));

    // Format selected day for header
    final isToday = isSameDay(selected, DateTime.now());
    final headerText = isToday
        ? 'Bugünün Hatırlatıcıları'
        : '${selected.day} ${_monthName(selected.month)} Hatırlatıcıları';

    return Padding(
      padding: const EdgeInsets.fromLTRB(24, 20, 24, 0),
      child: Column(
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Expanded(
                child: Text(
                  headerText,
                  style: TextStyle(
                    fontSize: 17,
                    fontWeight: FontWeight.w700,
                    color: _textMain,
                  ),
                  overflow: TextOverflow.ellipsis,
                ),
              ),
              Text(
                '${dayEvents.length} etkinlik',
                style: TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w600,
                  color: _primaryOrange,
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          if (dayEvents.isEmpty)
            Container(
              width: double.infinity,
              padding: const EdgeInsets.symmetric(vertical: 24),
              decoration: BoxDecoration(
                color: _surfaceLight,
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: _borderLight),
              ),
              child: Column(
                children: [
                  Icon(Icons.event_available, color: _textSub.withValues(alpha: 0.3), size: 36),
                  const SizedBox(height: 8),
                  Text(
                    isToday ? 'Bugün için hatırlatıcı yok' : 'Bu gün için hatırlatıcı yok',
                    style: TextStyle(color: _textSub, fontSize: 13),
                  ),
                ],
              ),
            )
          else
            ...dayEvents.map((e) => _buildUpcomingCard(e)),
        ],
      ),
    );
  }

  Widget _buildUpcomingCard(HealthEvent event) {
    IconData icon;
    Color color;
    Color bgColor;
    String categoryLabel;
    switch (event.type) {
      case HealthEventType.vaccination:
        icon = Icons.vaccines;
        color = _primaryOrange;
        bgColor = const Color(0xFFFFF3E0);
        categoryLabel = 'Aşı';
        break;
      case HealthEventType.grooming:
        icon = Icons.content_cut;
        color = const Color(0xFF2196F3);
        bgColor = const Color(0xFFE3F2FD);
        categoryLabel = 'Tıraş';
        break;
      case HealthEventType.vetVisit:
        icon = Icons.local_hospital;
        color = const Color(0xFF4CAF50);
        bgColor = const Color(0xFFE8F5E9);
        categoryLabel = 'Veteriner';
        break;
      case HealthEventType.medication:
        icon = Icons.medication;
        color = const Color(0xFFE91E63);
        bgColor = const Color(0xFFFCE4EC);
        categoryLabel = 'İlaç';
        break;
      case HealthEventType.other:
        icon = Icons.more_horiz;
        color = const Color(0xFF607D8B);
        bgColor = const Color(0xFFECEFF1);
        categoryLabel = 'Diğer';
        break;
    }

    // Date formatting
    final dateStr = DateFormat('d MMM yyyy').format(event.date);
    final timeStr = '${event.date.hour.toString().padLeft(2, '0')}:${event.date.minute.toString().padLeft(2, '0')}';

    // Time remaining calculation
    final now = DateTime.now();
    final diff = event.date.difference(now);
    String timeRemaining;
    Color timeColor;
    if (diff.isNegative) {
      timeRemaining = 'Geçmiş';
      timeColor = Colors.red;
    } else if (diff.inDays > 0) {
      timeRemaining = '${diff.inDays} gün sonra';
      timeColor = diff.inDays <= 3 ? Colors.orange : const Color(0xFF4CAF50);
    } else if (diff.inHours > 0) {
      timeRemaining = '${diff.inHours} saat sonra';
      timeColor = Colors.orange;
    } else {
      timeRemaining = '${diff.inMinutes} dk sonra';
      timeColor = Colors.red;
    }

    // Repeat label
    String? repeatLabel;
    IconData? repeatIcon;
    switch (event.repeatType) {
      case RepeatType.daily:
        repeatLabel = 'Her gün';
        repeatIcon = Icons.today;
        break;
      case RepeatType.weekly:
        repeatLabel = 'Her hafta';
        repeatIcon = Icons.view_week;
        break;
      case RepeatType.monthly:
        repeatLabel = 'Her ay';
        repeatIcon = Icons.calendar_month;
        break;
      case RepeatType.none:
        break;
    }

    // Get pet name
    final petsAsync = ref.watch(userPetsProvider);
    String petName = '';
    petsAsync.whenData((pets) {
      final match = pets.where((p) => p.id == event.petId);
      if (match.isNotEmpty) petName = match.first.name;
    });

    return GestureDetector(
      onTap: () => context.push('/health/detail/${event.id}'),
      child: Container(
        margin: const EdgeInsets.only(bottom: 12),
        decoration: BoxDecoration(
          color: _surfaceLight,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: _borderLight),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.03),
              blurRadius: 10,
              offset: const Offset(0, 3),
            ),
          ],
        ),
        child: IntrinsicHeight(
          child: Row(
            children: [
              // Color accent stripe
              Container(
                width: 5,
                decoration: BoxDecoration(
                  color: color,
                  borderRadius: const BorderRadius.only(
                    topLeft: Radius.circular(16),
                    bottomLeft: Radius.circular(16),
                  ),
                ),
              ),
              // Main content
              Expanded(
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(12, 14, 8, 14),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      // Top row — Category badge + Time remaining chip
                      Row(
                        children: [
                          Container(
                            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                            decoration: BoxDecoration(
                              color: bgColor,
                              borderRadius: BorderRadius.circular(6),
                            ),
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Icon(icon, size: 13, color: color),
                                const SizedBox(width: 4),
                                Text(
                                  categoryLabel,
                                  style: TextStyle(fontSize: 11, fontWeight: FontWeight.w700, color: color),
                                ),
                              ],
                            ),
                          ),
                          const Spacer(),
                          Container(
                            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                            decoration: BoxDecoration(
                              color: timeColor.withValues(alpha: 0.1),
                              borderRadius: BorderRadius.circular(6),
                            ),
                            child: Text(
                              timeRemaining,
                              style: TextStyle(fontSize: 10, fontWeight: FontWeight.w700, color: timeColor),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 10),

                      // Title
                      Text(
                        event.title,
                        style: TextStyle(
                          fontSize: 15,
                          fontWeight: FontWeight.w700,
                          color: _textMain,
                        ),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                      const SizedBox(height: 6),

                      // Details row: pet + date + time
                      Row(
                        children: [
                          if (petName.isNotEmpty) ...[
                            Icon(Icons.pets, size: 13, color: _textSub),
                            const SizedBox(width: 3),
                            Text(
                              petName,
                              style: TextStyle(fontSize: 12, color: _textSub, fontWeight: FontWeight.w500),
                            ),
                            Container(
                              margin: const EdgeInsets.symmetric(horizontal: 6),
                              width: 3,
                              height: 3,
                              decoration: BoxDecoration(color: _textSub, shape: BoxShape.circle),
                            ),
                          ],
                          Icon(Icons.calendar_today, size: 12, color: _textSub),
                          const SizedBox(width: 3),
                          Text(
                            dateStr,
                            style: TextStyle(fontSize: 12, color: _textSub, fontWeight: FontWeight.w500),
                          ),
                          Container(
                            margin: const EdgeInsets.symmetric(horizontal: 6),
                            width: 3,
                            height: 3,
                            decoration: BoxDecoration(color: _textSub, shape: BoxShape.circle),
                          ),
                          Icon(Icons.schedule, size: 12, color: _textSub),
                          const SizedBox(width: 3),
                          Text(
                            timeStr,
                            style: TextStyle(fontSize: 12, color: _textSub, fontWeight: FontWeight.w500),
                          ),
                        ],
                      ),

                      // Repeat row (if any)
                      if (repeatLabel != null) ...[
                        const SizedBox(height: 6),
                        Row(
                          children: [
                            Icon(repeatIcon, size: 13, color: _primaryOrange),
                            const SizedBox(width: 4),
                            Text(
                              repeatLabel,
                              style: TextStyle(fontSize: 11, fontWeight: FontWeight.w600, color: _primaryOrange),
                            ),
                          ],
                        ),
                      ],

                      // Notes preview (if any)
                      if (event.notes != null && event.notes!.isNotEmpty) ...[
                        const SizedBox(height: 6),
                        Row(
                          children: [
                            Icon(Icons.sticky_note_2_outlined, size: 13, color: _textSub),
                            const SizedBox(width: 4),
                            Expanded(
                              child: Text(
                                event.notes!,
                                style: TextStyle(fontSize: 11, color: _textSub, fontStyle: FontStyle.italic),
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                              ),
                            ),
                          ],
                        ),
                      ],
                    ],
                  ),
                ),
              ),
              // Right side — More button
              PopupMenuButton<String>(
                icon: Icon(Icons.more_vert, color: _textSub, size: 20),
                onSelected: (val) async {
                  if (val == 'complete') {
                    await ref.read(healthRepositoryProvider).toggleComplete(event.id, true);
                  } else if (val == 'delete') {
                    await ref.read(healthRepositoryProvider).deleteEvent(event.id);
                    if (event.notificationId != null) {
                      await NotificationService().cancelNotification(event.notificationId!);
                    }
                  }
                },
                itemBuilder: (_) => [
                  const PopupMenuItem(value: 'complete', child: Text('Tamamlandı')),
                  const PopupMenuItem(value: 'delete', child: Text('Sil', style: TextStyle(color: Colors.red))),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  // ─── HEALTH TRACKING SECTION ──────────────────────────────────
  Widget _buildHealthTracking(Pet? selectedPet) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(24, 24, 24, 0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Sağlık Takibi',
            style: TextStyle(
              fontSize: 17,
              fontWeight: FontWeight.w700,
              color: _textMain,
            ),
          ),
          const SizedBox(height: 14),
          Row(
            children: [
              // Weight Card
              Expanded(child: _buildWeightCard(selectedPet)),
              const SizedBox(width: 14),
              // Activity Card
              Expanded(child: _buildActivityCard()),
            ],
          ),
          const SizedBox(height: 14),
          // Next Event Card

        ],
      ),
    );
  }

  Widget _buildWeightCard(Pet? selectedPet) {
    final weight = selectedPet?.weight ?? 0;

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: _surfaceLight,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: _borderLight),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.02),
            blurRadius: 8,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Container(
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(
                  color: const Color(0xFFE8F5E9),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: const Icon(Icons.monitor_weight_outlined, color: Color(0xFF4CAF50), size: 18),
              ),
              Text(
                weight > 0 ? '${weight.toStringAsFixed(1)} kg' : '--',
                style: TextStyle(
                  fontSize: 11,
                  fontWeight: FontWeight.w700,
                  color: const Color(0xFF4CAF50),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Text(
            'Ağırlık',
            style: TextStyle(fontSize: 12, fontWeight: FontWeight.w500, color: _textSub),
          ),
          const SizedBox(height: 4),
          Row(
            crossAxisAlignment: CrossAxisAlignment.baseline,
            textBaseline: TextBaseline.alphabetic,
            children: [
              Text(
                weight > 0 ? weight.toStringAsFixed(1) : '--',
                style: TextStyle(
                  fontSize: 24,
                  fontWeight: FontWeight.w800,
                  color: _textMain,
                ),
              ),
              const SizedBox(width: 2),
              Text(
                'kg',
                style: TextStyle(fontSize: 13, fontWeight: FontWeight.w500, color: _textSub),
              ),
            ],
          ),
          const SizedBox(height: 12),
          ClipRRect(
            borderRadius: BorderRadius.circular(4),
            child: LinearProgressIndicator(
              value: weight > 0 ? (weight / 50).clamp(0, 1) : 0,
              minHeight: 5,
              backgroundColor: _bgLight,
              valueColor: const AlwaysStoppedAnimation<Color>(Color(0xFF4CAF50)),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildActivityCard() {
    final activitiesAsync = ref.watch(petActivitiesProvider);

    return GestureDetector(
      onTap: () => _showActivitySheet(context),
      child: Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: _surfaceLight,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(color: _borderLight),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withOpacity(0.02),
              blurRadius: 8,
              offset: const Offset(0, 2),
            ),
          ],
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Container(
                  padding: const EdgeInsets.all(8),
                  decoration: BoxDecoration(
                    color: const Color(0xFFF3E5F5),
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: const Icon(Icons.directions_walk, color: Color(0xFF9C27B0), size: 18),
                ),
                Text(
                  'Detay →',
                  style: TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.w700,
                    color: const Color(0xFF9C27B0),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            Text(
              'Günlük Aktivite',
              style: TextStyle(fontSize: 12, fontWeight: FontWeight.w500, color: _textSub),
            ),
            const SizedBox(height: 4),
            activitiesAsync.when(
              data: (activities) {
                final today = DateTime.now();
                final todayLogs = activities.where((a) {
                  return a.date.year == today.year &&
                      a.date.month == today.month &&
                      a.date.day == today.day;
                }).toList();
                final todayMinutes = todayLogs.fold<int>(0, (sum, a) => sum + a.walkMinutes);

                return Row(
                  crossAxisAlignment: CrossAxisAlignment.baseline,
                  textBaseline: TextBaseline.alphabetic,
                  children: [
                    Text(
                      '$todayMinutes',
                      style: TextStyle(
                        fontSize: 24,
                        fontWeight: FontWeight.w800,
                        color: _textMain,
                      ),
                    ),
                    const SizedBox(width: 2),
                    Text(
                      'dk',
                      style: TextStyle(fontSize: 13, fontWeight: FontWeight.w500, color: _textSub),
                    ),
                  ],
                );
              },
              loading: () => Text('--', style: TextStyle(fontSize: 24, fontWeight: FontWeight.w800, color: _textMain)),
              error: (_, __) => Text('--', style: TextStyle(fontSize: 24, fontWeight: FontWeight.w800, color: _textMain)),
            ),
            const SizedBox(height: 12),
            ClipRRect(
              borderRadius: BorderRadius.circular(4),
              child: activitiesAsync.when(
                data: (activities) {
                  final today = DateTime.now();
                  final todayLogs = activities.where((a) {
                    return a.date.year == today.year &&
                        a.date.month == today.month &&
                        a.date.day == today.day;
                  }).toList();
                  final todayMinutes = todayLogs.fold<int>(0, (sum, a) => sum + a.walkMinutes);

                  return LinearProgressIndicator(
                    value: (todayMinutes / 60).clamp(0, 1),
                    minHeight: 5,
                    backgroundColor: _bgLight,
                    valueColor: const AlwaysStoppedAnimation<Color>(Color(0xFF9C27B0)),
                  );
                },
                loading: () => LinearProgressIndicator(
                  value: 0,
                  minHeight: 5,
                  backgroundColor: _bgLight,
                  valueColor: const AlwaysStoppedAnimation<Color>(Color(0xFF9C27B0)),
                ),
                error: (_, __) => LinearProgressIndicator(
                  value: 0,
                  minHeight: 5,
                  backgroundColor: _bgLight,
                  valueColor: const AlwaysStoppedAnimation<Color>(Color(0xFF9C27B0)),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildNextEventCard() {
    final eventsAsync = ref.watch(healthEventsByPetProvider);

    return eventsAsync.when(
      data: (events) {
        final now = DateTime.now();
        final upcoming = events
            .where((e) => !e.isCompleted && e.date.isAfter(now))
            .toList();
        upcoming.sort((a, b) => a.date.compareTo(b.date));
        if (upcoming.isEmpty) return const SizedBox.shrink();

        final nextEvent = upcoming.first;
        final daysLeft = nextEvent.date.difference(now).inDays;
        final totalDays = 30; // Approximate for progress
        final progress = ((totalDays - daysLeft) / totalDays).clamp(0.0, 1.0);

        return Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: _surfaceLight,
            borderRadius: BorderRadius.circular(20),
            border: Border.all(color: _borderLight),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withOpacity(0.02),
                blurRadius: 8,
                offset: const Offset(0, 2),
              ),
            ],
          ),
          child: Row(
            children: [
              Container(
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: const Color(0xFFFFEBEE),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: const Icon(Icons.medical_services, color: Color(0xFFE53935), size: 20),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      nextEvent.title,
                      style: TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w700,
                        color: _textMain,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      daysLeft > 0 ? '$daysLeft gün kaldı' : 'Bugün!',
                      style: TextStyle(fontSize: 12, color: _textSub),
                    ),
                  ],
                ),
              ),
              SizedBox(
                width: 42,
                height: 42,
                child: Stack(
                  alignment: Alignment.center,
                  children: [
                    CircularProgressIndicator(
                      value: progress,
                      strokeWidth: 3,
                      backgroundColor: _bgLight,
                      valueColor: const AlwaysStoppedAnimation<Color>(Color(0xFFE53935)),
                    ),
                    Text(
                      '${(progress * 100).toInt()}%',
                      style: TextStyle(
                        fontSize: 10,
                        fontWeight: FontWeight.w700,
                        color: _textMain,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        );
      },
      loading: () => const SizedBox.shrink(),
      error: (_, __) => const SizedBox.shrink(),
    );
  }

  // ─── ACTIVITY DETAIL SHEET ────────────────────────────────────
  void _showActivitySheet(BuildContext context) {
    final selectedPetId = ref.read(selectedPetIdProvider);
    if (selectedPetId == null) return;

    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.transparent,
      isScrollControlled: true,
      builder: (ctx) {
        return _ActivityDetailSheet(
          petId: selectedPetId,
        );
      },
    );
  }
}

// ─── ACTIVITY DETAIL SHEET WIDGET ─────────────────────────────
class _ActivityDetailSheet extends ConsumerStatefulWidget {
  final String petId;

  const _ActivityDetailSheet({required this.petId});

  @override
  ConsumerState<_ActivityDetailSheet> createState() => _ActivityDetailSheetState();
}

class _ActivityDetailSheetState extends ConsumerState<_ActivityDetailSheet> {
  final _minutesController = TextEditingController();
  final _notesController = TextEditingController();
  bool _isLoading = false;

  static const Color _primaryOrange = Color(0xFFF48C25);
  static const Color _bgLight = Color(0xFFF8F7F5);
  static const Color _surfaceLight = Color(0xFFFFFFFF);
  static const Color _textMain = Color(0xFF1C140D);
  static const Color _textSub = Color(0xFF9C7349);
  static const Color _borderLight = Color(0xFFF4EDE7);
  static const Color _purple = Color(0xFF9C27B0);

  @override
  void dispose() {
    _minutesController.dispose();
    _notesController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final activitiesAsync = ref.watch(petActivitiesProvider);

    return Container(
      constraints: BoxConstraints(
        maxHeight: MediaQuery.of(context).size.height * 0.75,
      ),
      decoration: const BoxDecoration(
        color: _surfaceLight,
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(24, 12, 24, 32),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Handle
            Center(
              child: Container(
                width: 40,
                height: 4,
                decoration: BoxDecoration(
                  color: _borderLight,
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
            ),
            const SizedBox(height: 20),
            Row(
              children: [
                Icon(Icons.directions_walk, color: _purple, size: 22),
                const SizedBox(width: 10),
                Text(
                  'Günlük Aktivite',
                  style: TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.w700,
                    color: _textMain,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 20),

            // Chart
            Text(
              'Son 7 Gün',
              style: TextStyle(fontSize: 14, fontWeight: FontWeight.w600, color: _textMain),
            ),
            const SizedBox(height: 12),
            SizedBox(
              height: 180,
              child: activitiesAsync.when(
                data: (activities) => _buildChart(activities),
                loading: () => const Center(child: CircularProgressIndicator(color: _purple)),
                error: (e, _) => Center(child: Text('Hata: $e')),
              ),
            ),
            const SizedBox(height: 24),

            // Add activity form
            Text(
              'Bugün Aktivite Ekle',
              style: TextStyle(fontSize: 14, fontWeight: FontWeight.w600, color: _textMain),
            ),
            const SizedBox(height: 12),
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: _bgLight,
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: _borderLight),
              ),
              child: Column(
                children: [
                  TextField(
                    controller: _minutesController,
                    keyboardType: TextInputType.number,
                    decoration: InputDecoration(
                      labelText: 'Yürüyüş Süresi (dakika)',
                      labelStyle: TextStyle(color: _textSub, fontSize: 13),
                      prefixIcon: Icon(Icons.timer_outlined, color: _purple, size: 20),
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(12),
                        borderSide: BorderSide(color: _borderLight),
                      ),
                      enabledBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(12),
                        borderSide: BorderSide(color: _borderLight),
                      ),
                      focusedBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(12),
                        borderSide: BorderSide(color: _purple),
                      ),
                      filled: true,
                      fillColor: _surfaceLight,
                      contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                    ),
                  ),
                  const SizedBox(height: 10),
                  TextField(
                    controller: _notesController,
                    decoration: InputDecoration(
                      labelText: 'Not (İsteğe bağlı)',
                      labelStyle: TextStyle(color: _textSub, fontSize: 13),
                      prefixIcon: Icon(Icons.note_outlined, color: _purple, size: 20),
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(12),
                        borderSide: BorderSide(color: _borderLight),
                      ),
                      enabledBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(12),
                        borderSide: BorderSide(color: _borderLight),
                      ),
                      focusedBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(12),
                        borderSide: BorderSide(color: _purple),
                      ),
                      filled: true,
                      fillColor: _surfaceLight,
                      contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                    ),
                  ),
                  const SizedBox(height: 14),
                  SizedBox(
                    width: double.infinity,
                    height: 46,
                    child: ElevatedButton(
                      onPressed: _isLoading ? null : _saveActivity,
                      style: ElevatedButton.styleFrom(
                        backgroundColor: _purple,
                        foregroundColor: Colors.white,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                        elevation: 0,
                      ),
                      child: _isLoading
                          ? const SizedBox(
                              height: 20,
                              width: 20,
                              child: CircularProgressIndicator(
                                color: Colors.white,
                                strokeWidth: 2,
                              ),
                            )
                          : const Text(
                              'Kaydet',
                              style: TextStyle(fontWeight: FontWeight.w700, fontSize: 14),
                            ),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildChart(List<ActivityLog> activities) {
    final now = DateTime.now();
    final List<double> dailyMinutes = List.filled(7, 0);
    final List<String> dayLabels = [];

    for (int i = 6; i >= 0; i--) {
      final day = now.subtract(Duration(days: i));
      dayLabels.add(DateFormat('E').format(day));
      final dayActivities = activities.where((a) {
        return a.date.year == day.year &&
            a.date.month == day.month &&
            a.date.day == day.day;
      });
      dailyMinutes[6 - i] = dayActivities.fold<double>(0, (sum, a) => sum + a.walkMinutes);
    }

    final maxY = dailyMinutes.reduce((a, b) => a > b ? a : b);
    final roundedMaxY = maxY > 0 ? (maxY * 1.3).ceilToDouble() : 60.0;

    return BarChart(
      BarChartData(
        alignment: BarChartAlignment.spaceAround,
        maxY: roundedMaxY,
        barTouchData: BarTouchData(
          touchTooltipData: BarTouchTooltipData(
            tooltipPadding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
            tooltipMargin: 4,
            getTooltipItem: (group, groupIndex, rod, rodIndex) {
              return BarTooltipItem(
                '${rod.toY.toInt()} dk',
                const TextStyle(
                  color: Colors.white,
                  fontWeight: FontWeight.w600,
                  fontSize: 12,
                ),
              );
            },
          ),
        ),
        titlesData: FlTitlesData(
          show: true,
          bottomTitles: AxisTitles(
            sideTitles: SideTitles(
              showTitles: true,
              getTitlesWidget: (value, meta) {
                final index = value.toInt();
                if (index >= 0 && index < dayLabels.length) {
                  return Padding(
                    padding: const EdgeInsets.only(top: 6),
                    child: Text(
                      dayLabels[index],
                      style: TextStyle(color: _textSub, fontSize: 11, fontWeight: FontWeight.w500),
                    ),
                  );
                }
                return const SizedBox.shrink();
              },
              reservedSize: 28,
            ),
          ),
          leftTitles: AxisTitles(
            sideTitles: SideTitles(
              showTitles: true,
              getTitlesWidget: (value, meta) {
                return Text(
                  '${value.toInt()}',
                  style: TextStyle(color: _textSub, fontSize: 10),
                );
              },
              reservedSize: 30,
            ),
          ),
          topTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
          rightTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
        ),
        gridData: FlGridData(
          show: true,
          drawVerticalLine: false,
          horizontalInterval: roundedMaxY / 4,
          getDrawingHorizontalLine: (value) {
            return FlLine(
              color: _borderLight,
              strokeWidth: 1,
            );
          },
        ),
        borderData: FlBorderData(show: false),
        barGroups: List.generate(7, (index) {
          return BarChartGroupData(
            x: index,
            barRods: [
              BarChartRodData(
                toY: dailyMinutes[index],
                width: 20,
                color: _purple.withOpacity(index == 6 ? 1.0 : 0.5),
                borderRadius: const BorderRadius.vertical(top: Radius.circular(6)),
              ),
            ],
          );
        }),
      ),
    );
  }

  Future<void> _saveActivity() async {
    final minutesText = _minutesController.text.trim();
    if (minutesText.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Lütfen yürüyüş süresini girin')),
      );
      return;
    }

    final minutes = int.tryParse(minutesText);
    if (minutes == null || minutes <= 0) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Geçerli bir süre girin')),
      );
      return;
    }

    setState(() => _isLoading = true);

    final user = FirebaseAuth.instance.currentUser;
    if (user == null) return;

    final log = ActivityLog(
      id: const Uuid().v4(),
      userId: user.uid,
      petId: widget.petId,
      date: DateTime.now(),
      walkMinutes: minutes,
      notes: _notesController.text.isEmpty ? null : _notesController.text,
    );

    await ref.read(activityRepositoryProvider).addActivity(widget.petId, log);

    if (mounted) {
      setState(() => _isLoading = false);
      _minutesController.clear();
      _notesController.clear();
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Aktivite kaydedildi!')),
      );
    }
  }
}
