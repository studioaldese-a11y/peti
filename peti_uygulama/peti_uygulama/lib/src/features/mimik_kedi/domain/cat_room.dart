// Mimik Kedi room system — defines all room types and their configurations.

import 'package:flutter/material.dart';

/// All available rooms the cat can visit
enum CatRoom {
  livingRoom,
  kitchen,
  bedroom,
  bathroom;

  String get displayName {
    switch (this) {
      case CatRoom.livingRoom:
        return 'Oturma Odası';
      case CatRoom.kitchen:
        return 'Mutfak';
      case CatRoom.bedroom:
        return 'Yatak Odası';
      case CatRoom.bathroom:
        return 'Banyo';
    }
  }

  IconData get icon {
    switch (this) {
      case CatRoom.livingRoom:
        return Icons.weekend_rounded;
      case CatRoom.kitchen:
        return Icons.restaurant_rounded;
      case CatRoom.bedroom:
        return Icons.bedtime_rounded;
      case CatRoom.bathroom:
        return Icons.shower_rounded;
    }
  }

  /// Background gradient colors for the room
  List<Color> get backgroundColors {
    switch (this) {
      case CatRoom.livingRoom:
        return const [Color(0xFFFFF3E0), Color(0xFFFFE0B2)];
      case CatRoom.kitchen:
        return const [Color(0xFFE8F5E9), Color(0xFFC8E6C9)];
      case CatRoom.bedroom:
        return const [Color(0xFFE8EAF6), Color(0xFFC5CAE9)];
      case CatRoom.bathroom:
        return const [Color(0xFFE0F7FA), Color(0xFFB2EBF2)];
    }
  }

  /// Accent color for UI elements in this room
  Color get accentColor {
    switch (this) {
      case CatRoom.livingRoom:
        return const Color(0xFFFF9800);
      case CatRoom.kitchen:
        return const Color(0xFF4CAF50);
      case CatRoom.bedroom:
        return const Color(0xFF5C6BC0);
      case CatRoom.bathroom:
        return const Color(0xFF00ACC1);
    }
  }

  /// Mood modifier per decay tick (positive = recovery, negative = drain)
  double get moodModifier {
    switch (this) {
      case CatRoom.livingRoom:
        return 0.0; // neutral
      case CatRoom.kitchen:
        return 0.001; // slight positive (food vibes)
      case CatRoom.bedroom:
        return 0.003; // recovery while resting
      case CatRoom.bathroom:
        return -0.001; // slight unease
    }
  }

  /// Breathing speed multiplier (lower = slower, calmer)
  double get breathMultiplier {
    switch (this) {
      case CatRoom.livingRoom:
        return 1.0;
      case CatRoom.kitchen:
        return 1.1; // slightly excited
      case CatRoom.bedroom:
        return 0.6; // calm, slow breathing
      case CatRoom.bathroom:
        return 1.3; // alert, faster breathing
    }
  }

  /// Seconds of inactivity before the cat gets bored
  int get boredomDelay {
    switch (this) {
      case CatRoom.livingRoom:
        return 10;
      case CatRoom.kitchen:
        return 12;
      case CatRoom.bedroom:
        return 6; // gets sleepy faster
      case CatRoom.bathroom:
        return 15; // too alert to get bored quickly
    }
  }

  /// Seconds of inactivity before the cat falls asleep
  int get sleepDelay {
    switch (this) {
      case CatRoom.livingRoom:
        return 30;
      case CatRoom.kitchen:
        return 35;
      case CatRoom.bedroom:
        return 15; // falls asleep much faster
      case CatRoom.bathroom:
        return 45; // resists sleep
    }
  }

  /// Whether the cat shivers in this room (ear twitch, alert posture)
  bool get hasShiverEffect => this == CatRoom.bathroom;
}
