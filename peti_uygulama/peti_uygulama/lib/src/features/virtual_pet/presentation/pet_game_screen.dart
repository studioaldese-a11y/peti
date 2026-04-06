import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'virtual_pet_controller.dart';
import '../domain/pet_stats.dart';

class PetGameScreen extends ConsumerWidget {
  const PetGameScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final petStats = ref.watch(virtualPetProvider);
    final controller = ref.read(virtualPetProvider.notifier);

    return Scaffold(
      appBar: AppBar(title: const Text('Play with Pet')),
      body: Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            _buildPetDisplay(petStats),
            const SizedBox(height: 20),
            Text(
              petStats.status,
              style: const TextStyle(fontSize: 24, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 40),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 32.0),
              child: Column(
                children: [
                  _buildStatusBar('Hunger', petStats.hunger, Colors.orange),
                  const SizedBox(height: 8),
                  _buildStatusBar('Happiness', petStats.happiness, Colors.pink),
                  const SizedBox(height: 8),
                  _buildStatusBar('Energy', petStats.energy, Colors.blue),
                ],
              ),
            ),
            const SizedBox(height: 40),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceEvenly,
              children: [
                _buildActionButton(
                  context,
                  icon: Icons.fastfood,
                  label: 'Feed',
                  onPressed: () => controller.feed(),
                  color: Colors.orange,
                ),
                _buildActionButton(
                  context,
                  icon: Icons.sports_baseball,
                  label: 'Play',
                  onPressed: () => controller.play(),
                  color: Colors.pink,
                ),
                _buildActionButton(
                  context,
                  icon: Icons.bedtime,
                  label: 'Sleep',
                  onPressed: () => controller.sleep(),
                  color: Colors.blue,
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildPetDisplay(PetStats stats) {
    IconData petIcon;
    Color petColor;

    if (stats.hunger < 30) {
      petIcon = Icons.sentiment_dissatisfied;
      petColor = Colors.orange;
    } else if (stats.energy < 30) {
      petIcon = Icons.hotel;
      petColor = Colors.blueGrey;
    } else if (stats.happiness < 30) {
      petIcon = Icons.sentiment_very_dissatisfied;
      petColor = Colors.grey;
    } else {
      petIcon = Icons.pets;
      petColor = Colors.brown;
    }

    if (stats.status.contains('Eating')) {
       petIcon = Icons.restaurant;
    } else if (stats.status.contains('Playing')) {
       petIcon = Icons.sports_soccer;
    }

    return AnimatedContainer(
      duration: const Duration(milliseconds: 500),
      height: 200,
      width: 200,
      decoration: BoxDecoration(
        color: petColor.withOpacity(0.2),
        shape: BoxShape.circle,
        border: Border.all(color: petColor, width: 4),
      ),
      child: Icon(
        petIcon,
        size: 100,
        color: petColor,
      ),
    );
  }

  Widget _buildStatusBar(String label, int value, Color color) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text('$label: $value%'),
        const SizedBox(height: 4),
        LinearProgressIndicator(
          value: value / 100,
          backgroundColor: Colors.grey[300],
          valueColor: AlwaysStoppedAnimation<Color>(color),
          minHeight: 10,
          borderRadius: BorderRadius.circular(5),
        ),
      ],
    );
  }

  Widget _buildActionButton(BuildContext context, {required IconData icon, required String label, required VoidCallback onPressed, required Color color}) {
    return Column(
      children: [
        FloatingActionButton(
          heroTag: label,
          onPressed: onPressed,
          backgroundColor: color,
          child: Icon(icon, color: Colors.white),
        ),
        const SizedBox(height: 8),
        Text(label, style: const TextStyle(fontWeight: FontWeight.bold)),
      ],
    );
  }
}
