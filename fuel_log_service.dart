import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

import '../models/fuel_log_model.dart';

class FuelLogService {
  final FirebaseFirestore _firestore =
      FirebaseFirestore.instance;
  final FirebaseAuth _auth = FirebaseAuth.instance;

  String get _uid {
    final user = _auth.currentUser;

    if (user == null) {
      throw Exception('User not logged in');
    }

    return user.uid;
  }

  CollectionReference<Map<String, dynamic>>
  get _fuelCollection {
    return _firestore
        .collection('users')
        .doc(_uid)
        .collection('fuel_logs');
  }

  Future<void> addFuelLog(FuelLogModel fuelLog) async {
    await _fuelCollection
        .doc(fuelLog.id)
        .set(fuelLog.toMap());
  }

  Stream<QuerySnapshot<Map<String, dynamic>>>
  getFuelLogs() {
    return _fuelCollection
        .orderBy('fuelDate', descending: true)
        .snapshots();
  }

  Future<DocumentSnapshot<Map<String, dynamic>>>
  getFuelLog(String fuelLogId) {
    return _fuelCollection.doc(fuelLogId).get();
  }

  Future<void> updateFuelLog(
      FuelLogModel fuelLog,
      ) async {
    await _fuelCollection
        .doc(fuelLog.id)
        .update(fuelLog.toMap());
  }

  Future<void> deleteFuelLog(
      String fuelLogId,
      ) async {
    await _fuelCollection.doc(fuelLogId).delete();
  }

  Future<FuelLogModel?> getLatestFuelLogForVehicle(
      String vehicleId,
      ) async {
    if (vehicleId.trim().isEmpty) {
      return null;
    }

    final snapshot = await _fuelCollection
        .where('vehicleId', isEqualTo: vehicleId)
        .get();

    if (snapshot.docs.isEmpty) {
      return null;
    }

    final logs = snapshot.docs
        .map((document) {
      final data = document.data();

      return FuelLogModel.fromMap({
        ...data,
        'id': data['id'] ?? document.id,
      });
    })
        .toList();

    logs.sort((first, second) {
      final odometerComparison =
      second.odometerReading.compareTo(
        first.odometerReading,
      );

      if (odometerComparison != 0) {
        return odometerComparison;
      }

      return second.fuelDate.compareTo(
        first.fuelDate,
      );
    });

    return logs.first;
  }

  Future<List<FuelLogModel>> getFuelLogsForVehicle(
      String vehicleId,
      ) async {
    final snapshot = await _fuelCollection
        .where('vehicleId', isEqualTo: vehicleId)
        .get();

    final logs = snapshot.docs.map((document) {
      final data = document.data();

      return FuelLogModel.fromMap({
        ...data,
        'id': data['id'] ?? document.id,
      });
    }).toList();

    logs.sort(
          (first, second) =>
          first.odometerReading.compareTo(
            second.odometerReading,
          ),
    );

    return logs;
  }

  Future<double> getRunningAverageMileage(
      String vehicleId,
      ) async {
    final logs = await getFuelLogsForVehicle(
      vehicleId,
    );

    final validMileageLogs = logs.where(
          (log) => log.mileage > 0,
    );

    if (validMileageLogs.isEmpty) {
      return 0;
    }

    final total = validMileageLogs.fold<double>(
      0,
          (sum, log) => sum + log.mileage,
    );

    return total / validMileageLogs.length;
  }
}
