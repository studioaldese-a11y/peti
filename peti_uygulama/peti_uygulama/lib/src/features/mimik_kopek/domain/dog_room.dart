// Mimik Köpek room system — 4 rooms with configs.

import 'package:flutter/material.dart';

/// Available rooms the dog can visit
enum DogRoom {
  livingRoom,
  kitchen,
  bedroom,
  garden;

  String get displayName {
    switch (this) {
      case DogRoom.livingRoom:
        return 'Oturma Odası';
      case DogRoom.kitchen:
        return 'Mutfak';
      case DogRoom.bedroom:
        return 'Yatak Odası';
      case DogRoom.garden:
        return 'Bahçe';
    }
  }

  IconData get icon {
    switch (this) {
      case DogRoom.livingRoom:
        return Icons.weekend_rounded;
      case DogRoom.kitchen:
        return Icons.restaurant_rounded;
      case DogRoom.bedroom:
        return Icons.bedtime_rounded;
      case DogRoom.garden:
        return Icons.park_rounded;
    }
  }

  List<Color> get backgroundColors {
    switch (this) {
      case DogRoom.livingRoom:
        return const [Color(0xFFFFF3E0), Color(0xFFFFE0B2)];
      case DogRoom.kitchen:
        return const [Color(0xFFE8F5E9), Color(0xFFC8E6C9)];
      case DogRoom.bedroom:
        return const [Color(0xFFE8EAF6), Color(0xFFC5CAE9)];
      case DogRoom.garden:
        return const [Color(0xFFF1F8E9), Color(0xFFDCEDC8)];
    }
  }

  Color get accentColor {
    switch (this) {
      case DogRoom.livingRoom:
        return const Color(0xFFFF9800);
      case DogRoom.kitchen:
        return const Color(0xFF4CAF50);
      case DogRoom.bedroom:
        return const Color(0xFF5C6BC0);
      case DogRoom.garden:
        return const Color(0xFF8BC34A);
    }
  }

  /// Which need is boosted in this room
  String get boostDescription {
    switch (this) {
      case DogRoom.livingRoom:
        return 'Mutluluk +';
      case DogRoom.kitchen:
        return 'Açlık giderme +';
      case DogRoom.bedroom:
        return 'Enerji +';
      case DogRoom.garden:
        return 'Temizlik & Mutluluk +';
    }
  }

  int get boredomDelaySec {
    switch (this) {
      case DogRoom.livingRoom:
        return 12;
      case DogRoom.kitchen:
        return 15;
      case DogRoom.bedroom:
        return 6;
      case DogRoom.garden:
        return 20;
    }
  }

  int get sleepDelaySec {
    switch (this) {
      case DogRoom.livingRoom:
        return 30;
      case DogRoom.kitchen:
        return 40;
      case DogRoom.bedroom:
        return 15;
      case DogRoom.garden:
        return 50;
    }
  }
}
