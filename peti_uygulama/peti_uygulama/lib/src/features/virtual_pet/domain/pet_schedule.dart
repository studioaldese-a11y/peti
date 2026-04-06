import 'package:flutter/material.dart';

class PetSchedule {
  final String id;
  final TimeOfDay time;
  final int notificationId;
  final bool isCompletedToday;
  final DateTime? lastCompletedDate;

  const PetSchedule({
    required this.id,
    required this.time,
    required this.notificationId,
    this.isCompletedToday = false,
    this.lastCompletedDate,
  });

  PetSchedule copyWith({
    String? id,
    TimeOfDay? time,
    int? notificationId,
    bool? isCompletedToday,
    DateTime? lastCompletedDate,
  }) {
    return PetSchedule(
      id: id ?? this.id,
      time: time ?? this.time,
      notificationId: notificationId ?? this.notificationId,
      isCompletedToday: isCompletedToday ?? this.isCompletedToday,
      lastCompletedDate: lastCompletedDate ?? this.lastCompletedDate,
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'time': '${time.hour}:${time.minute}',
      'notificationId': notificationId,
      'isCompletedToday': isCompletedToday,
      'lastCompletedDate': lastCompletedDate?.toIso8601String(),
    };
  }

  factory PetSchedule.fromMap(Map<String, dynamic> map) {
    final timeParts = (map['time']?.toString() ?? '0:0').split(':');
    return PetSchedule(
      id: map['id']?.toString() ?? '',
      time: TimeOfDay(
        hour: int.parse(timeParts[0]),
        minute: int.parse(timeParts[1]),
      ),
      notificationId: map['notificationId'] ?? 0,
      isCompletedToday: map['isCompletedToday'] ?? false,
      lastCompletedDate: map['lastCompletedDate'] != null
          ? DateTime.parse(map['lastCompletedDate'].toString())
          : null,
    );
  }

  /// Check if this schedule should reset (new day)
  bool shouldReset(DateTime now) {
    if (lastCompletedDate == null) return false;
    return !_isSameDay(now, lastCompletedDate!);
  }

  bool _isSameDay(DateTime a, DateTime b) {
    return a.year == b.year && a.month == b.month && a.day == b.day;
  }
}
