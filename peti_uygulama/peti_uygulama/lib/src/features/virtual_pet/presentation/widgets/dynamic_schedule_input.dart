import 'package:flutter/material.dart';

/// Widget for dynamic schedule time inputs
/// Creates N time input fields based on selected frequency (1-5)
class DynamicScheduleInput extends StatefulWidget {
  final String label;
  final int frequency;
  final Function(List<TimeOfDay>) onTimesChanged;
  final List<TimeOfDay>? initialTimes;

  const DynamicScheduleInput({
    super.key,
    required this.label,
    required this.frequency,
    required this.onTimesChanged,
    this.initialTimes,
  });

  @override
  State<DynamicScheduleInput> createState() => _DynamicScheduleInputState();
}

class _DynamicScheduleInputState extends State<DynamicScheduleInput> {
  late List<TimeOfDay?> _times;

  @override
  void initState() {
    super.initState();
    _times = List.generate(
      widget.frequency,
      (index) => widget.initialTimes != null && index < widget.initialTimes!.length
          ? widget.initialTimes![index]
          : null,
    );
  }

  @override
  void didUpdateWidget(DynamicScheduleInput oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.frequency != widget.frequency) {
      // Frequency changed, resize list
      if (widget.frequency > _times.length) {
        // Add more slots
        _times.addAll(List.generate(widget.frequency - _times.length, (_) => null));
      } else {
        // Remove excess slots
        _times = _times.sublist(0, widget.frequency);
      }
      setState(() {});
    }
  }

  Future<void> _pickTime(int index) async {
    final picked = await showTimePicker(
      context: context,
      initialTime: _times[index] ?? TimeOfDay.now(),
      builder: (context, child) {
        return MediaQuery(
          data: MediaQuery.of(context).copyWith(alwaysUse24HourFormat: true),
          child: child!,
        );
      },
    );
    
    if (picked != null) {
      setState(() {
        _times[index] = picked;
      });
      
      // Notify parent if all times are set
      if (_times.every((t) => t != null)) {
        widget.onTimesChanged(_times.cast<TimeOfDay>());
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          widget.label,
          style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w600),
        ),
        const SizedBox(height: 8),
        ...List.generate(widget.frequency, (index) {
          return Padding(
            padding: const EdgeInsets.only(bottom: 8),
            child: InkWell(
              onTap: () => _pickTime(index),
              borderRadius: BorderRadius.circular(8),
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                decoration: BoxDecoration(
                  border: Border.all(color: Colors.grey.shade300),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Row(
                  children: [
                    Icon(Icons.access_time, color: Colors.grey.shade600),
                    const SizedBox(width: 12),
                    Text(
                      _times[index] != null
                          ? '${_times[index]!.hour.toString().padLeft(2, '0')}:${_times[index]!.minute.toString().padLeft(2, '0')}'
                          : '${index + 1}. Saat Seç',
                      style: TextStyle(
                        fontSize: 16,
                        color: _times[index] != null ? Colors.black87 : Colors.grey.shade600,
                      ),
                    ),
                    const Spacer(),
                    if (_times[index] != null)
                      IconButton(
                        icon: const Icon(Icons.clear, size: 20),
                        onPressed: () {
                          setState(() {
                            _times[index] = null;
                          });
                        },
                      ),
                  ],
                ),
              ),
            ),
          );
        }),
      ],
    );
  }
}
