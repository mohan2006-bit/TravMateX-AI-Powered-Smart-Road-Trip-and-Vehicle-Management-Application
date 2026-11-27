class VehicleModel {
  final String id;
  final String vehicleName;
  final String brand;
  final String vehicleType;
  final String fuelType;
  final double mileage;
  final double tankCapacity;

  VehicleModel({
    required this.id,
    required this.vehicleName,
    required this.brand,
    required this.vehicleType,
    required this.fuelType,
    required this.mileage,
    required this.tankCapacity,
  });

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'vehicleName': vehicleName,
      'brand': brand,
      'vehicleType': vehicleType,
      'fuelType': fuelType,
      'mileage': mileage,
      'tankCapacity': tankCapacity,
    };
  }

  factory VehicleModel.fromMap(Map<String, dynamic> map) {
    return VehicleModel(
      id: map['id'] ?? '',
      vehicleName: map['vehicleName'] ?? '',
      brand: map['brand'] ?? '',
      vehicleType: map['vehicleType'] ?? '',
      fuelType: map['fuelType'] ?? '',
      mileage: (map['mileage'] ?? 0).toDouble(),
      tankCapacity: (map['tankCapacity'] ?? 0).toDouble(),
    );
  }

  VehicleModel copyWith({
    String? id,
    String? vehicleName,
    String? brand,
    String? vehicleType,
    String? fuelType,
    double? mileage,
    double? tankCapacity,
  }) {
    return VehicleModel(
      id: id ?? this.id,
      vehicleName: vehicleName ?? this.vehicleName,
      brand: brand ?? this.brand,
      vehicleType: vehicleType ?? this.vehicleType,
      fuelType: fuelType ?? this.fuelType,
      mileage: mileage ?? this.mileage,
      tankCapacity: tankCapacity ?? this.tankCapacity,
    );
  }
}