import 'package:cloud_firestore/cloud_firestore.dart';

class TripModel {
  final String id;
  final String userId;

  final String tripName;

  final String startLocation;
  final String destination;

  final String vehicleId;
  final String vehicleName;

  final DateTime startDate;
  final DateTime endDate;

  final double totalDistance;
  final double estimatedFuelCost;
  final double estimatedExpense;

  final String status;

  final Timestamp createdAt;

  TripModel({
    required this.id,
    required this.userId,
    required this.tripName,
    required this.startLocation,
    required this.destination,
    required this.vehicleId,
    required this.vehicleName,
    required this.startDate,
    required this.endDate,
    required this.totalDistance,
    required this.estimatedFuelCost,
    required this.estimatedExpense,
    required this.status,
    required this.createdAt,
  });

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'userId': userId,
      'tripName': tripName,
      'startLocation': startLocation,
      'destination': destination,
      'vehicleId': vehicleId,
      'vehicleName': vehicleName,
      'startDate': Timestamp.fromDate(startDate),
      'endDate': Timestamp.fromDate(endDate),
      'totalDistance': totalDistance,
      'estimatedFuelCost': estimatedFuelCost,
      'estimatedExpense': estimatedExpense,
      'status': status,
      'createdAt': createdAt,
    };
  }

  factory TripModel.fromMap(Map<String, dynamic> map) {
    return TripModel(
      id: map['id'] ?? '',
      userId: map['userId'] ?? '',
      tripName: map['tripName'] ?? '',
      startLocation: map['startLocation'] ?? '',
      destination: map['destination'] ?? '',
      vehicleId: map['vehicleId'] ?? '',
      vehicleName: map['vehicleName'] ?? '',
      startDate: (map['startDate'] as Timestamp).toDate(),
      endDate: (map['endDate'] as Timestamp).toDate(),
      totalDistance: (map['totalDistance'] ?? 0).toDouble(),
      estimatedFuelCost: (map['estimatedFuelCost'] ?? 0).toDouble(),
      estimatedExpense: (map['estimatedExpense'] ?? 0).toDouble(),
      status: map['status'] ?? 'Upcoming',
      createdAt: map['createdAt'] ?? Timestamp.now(),
    );
  }

  TripModel copyWith({
    String? id,
    String? userId,
    String? tripName,
    String? startLocation,
    String? destination,
    String? vehicleId,
    String? vehicleName,
    DateTime? startDate,
    DateTime? endDate,
    double? totalDistance,
    double? estimatedFuelCost,
    double? estimatedExpense,
    String? status,
    Timestamp? createdAt,
  }) {
    return TripModel(
      id: id ?? this.id,
      userId: userId ?? this.userId,
      tripName: tripName ?? this.tripName,
      startLocation: startLocation ?? this.startLocation,
      destination: destination ?? this.destination,
      vehicleId: vehicleId ?? this.vehicleId,
      vehicleName: vehicleName ?? this.vehicleName,
      startDate: startDate ?? this.startDate,
      endDate: endDate ?? this.endDate,
      totalDistance: totalDistance ?? this.totalDistance,
      estimatedFuelCost:
      estimatedFuelCost ?? this.estimatedFuelCost,
      estimatedExpense:
      estimatedExpense ?? this.estimatedExpense,
      status: status ?? this.status,
      createdAt: createdAt ?? this.createdAt,
    );
  }
}