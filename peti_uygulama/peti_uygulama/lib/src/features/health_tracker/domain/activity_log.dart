class ActivityLog {
  final String id;
  final String userId;
  final String petId;
  final DateTime date;
  final int walkMinutes;
  final String? notes;

  const ActivityLog({
    required this.id,
    required this.userId,
    required this.petId,
    required this.date,
    required this.walkMinutes,
    this.notes,
  });

  ActivityLog copyWith({
    String? id,
    String? userId,
    String? petId,
    DateTime? date,
    int? walkMinutes,
    String? notes,
  }) {
    return ActivityLog(
      id: id ?? this.id,
      userId: userId ?? this.userId,
      petId: petId ?? this.petId,
      date: date ?? this.date,
      walkMinutes: walkMinutes ?? this.walkMinutes,
      notes: notes ?? this.notes,
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'userId': userId,
      'petId': petId,
      'date': date.toIso8601String(),
      'walkMinutes': walkMinutes,
      'notes': notes,
    };
  }

  factory ActivityLog.fromMap(Map<String, dynamic> map) {
    return ActivityLog(
      id: map['id'] ?? '',
      userId: map['userId'] ?? '',
      petId: map['petId'] ?? '',
      date: DateTime.parse(map['date']),
      walkMinutes: (map['walkMinutes'] as num?)?.toInt() ?? 0,
      notes: map['notes'],
    );
  }
}
