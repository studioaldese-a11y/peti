import 'package:flutter/material.dart';

/// Widget to display a stat with a colored progress bar and label
class StatProgressBar extends StatelessWidget {
  final String label;
  final String emoji;
  final double value; // 0-100
  final Color color;

  const StatProgressBar({
    super.key,
    required this.label,
    required this.emoji,
    required this.value,
    required this.color,
  });

  @override
  Widget build(BuildContext context) {
    final percentage = value.clamp(0.0, 100.0);

    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Row(
                children: [
                  Text(emoji, style: const TextStyle(fontSize: 20)),
                  const SizedBox(width: 8),
                  Text(
                    label,
                    style: const TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ],
              ),
              Text(
                '${percentage.toInt()}%',
                style: TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.bold,
                  color: color,
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          ClipRRect(
            borderRadius: BorderRadius.circular(8),
            child: LinearProgressIndicator(
              value: percentage / 100,
              backgroundColor: Colors.grey.shade200,
              valueColor: AlwaysStoppedAnimation<Color>(color),
              minHeight: 12,
            ),
          ),
        ],
      ),
    );
  }
}

/// Helper to get color based on stat type and value
class StatColors {
  static Color happiness(double value) {
    if (value >= 70) return Colors.green;
    if (value >= 40) return Colors.orange;
    return Colors.red;
  }

  static Color hunger(double value) {
    // Inverse: low hunger is good
    if (value <= 30) return Colors.green;
    if (value <= 60) return Colors.orange;
    return Colors.red;
  }

  static Color energy(double value) {
    if (value >= 70) return Colors.blue;
    if (value >= 40) return Colors.orange;
    return Colors.red;
  }
}
