import 'package:cloud_firestore/cloud_firestore.dart';

class FuelLogModel {
  final String id;
  final String userId;

  final String vehicleId;
  final String vehicleName;

  final String tripId;
  final String tripName;

  final String fuelType;
  final String fuelStation;

  final double quantity;
  final double pricePerUnit;
  final double totalCost;

  final double odometerReading;
  final double previousOdometerReading;
  final double distanceSinceLastRefill;
  final double mileage;
  final double costPerKm;
  final double runningAverageMileage;

  final bool isFullTank;

  final String paymentMethod;
  final String notes;

  final Timestamp fuelDate;
  final Timestamp createdAt;

  const FuelLogModel({
    required this.id,
    required this.userId,
    required this.vehicleId,
    required this.vehicleName,
    required this.tripId,
    required this.tripName,
    required this.fuelType,
    required this.fuelStation,
    required this.quantity,
    required this.pricePerUnit,
    required this.totalCost,
    required this.odometerReading,
    this.previousOdometerReading = 0,
    this.distanceSinceLastRefill = 0,
    this.mileage = 0,
    this.costPerKm = 0,
    this.runningAverageMileage = 0,
    this.isFullTank = false,
    required this.paymentMethod,
    required this.notes,
    required this.fuelDate,
    required this.createdAt,
  });

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'userId': userId,
      'vehicleId': vehicleId,
      'vehicleName': vehicleName,
      'tripId': tripId,
      'tripName': tripName,
      'fuelType': fuelType,
      'fuelStation': fuelStation,
      'quantity': quantity,
      'pricePerUnit': pricePerUnit,
      'totalCost': totalCost,
      'odometerReading': odometerReading,
      'previousOdometerReading': previousOdometerReading,
      'distanceSinceLastRefill': distanceSinceLastRefill,
      'mileage': mileage,
      'costPerKm': costPerKm,
      'runningAverageMileage': runningAverageMileage,
      'isFullTank': isFullTank,
      'paymentMethod': paymentMethod,
      'notes': notes,
      'fuelDate': fuelDate,
      'createdAt': createdAt,
    };
  }

  factory FuelLogModel.fromMap(Map<String, dynamic> map) {
    double number(dynamic value) {
      if (value is num) return value.toDouble();
      return double.tryParse(value?.toString() ?? '') ?? 0;
    }

    return FuelLogModel(
      id: map['id']?.toString() ?? '',
      userId: map['userId']?.toString() ?? '',
      vehicleId: map['vehicleId']?.toString() ?? '',
      vehicleName: map['vehicleName']?.toString() ?? '',
      tripId: map['tripId']?.toString() ?? '',
      tripName: map['tripName']?.toString() ?? '',
      fuelType: map['fuelType']?.toString() ?? '',
      fuelStation: map['fuelStation']?.toString() ?? '',
      quantity: number(map['quantity']),
      pricePerUnit: number(map['pricePerUnit']),
      totalCost: number(map['totalCost']),
      odometerReading: number(map['odometerReading']),
      previousOdometerReading:
      number(map['previousOdometerReading']),
      distanceSinceLastRefill:
      number(map['distanceSinceLastRefill']),
      mileage: number(map['mileage']),
      costPerKm: number(map['costPerKm']),
      runningAverageMileage:
      number(map['runningAverageMileage']),
      isFullTank: map['isFullTank'] == true,
      paymentMethod: map['paymentMethod']?.toString() ?? '',
      notes: map['notes']?.toString() ?? '',
      fuelDate: map['fuelDate'] is Timestamp
          ? map['fuelDate'] as Timestamp
          : Timestamp.now(),
      createdAt: map['createdAt'] is Timestamp
          ? map['createdAt'] as Timestamp
          : Timestamp.now(),
    );
  }

  FuelLogModel copyWith({
    String? id,
    String? userId,
    String? vehicleId,
    String? vehicleName,
    String? tripId,
    String? tripName,
    String? fuelType,
    String? fuelStation,
    double? quantity,
    double? pricePerUnit,
    double? totalCost,
    double? odometerReading,
    double? previousOdometerReading,
    double? distanceSinceLastRefill,
    double? mileage,
    double? costPerKm,
    double? runningAverageMileage,
    bool? isFullTank,
    String? paymentMethod,
    String? notes,
    Timestamp? fuelDate,
    Timestamp? createdAt,
  }) {
    return FuelLogModel(
      id: id ?? this.id,
      userId: userId ?? this.userId,
      vehicleId: vehicleId ?? this.vehicleId,
      vehicleName: vehicleName ?? this.vehicleName,
      tripId: tripId ?? this.tripId,
      tripName: tripName ?? this.tripName,
      fuelType: fuelType ?? this.fuelType,
      fuelStation: fuelStation ?? this.fuelStation,
      quantity: quantity ?? this.quantity,
      pricePerUnit: pricePerUnit ?? this.pricePerUnit,
      totalCost: totalCost ?? this.totalCost,
      odometerReading:
      odometerReading ?? this.odometerReading,
      previousOdometerReading:
      previousOdometerReading ??
          this.previousOdometerReading,
      distanceSinceLastRefill:
      distanceSinceLastRefill ??
          this.distanceSinceLastRefill,
      mileage: mileage ?? this.mileage,
      costPerKm: costPerKm ?? this.costPerKm,
      runningAverageMileage:
      runningAverageMileage ??
          this.runningAverageMileage,
      isFullTank: isFullTank ?? this.isFullTank,
      paymentMethod:
      paymentMethod ?? this.paymentMethod,
      notes: notes ?? this.notes,
      fuelDate: fuelDate ?? this.fuelDate,
      createdAt: createdAt ?? this.createdAt,
    );
  }
}
