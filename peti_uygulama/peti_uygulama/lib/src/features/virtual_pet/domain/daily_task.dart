/// Daily task system for user engagement and coin earning

enum TaskType {
  feedPet,
  petPet,
  playWithPet,
  talkToPet,
  customizePet,
  visitShop;

  String get displayName {
    switch (this) {
      case TaskType.feedPet:
        return 'Kedini Besle';
      case TaskType.petPet:
        return 'Kedini Okşa';
      case TaskType.playWithPet:
        return 'Kedini Oynat';
      case TaskType.talkToPet:
        return 'Kedini Konuştur';
      case TaskType.customizePet:
        return 'Kedini Özelleştir';
      case TaskType.visitShop:
        return 'Mağazayı Ziyaret Et';
    }
  }

  String get emoji {
    switch (this) {
      case TaskType.feedPet:
        return '🍖';
      case TaskType.petPet:
        return '👋';
      case TaskType.playWithPet:
        return '🎾';
      case TaskType.talkToPet:
        return '🎤';
      case TaskType.customizePet:
        return '👕';
      case TaskType.visitShop:
        return '🛍️';
    }
  }

  String get description {
    switch (this) {
      case TaskType.feedPet:
        return 'Kedini 3 kez besle';
      case TaskType.petPet:
        return 'Kedini 5 kez okşa';
      case TaskType.playWithPet:
        return 'Kedi ile oyna';
      case TaskType.talkToPet:
        return 'Kedi ile konuş';
      case TaskType.customizePet:
        return 'Kedinin görünümünü değiştir';
      case TaskType.visitShop:
        return 'Kıyafet mağazasını ziyaret et';
    }
  }

  int get targetCount {
    switch (this) {
      case TaskType.feedPet:
        return 3;
      case TaskType.petPet:
        return 5;
      case TaskType.playWithPet:
        return 1;
      case TaskType.talkToPet:
        return 1;
      case TaskType.customizePet:
        return 1;
      case TaskType.visitShop:
        return 1;
    }
  }

  int get coinReward {
    switch (this) {
      case TaskType.feedPet:
        return 50;
      case TaskType.petPet:
        return 75;
      case TaskType.playWithPet:
        return 40;
      case TaskType.talkToPet:
        return 60;
      case TaskType.customizePet:
        return 100;
      case TaskType.visitShop:
        return 30;
    }
  }
}

class DailyTask {
  final String id;
  final TaskType type;
  final int currentProgress;
  final bool isCompleted;
  final bool rewardClaimed;
  final DateTime lastResetDate;
  final DateTime? completedDate;

  const DailyTask({
    required this.id,
    required this.type,
    this.currentProgress = 0,
    this.isCompleted = false,
    this.rewardClaimed = false,
    required this.lastResetDate,
    this.completedDate,
  });

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'type': type.name,
      'currentProgress': currentProgress,
      'isCompleted': isCompleted,
      'rewardClaimed': rewardClaimed,
      'lastResetDate': lastResetDate.toIso8601String(),
      'completedDate': completedDate?.toIso8601String(),
    };
  }

  factory DailyTask.fromMap(Map<String, dynamic> map) {
    return DailyTask(
      id: map['id']?.toString() ?? '',
      type: TaskType.values.firstWhere(
        (e) => e.name == map['type']?.toString(),
        orElse: () => TaskType.feedPet,
      ),
      currentProgress: map['currentProgress'] as int? ?? 0,
      isCompleted: map['isCompleted'] as bool? ?? false,
      rewardClaimed: map['rewardClaimed'] as bool? ?? false,
      lastResetDate: DateTime.tryParse(map['lastResetDate']?.toString() ?? '') ?? DateTime.now(),
      completedDate: map['completedDate'] != null
          ? DateTime.tryParse(map['completedDate']?.toString() ?? '')
          : null,
    );
  }

  DailyTask copyWith({
    String? id,
    TaskType? type,
    int? currentProgress,
    bool? isCompleted,
    bool? rewardClaimed,
    DateTime? lastResetDate,
    DateTime? completedDate,
  }) {
    return DailyTask(
      id: id ?? this.id,
      type: type ?? this.type,
      currentProgress: currentProgress ?? this.currentProgress,
      isCompleted: isCompleted ?? this.isCompleted,
      rewardClaimed: rewardClaimed ?? this.rewardClaimed,
      lastResetDate: lastResetDate ?? this.lastResetDate,
      completedDate: completedDate ?? this.completedDate,
    );
  }

  /// Increment task progress
  DailyTask incrementProgress() {
    final newProgress = (currentProgress + 1).clamp(0, type.targetCount);
    final completed = newProgress >= type.targetCount;

    return copyWith(
      currentProgress: newProgress,
      isCompleted: completed,
      completedDate: completed ? DateTime.now() : completedDate,
    );
  }

  /// Mark reward as claimed
  DailyTask claimReward() {
    if (!isCompleted) return this;
    return copyWith(rewardClaimed: true);
  }

  /// Check if task should be reset (new day)
  bool shouldReset() {
    final now = DateTime.now();
    final lastReset = lastResetDate;
    
    // Reset if it's a new day
    return now.year != lastReset.year ||
        now.month != lastReset.month ||
        now.day != lastReset.day;
  }

  /// Reset task for new day
  DailyTask reset() {
    return DailyTask(
      id: id,
      type: type,
      currentProgress: 0,
      isCompleted: false,
      rewardClaimed: false,
      lastResetDate: DateTime.now(),
      completedDate: null,
    );
  }

  /// Get progress percentage (0.0 to 1.0)
  double get progressPercentage {
    if (type.targetCount == 0) return 1.0;
    return (currentProgress / type.targetCount).clamp(0.0, 1.0);
  }

  /// Get display text for progress
  String get progressText => '$currentProgress / ${type.targetCount}';

  /// Create initial task
  factory DailyTask.initial(TaskType type) {
    return DailyTask(
      id: '${type.name}_${DateTime.now().millisecondsSinceEpoch}',
      type: type,
      currentProgress: 0,
      isCompleted: false,
      rewardClaimed: false,
      lastResetDate: DateTime.now(),
    );
  }
}
