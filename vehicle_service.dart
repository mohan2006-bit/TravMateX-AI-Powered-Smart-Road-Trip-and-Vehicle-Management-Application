import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

import '../models/vehicle_model.dart';

class VehicleService {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  final FirebaseAuth _auth = FirebaseAuth.instance;

  /// Add Vehicle
  Future<void> addVehicle(VehicleModel vehicle) async {
    final user = _auth.currentUser;

    if (user == null) {
      throw Exception("User not logged in");
    }

    try {
      // Create user document if it doesn't exist
      await _firestore.collection("users").doc(user.uid).set({
        "uid": user.uid,
        "email": user.email,
        "createdAt": FieldValue.serverTimestamp(),
      }, SetOptions(merge: true));

      // Save vehicle inside user's vehicles collection
      await _firestore
          .collection("users")
          .doc(user.uid)
          .collection("vehicles")
          .doc(vehicle.id)
          .set(vehicle.toMap());
    } catch (e) {
      throw Exception("Failed to save vehicle: $e");
    }
  }

  /// Get Vehicles
  Stream<QuerySnapshot<Map<String, dynamic>>> getVehicles() {
    final user = _auth.currentUser;

    if (user == null) {
      throw Exception("User not logged in");
    }

    return _firestore
        .collection("users")
        .doc(user.uid)
        .collection("vehicles")
        .orderBy("vehicleName")
        .snapshots();
  }

  /// Delete Vehicle
  Future<void> deleteVehicle(String vehicleId) async {
    final user = _auth.currentUser;

    if (user == null) {
      throw Exception("User not logged in");
    }

    await _firestore
        .collection("users")
        .doc(user.uid)
        .collection("vehicles")
        .doc(vehicleId)
        .delete();
  }
}