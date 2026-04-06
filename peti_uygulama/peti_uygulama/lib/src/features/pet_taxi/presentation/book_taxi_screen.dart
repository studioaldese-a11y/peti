import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

class BookTaxiScreen extends ConsumerStatefulWidget {
  const BookTaxiScreen({super.key});

  @override
  ConsumerState<BookTaxiScreen> createState() => _BookTaxiScreenState();
}

class _BookTaxiScreenState extends ConsumerState<BookTaxiScreen> {
  final _pickupController = TextEditingController();
  final _dropoffController = TextEditingController();
  DateTime _selectedDate = DateTime.now();
  TimeOfDay _selectedTime = TimeOfDay.now();
  bool _isLoading = false;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Book a Taxi')),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Column(
          children: [
            TextField(
              controller: _pickupController,
              decoration: const InputDecoration(
                labelText: 'Pickup Location',
                prefixIcon: Icon(Icons.my_location),
                border: OutlineInputBorder(),
              ),
            ),
            const SizedBox(height: 16),
            TextField(
              controller: _dropoffController,
              decoration: const InputDecoration(
                labelText: 'Dropoff Location',
                prefixIcon: Icon(Icons.location_on),
                border: OutlineInputBorder(),
              ),
            ),
             const SizedBox(height: 16),
             ListTile(
               title: const Text('Pickup Date'),
               subtitle: Text('${_selectedDate.year}-${_selectedDate.month}-${_selectedDate.day}'),
               trailing: const Icon(Icons.calendar_today),
               onTap: () async {
                 final picked = await showDatePicker(
                    context: context,
                    initialDate: _selectedDate,
                    firstDate: DateTime.now(),
                    lastDate: DateTime.now().add(const Duration(days: 30)),
                 );
                 if (picked != null) setState(() => _selectedDate = picked);
               },
             ),
             ListTile(
               title: const Text('Pickup Time'),
               subtitle: Text(_selectedTime.format(context)),
               trailing: const Icon(Icons.access_time),
               onTap: () async {
                 final picked = await showTimePicker(
                   context: context,
                   initialTime: _selectedTime,
                 );
                  if (picked != null) setState(() => _selectedTime = picked);
               },
             ),
             const SizedBox(height: 32),
             SizedBox(
               width: double.infinity,
               height: 50,
               child: ElevatedButton(
                 onPressed: _isLoading ? null : () async {
                   setState(() => _isLoading = true);
                   // Mock Booking Process
                   await Future.delayed(const Duration(seconds: 2));
                   if (mounted) {
                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(content: Text('Taxi Booked Successfully!')),
                      );
                      context.pop();
                      // In a real app we would invalidate the provider here to refresh list
                   }
                 },
                 child: _isLoading ? const CircularProgressIndicator() : const Text('Confirm Booking'),
               ),
             )
          ],
        ),
      ),
    );
  }
}
