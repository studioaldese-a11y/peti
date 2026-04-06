import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../domain/taxi_booking.dart';

class PetTaxiRepository {
  List<TaxiBooking> _mockBookings = [
    TaxiBooking(
      id: '1',
      driverName: 'Ahmet Yilmaz',
      driverPhone: '555-123-4567',
      vehicleModel: 'Fiat Doblo',
      vehiclePlate: '34 AB 123',
      pickupLocation: 'Kadikoy, Istanbul',
      dropoffLocation: 'Atasehir Vet Clinic',
      pickupTime: DateTime.now().add(const Duration(hours: 2)),
      price: 250.0,
      status: BookingStatus.confirmed,
    ),
    TaxiBooking(
      id: '2',
      driverName: 'Mehmet Demir',
      driverPhone: '555-987-6543',
      vehicleModel: 'Ford Tourneo',
      vehiclePlate: '34 CD 456',
      pickupLocation: 'Besiktas, Istanbul',
      dropoffLocation: 'Levent Pet Shop',
      pickupTime: DateTime.now().subtract(const Duration(days: 1)),
      price: 180.0,
      status: BookingStatus.completed,
    ),
  ];

  Future<List<TaxiBooking>> getBookings() async {
    await Future.delayed(const Duration(milliseconds: 500));
    return _mockBookings;
  }

  Future<void> createBooking(TaxiBooking booking) async {
    await Future.delayed(const Duration(seconds: 1));
    _mockBookings.insert(0, booking);
  }

  Future<void> cancelBooking(String id) async {
    await Future.delayed(const Duration(seconds: 1));
    final index = _mockBookings.indexWhere((b) => b.id == id);
    if (index != -1) {
      _mockBookings[index] = _mockBookings[index].copyWith(status: BookingStatus.cancelled);
    }
  }
}

final petTaxiRepositoryProvider = Provider<PetTaxiRepository>((ref) {
  return PetTaxiRepository();
});

final bookingsProvider = FutureProvider<List<TaxiBooking>>((ref) {
  return ref.watch(petTaxiRepositoryProvider).getBookings();
});
