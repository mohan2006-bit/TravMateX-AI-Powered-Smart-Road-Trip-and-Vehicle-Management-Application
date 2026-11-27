import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

import '../models/maintenance_model.dart';

class MaintenanceService {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  final FirebaseAuth _auth = FirebaseAuth.instance;

  String get _uid {
    final user = _auth.currentUser;
    if (user == null) {
      throw Exception('User not logged in');
    }
    return user.uid;
  }

  CollectionReference<Map<String, dynamic>> get _collection =>
      _firestore
          .collection('users')
          .doc(_uid)
          .collection('maintenance');

  CollectionReference<Map<String, dynamic>> get _historyCollection =>
      _firestore
          .collection('users')
          .doc(_uid)
          .collection('maintenance_history');

  Future<void> addMaintenance(MaintenanceModel item) =>
      _collection.doc(item.id).set(item.toMap());

  Stream<QuerySnapshot<Map<String, dynamic>>> getMaintenanceRecords() =>
      _collection.orderBy('updatedAt', descending: true).snapshots();

  Stream<QuerySnapshot<Map<String, dynamic>>> getMaintenanceHistory() =>
      _historyCollection
          .orderBy('servicedAt', descending: true)
          .snapshots();

  Future<DocumentSnapshot<Map<String, dynamic>>> getMaintenance(
      String id,
      ) =>
      _collection.doc(id).get();

  Future<void> updateMaintenance(MaintenanceModel item) =>
      _collection.doc(item.id).update(item.toMap());

  Future<void> deleteMaintenance(String id) =>
      _collection.doc(id).delete();

  Future<void> markAsServiced({
    required MaintenanceModel item,
    required double servicedOdometer,
    required DateTime servicedDate,
    required double serviceCost,
    required String serviceNotes,
  }) async {
    final now = Timestamp.now();

    DateTime? nextDueDate;

    if (item.trackByDate && item.serviceIntervalDays > 0) {
      nextDueDate = servicedDate.add(
        Duration(days: item.serviceIntervalDays),
      );
    }

    final updated = MaintenanceModel(
      id: item.id,
      userId: item.userId,
      vehicleId: item.vehicleId,
      vehicleName: item.vehicleName,
      maintenanceType: item.maintenanceType,
      notes: serviceNotes.trim().isEmpty
          ? item.notes
          : serviceNotes.trim(),
      currentOdometer: servicedOdometer,
      lastServiceOdometer: item.trackByKm
          ? servicedOdometer
          : item.lastServiceOdometer,
      serviceIntervalKm: item.serviceIntervalKm,
      lastServiceDate: Timestamp.fromDate(servicedDate),
      nextDueDate: nextDueDate == null
          ? item.nextDueDate
          : Timestamp.fromDate(nextDueDate),
      serviceIntervalDays: item.serviceIntervalDays,
      serviceCost: serviceCost,
      trackByKm: item.trackByKm,
      trackByDate: item.trackByDate,
      createdAt: item.createdAt,
      updatedAt: now,
    );

    final historyDoc = _historyCollection.doc();

    await _firestore.runTransaction((transaction) async {
      transaction.update(
        _collection.doc(item.id),
        updated.toMap(),
      );

      transaction.set(
        historyDoc,
        {
          'id': historyDoc.id,
          'maintenanceId': item.id,
          'userId': item.userId,
          'vehicleId': item.vehicleId,
          'vehicleName': item.vehicleName,
          'maintenanceType': item.maintenanceType,
          'servicedOdometer': servicedOdometer,
          'servicedDate': Timestamp.fromDate(servicedDate),
          'serviceCost': serviceCost,
          'notes': serviceNotes.trim(),
          'nextDueOdometer': updated.nextDueOdometer,
          'nextDueDate': updated.nextDueDate,
          'serviceIntervalKm': updated.serviceIntervalKm,
          'serviceIntervalDays': updated.serviceIntervalDays,
          'servicedAt': now,
        },
      );
    });
  }
}
