import 'package:cloud_firestore/cloud_firestore.dart';

class MaintenanceModel {
  final String id;
  final String userId;
  final String vehicleId;
  final String vehicleName;
  final String maintenanceType;
  final String notes;

  final double currentOdometer;
  final double lastServiceOdometer;
  final double serviceIntervalKm;

  final Timestamp? lastServiceDate;
  final Timestamp? nextDueDate;
  final int serviceIntervalDays;

  final double serviceCost;

  final bool trackByKm;
  final bool trackByDate;

  final Timestamp createdAt;
  final Timestamp updatedAt;

  const MaintenanceModel({
    required this.id,
    required this.userId,
    required this.vehicleId,
    required this.vehicleName,
    required this.maintenanceType,
    required this.notes,
    required this.currentOdometer,
    required this.lastServiceOdometer,
    required this.serviceIntervalKm,
    required this.lastServiceDate,
    required this.nextDueDate,
    required this.serviceIntervalDays,
    required this.serviceCost,
    required this.trackByKm,
    required this.trackByDate,
    required this.createdAt,
    required this.updatedAt,
  });

  double get nextDueOdometer =>
      (!trackByKm || serviceIntervalKm <= 0)
          ? 0
          : lastServiceOdometer + serviceIntervalKm;

  double get remainingKm =>
      (!trackByKm || nextDueOdometer <= 0)
          ? 0
          : nextDueOdometer - currentOdometer;

  int get remainingDays {
    if (!trackByDate || nextDueDate == null) return 0;
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    return nextDueDate!.toDate().difference(today).inDays;
  }

  bool get isOverdue =>
      (trackByKm && nextDueOdometer > 0 && remainingKm < 0) ||
          (trackByDate && nextDueDate != null && remainingDays < 0);

  bool get isDueSoon =>
      !isOverdue &&
          ((trackByKm &&
              nextDueOdometer > 0 &&
              remainingKm >= 0 &&
              remainingKm <= 500) ||
              (trackByDate &&
                  nextDueDate != null &&
                  remainingDays >= 0 &&
                  remainingDays <= 30));

  String get status =>
      isOverdue ? 'Overdue' : isDueSoon ? 'Due Soon' : 'Good';

  Map<String, dynamic> toMap() => {
    'id': id,
    'userId': userId,
    'vehicleId': vehicleId,
    'vehicleName': vehicleName,
    'maintenanceType': maintenanceType,
    'notes': notes,
    'currentOdometer': currentOdometer,
    'lastServiceOdometer': lastServiceOdometer,
    'serviceIntervalKm': serviceIntervalKm,
    'nextDueOdometer': nextDueOdometer,
    'lastServiceDate': lastServiceDate,
    'nextDueDate': nextDueDate,
    'serviceIntervalDays': serviceIntervalDays,
    'serviceCost': serviceCost,
    'trackByKm': trackByKm,
    'trackByDate': trackByDate,
    'status': status,
    'createdAt': createdAt,
    'updatedAt': updatedAt,
  };

  factory MaintenanceModel.fromMap(Map<String, dynamic> map) {
    double n(dynamic v) => v is num
        ? v.toDouble()
        : double.tryParse(v?.toString() ?? '') ?? 0;
    int i(dynamic v) => v is num
        ? v.toInt()
        : int.tryParse(v?.toString() ?? '') ?? 0;

    return MaintenanceModel(
      id: map['id']?.toString() ?? '',
      userId: map['userId']?.toString() ?? '',
      vehicleId: map['vehicleId']?.toString() ?? '',
      vehicleName: map['vehicleName']?.toString() ?? '',
      maintenanceType: map['maintenanceType']?.toString() ?? '',
      notes: map['notes']?.toString() ?? '',
      currentOdometer: n(map['currentOdometer']),
      lastServiceOdometer: n(map['lastServiceOdometer']),
      serviceIntervalKm: n(map['serviceIntervalKm']),
      lastServiceDate: map['lastServiceDate'] is Timestamp
          ? map['lastServiceDate']
          : null,
      nextDueDate: map['nextDueDate'] is Timestamp
          ? map['nextDueDate']
          : null,
      serviceIntervalDays: i(map['serviceIntervalDays']),
      serviceCost: n(map['serviceCost']),
      trackByKm: map['trackByKm'] != false,
      trackByDate: map['trackByDate'] == true,
      createdAt: map['createdAt'] is Timestamp
          ? map['createdAt']
          : Timestamp.now(),
      updatedAt: map['updatedAt'] is Timestamp
          ? map['updatedAt']
          : Timestamp.now(),
    );
  }
}
