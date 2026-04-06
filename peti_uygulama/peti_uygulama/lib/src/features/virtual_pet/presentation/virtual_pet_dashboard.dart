import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import 'package:firebase_auth/firebase_auth.dart';
import '../domain/pet.dart';
import 'package:peti_uygulama/src/features/virtual_pet/domain/pet_enums.dart';
import '../domain/pet_schedule.dart';
import '../data/pet_repository.dart';
import 'widgets/stat_progress_bar.dart';

class VirtualPetDashboard extends ConsumerStatefulWidget {
  final String petId;

  const VirtualPetDashboard({super.key, required this.petId});

  @override
  ConsumerState<VirtualPetDashboard> createState() => _VirtualPetDashboardState();
}

class _VirtualPetDashboardState extends ConsumerState<VirtualPetDashboard> {
  Pet? _currentPet;
  bool _isLoading = false;

  @override
  void initState() {
    super.initState();
    _loadPet();
  }

  Future<void> _loadPet() async {
    final user = FirebaseAuth.instance.currentUser;
    if (user == null) return;

    final pet = await ref.read(petRepositoryProvider).getPet(user.uid, widget.petId);
    if (pet != null && mounted) {
      setState(() {
        // Calculate updated stats based on time passed
        _currentPet = pet.calculateUpdatedStats();
      });
    }
  }

  Future<void> _handleFeed() async {
    if (_currentPet == null || _isLoading) return;

    setState(() => _isLoading = true);

    try {
      final user = FirebaseAuth.instance.currentUser;
      if (user == null) return;

      final updatedPet = _currentPet!.afterFeeding();
      await ref.read(petRepositoryProvider).updatePetStats(
            user.uid,
            widget.petId,
            updatedPet.happiness,
            updatedPet.hunger,
            updatedPet.energy,
          );

      setState(() {
        _currentPet = updatedPet;
      });

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('${_currentPet!.name} beslendi! 🍖')),
        );
      }
    } finally {
      setState(() => _isLoading = false);
    }
  }

  Future<void> _handleWalk() async {
    if (_currentPet == null || _isLoading) return;
    if (_currentPet!.type != PetType.dog) return;

    setState(() => _isLoading = true);

    try {
      final user = FirebaseAuth.instance.currentUser;
      if (user == null) return;

      final updatedPet = _currentPet!.afterWalk();
      await ref.read(petRepositoryProvider).updatePetStats(
            user.uid,
            widget.petId,
            updatedPet.happiness,
            updatedPet.hunger,
            updatedPet.energy,
          );

      setState(() {
        _currentPet = updatedPet;
      });

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('${_currentPet!.name} ile yürüyüş yaptın! 🦴')),
        );
      }
    } finally {
      setState(() => _isLoading = false);
    }
  }

  Future<void> _handlePlay() async {
    if (_currentPet == null || _isLoading) return;

    setState(() => _isLoading = true);

    try {
      final user = FirebaseAuth.instance.currentUser;
      if (user == null) return;

      final updatedPet = _currentPet!.afterPlay();
      await ref.read(petRepositoryProvider).updatePetStats(
            user.uid,
            widget.petId,
            updatedPet.happiness,
            updatedPet.hunger,
            updatedPet.energy,
          );

      setState(() {
        _currentPet = updatedPet;
      });

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('${_currentPet!.name} ile oynadın! 🎾')),
        );
      }
    } finally {
      setState(() => _isLoading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_currentPet == null) {
      return Scaffold(
        appBar: AppBar(title: const Text('Pet Dashboard')),
        body: const Center(child: CircularProgressIndicator()),
      );
    }

    final pet = _currentPet!;
    final now = DateTime.now();

    return Scaffold(
      appBar: AppBar(
        title: Text(pet.name),
        actions: [
          IconButton(
            icon: const Icon(Icons.settings),
            onPressed: () {
              // Navigate to pet settings/edit
            },
          ),
        ],
      ),
      body: RefreshIndicator(
        onRefresh: _loadPet,
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            // Pet Avatar Section
            Center(
              child: Column(
                children: [
                  CircleAvatar(
                    radius: 60,
                    backgroundColor: Colors.grey.shade200,
                    child: Text(
                      pet.type.emoji,
                      style: const TextStyle(fontSize: 80),
                    ),
                  ),
                  const SizedBox(height: 12),
                  Text(
                    pet.name,
                    style: const TextStyle(
                      fontSize: 28,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  if (pet.breed != null)
                    Text(
                      pet.breed!,
                      style: TextStyle(
                        fontSize: 16,
                        color: Colors.grey.shade600,
                      ),
                    ),
                ],
              ),
            ),
            const SizedBox(height: 32),

            // Stats Section
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: Colors.grey.shade50,
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: Colors.grey.shade200),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'İstatistikler',
                    style: TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(height: 12),
                  StatProgressBar(
                    label: 'Mutluluk',
                    emoji: '😊',
                    value: pet.happiness,
                    color: StatColors.happiness(pet.happiness),
                  ),
                  StatProgressBar(
                    label: 'Açlık',
                    emoji: '🍖',
                    value: pet.hunger,
                    color: StatColors.hunger(pet.hunger),
                  ),
                  StatProgressBar(
                    label: 'Enerji',
                    emoji: '⚡',
                    value: pet.energy,
                    color: StatColors.energy(pet.energy),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 24),

            // Today's Schedule
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: Colors.blue.shade50,
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: Colors.blue.shade100),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'Bugünün Programı',
                    style: TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(height: 12),
                  ..._buildScheduleItems(pet, now),
                ],
              ),
            ),
            const SizedBox(height: 24),

            // Action Buttons
            Row(
              children: [
                Expanded(
                  child: ElevatedButton.icon(
                    onPressed: _isLoading ? null : _handleFeed,
                    icon: const Text('🍖', style: TextStyle(fontSize: 20)),
                    label: const Text('Besle'),
                    style: ElevatedButton.styleFrom(
                      padding: const EdgeInsets.symmetric(vertical: 16),
                      backgroundColor: Colors.orange,
                      foregroundColor: Colors.white,
                    ),
                  ),
                ),
                if (pet.type == PetType.dog) ...[
                  const SizedBox(width: 12),
                  Expanded(
                    child: ElevatedButton.icon(
                      onPressed: _isLoading ? null : _handleWalk,
                      icon: const Text('🦴', style: TextStyle(fontSize: 20)),
                      label: const Text('Yürüyüş'),
                      style: ElevatedButton.styleFrom(
                        padding: const EdgeInsets.symmetric(vertical: 16),
                        backgroundColor: Colors.blue,
                        foregroundColor: Colors.white,
                      ),
                    ),
                  ),
                ],
              ],
            ),
            const SizedBox(height: 12),
            SizedBox(
              width: double.infinity,
              child: ElevatedButton.icon(
                onPressed: _isLoading ? null : _handlePlay,
                icon: const Text('🎾', style: TextStyle(fontSize: 20)),
                label: const Text('Oyna'),
                style: ElevatedButton.styleFrom(
                  padding: const EdgeInsets.symmetric(vertical: 16),
                  backgroundColor: Colors.green,
                  foregroundColor: Colors.white,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  List<Widget> _buildScheduleItems(Pet pet, DateTime now) {
    final schedules = <Widget>[];

    // Feeding schedules
    for (final schedule in pet.feedingSchedules) {
      schedules.add(_buildScheduleItem(
        schedule,
        'Yemek',
        '🍖',
        now,
      ));
    }

    // Walk schedules (dog only)
    if (pet.type == PetType.dog) {
      for (final schedule in pet.walkSchedules) {
        schedules.add(_buildScheduleItem(
          schedule,
          'Yürüyüş',
          '🦴',
          now,
        ));
      }
    }

    // Play schedules
    for (final schedule in pet.playSchedules) {
      schedules.add(_buildScheduleItem(
        schedule,
        'Oyun',
        '🎾',
        now,
      ));
    }

    // Sort by time
    schedules.sort((a, b) {
      // This is a simplified sort, in production you'd extract time from schedule
      return 0;
    });

    return schedules;
  }

  Widget _buildScheduleItem(
    PetSchedule schedule,
    String label,
    String emoji,
    DateTime now,
  ) {
    final scheduleTime = DateTime(
      now.year,
      now.month,
      now.day,
      schedule.time.hour,
      schedule.time.minute,
    );

    final isPast = scheduleTime.isBefore(now);
    final isUpcoming = !isPast && scheduleTime.difference(now).inMinutes <= 30;

    IconData statusIcon;
    Color statusColor;

    if (schedule.isCompletedToday) {
      statusIcon = Icons.check_circle;
      statusColor = Colors.green;
    } else if (isPast) {
      statusIcon = Icons.cancel;
      statusColor = Colors.red;
    } else if (isUpcoming) {
      statusIcon = Icons.access_time;
      statusColor = Colors.orange;
    } else {
      statusIcon = Icons.schedule;
      statusColor = Colors.grey;
    }

    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        children: [
          Icon(statusIcon, color: statusColor, size: 20),
          const SizedBox(width: 12),
          Text(
            emoji,
            style: const TextStyle(fontSize: 18),
          ),
          const SizedBox(width: 8),
          Text(
            '${schedule.time.hour.toString().padLeft(2, '0')}:${schedule.time.minute.toString().padLeft(2, '0')}',
            style: TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.w600,
              color: statusColor,
            ),
          ),
          const SizedBox(width: 8),
          Text(
            label,
            style: TextStyle(
              fontSize: 16,
              color: Colors.grey.shade700,
            ),
          ),
        ],
      ),
    );
  }
}
