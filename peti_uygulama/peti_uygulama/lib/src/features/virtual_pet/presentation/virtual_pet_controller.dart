import 'dart:async';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../domain/pet_stats.dart';

class VirtualPetController extends Notifier<PetStats> {
  Timer? _decayTimer;

  @override
  PetStats build() {
    // Start decay timer when controller is initialized
    _startDecayTimer();
    ref.onDispose(() {
      _decayTimer?.cancel();
    });
    return const PetStats();
  }

  void _startDecayTimer() {
    _decayTimer = Timer.periodic(const Duration(seconds: 10), (timer) {
      _decayStats();
    });
  }

  void _decayStats() {
    int newHunger = (state.hunger - 2).clamp(0, 100);
    int newHappiness = (state.happiness - 1).clamp(0, 100);
    int newEnergy = (state.energy - 1).clamp(0, 100);
    
    state = state.copyWith(
      hunger: newHunger,
      happiness: newHappiness,
      energy: newEnergy,
      status: _determineStatus(newHunger, newHappiness, newEnergy),
    );
  }

  String _determineStatus(int hunger, int happiness, int energy) {
    if (hunger < 30) return 'Hungry';
    if (energy < 30) return 'Sleepy';
    if (happiness < 30) return 'Sad';
    return 'Happy';
  }

  void feed() {
    int newHunger = (state.hunger + 20).clamp(0, 100);
    int newEnergy = (state.energy + 5).clamp(0, 100);
    state = state.copyWith(
      hunger: newHunger,
      energy: newEnergy,
      status: 'Eating...',
    );
    Future.delayed(const Duration(seconds: 1), () {
       state = state.copyWith(status: _determineStatus(state.hunger, state.happiness, state.energy));
    });
  }

  void play() {
    if (state.energy < 20) {
      state = state.copyWith(status: 'Too tired to play');
      return;
    }
    int newHappiness = (state.happiness + 20).clamp(0, 100);
    int newEnergy = (state.energy - 15).clamp(0, 100);
    int newHunger = (state.hunger - 10).clamp(0, 100);
    state = state.copyWith(
      happiness: newHappiness,
      energy: newEnergy,
      hunger: newHunger,
      status: 'Playing!',
    );
    Future.delayed(const Duration(seconds: 1), () {
       state = state.copyWith(status: _determineStatus(state.hunger, state.happiness, state.energy));
    });
  }

  void sleep() {
    state = state.copyWith(status: 'Sleeping...');
    Future.delayed(const Duration(seconds: 3), () {
      state = state.copyWith(
        energy: 100, 
        status: 'Woke up!',
      );
      Future.delayed(const Duration(seconds: 1), () {
         state = state.copyWith(status: _determineStatus(state.hunger, state.happiness, state.energy));
      });
    });
  }
}

final virtualPetProvider = NotifierProvider<VirtualPetController, PetStats>(() {
  return VirtualPetController();
});
