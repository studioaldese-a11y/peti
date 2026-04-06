enum BookingStatus { pending, confirmed, enRoute, completed, cancelled }

class TaxiBooking {
  final String id;
  final String driverName;
  final String driverPhone;
  final String vehicleModel;
  final String vehiclePlate;
  final String pickupLocation;
  final String dropoffLocation;
  final DateTime pickupTime;
  final double price;
  final BookingStatus status;

  const TaxiBooking({
    required this.id,
    required this.driverName,
    required this.driverPhone,
    required this.vehicleModel,
    required this.vehiclePlate,
    required this.pickupLocation,
    required this.dropoffLocation,
    required this.pickupTime,
    required this.price,
    required this.status,
  });

  TaxiBooking copyWith({BookingStatus? status}) {
    return TaxiBooking(
      id: this.id,
      driverName: this.driverName,
      driverPhone: this.driverPhone,
      vehicleModel: this.vehicleModel,
      vehiclePlate: this.vehiclePlate,
      pickupLocation: this.pickupLocation,
      dropoffLocation: this.dropoffLocation,
      pickupTime: this.pickupTime,
      price: this.price,
      status: status ?? this.status,
    );
  }
}
