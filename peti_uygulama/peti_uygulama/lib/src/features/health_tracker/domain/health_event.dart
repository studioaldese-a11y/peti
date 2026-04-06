enum HealthEventType { medication, vaccination, vetVisit, grooming, other }

enum RepeatType { none, daily, weekly, monthly }

class HealthEvent {
  final String id;
  final String userId;
  final String petId;
  final String title;
  final String? notes;
  final DateTime date;
  final HealthEventType type;
  final RepeatType repeatType;
  final bool isCompleted;
  final bool isFavorite;
  final int? notificationId;
  final String? petName;
  final String? categoryLabel;

  const HealthEvent({
    required this.id,
    required this.userId,
    required this.petId,
    required this.title,
    this.notes,
    required this.date,
    required this.type,
    this.repeatType = RepeatType.none,
    this.isCompleted = false,
    this.isFavorite = false,
    this.notificationId,
    this.petName,
    this.categoryLabel,
  });

  HealthEvent copyWith({
    String? id,
    String? userId,
    String? petId,
    String? title,
    String? notes,
    DateTime? date,
    HealthEventType? type,
    RepeatType? repeatType,
    bool? isCompleted,
    bool? isFavorite,
    int? notificationId,
    String? petName,
    String? categoryLabel,
  }) {
    return HealthEvent(
      id: id ?? this.id,
      userId: userId ?? this.userId,
      petId: petId ?? this.petId,
      title: title ?? this.title,
      notes: notes ?? this.notes,
      date: date ?? this.date,
      type: type ?? this.type,
      repeatType: repeatType ?? this.repeatType,
      isCompleted: isCompleted ?? this.isCompleted,
      isFavorite: isFavorite ?? this.isFavorite,
      notificationId: notificationId ?? this.notificationId,
      petName: petName ?? this.petName,
      categoryLabel: categoryLabel ?? this.categoryLabel,
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'userId': userId,
      'petId': petId,
      'title': title,
      'notes': notes,
      'date': date.toUtc().toIso8601String(),
      'type': type.name,
      'repeatType': repeatType.name,
      'isCompleted': isCompleted,
      'isFavorite': isFavorite,
      'notificationId': notificationId,
      'petName': petName,
      'categoryLabel': categoryLabel,
      'pushReminderSent': false,
    };
  }

  factory HealthEvent.fromMap(Map<String, dynamic> map) {
    return HealthEvent(
      id: map['id'] ?? '',
      userId: map['userId'] ?? '',
      petId: map['petId'] ?? '',
      title: map['title'] ?? '',
      notes: map['notes'],
      date: DateTime.parse(map['date']),
      type: HealthEventType.values.firstWhere(
        (e) => e.name == map['type'],
        orElse: () => HealthEventType.medication,
      ),
      repeatType: RepeatType.values.firstWhere(
        (e) => e.name == (map['repeatType'] ?? 'none'),
        orElse: () => RepeatType.none,
      ),
      isCompleted: map['isCompleted'] ?? false,
      isFavorite: map['isFavorite'] ?? false,
      notificationId: map['notificationId'],
      petName: map['petName'],
      categoryLabel: map['categoryLabel'],
    );
  }
}
