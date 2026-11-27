import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

import '../models/trip_model.dart';

class TripService {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  final FirebaseAuth _auth = FirebaseAuth.instance;

  /// Add Trip
  Future<void> addTrip(TripModel trip) async {
    final user = _auth.currentUser;

    if (user == null) {
      throw Exception("User not logged in");
    }

    try {
      // Ensure user document exists
      await _firestore.collection("users").doc(user.uid).set({
        "uid": user.uid,
        "email": user.email,
        "createdAt": FieldValue.serverTimestamp(),
      }, SetOptions(merge: true));

      // Save trip
      await _firestore
          .collection("users")
          .doc(user.uid)
          .collection("trips")
          .doc(trip.id)
          .set(trip.toMap());
    } catch (e) {
      throw Exception("Failed to save trip: $e");
    }
  }

  /// Get All Trips
  Stream<QuerySnapshot<Map<String, dynamic>>> getTrips() {
    final user = _auth.currentUser;

    if (user == null) {
      throw Exception("User not logged in");
    }

    return _firestore
        .collection("users")
        .doc(user.uid)
        .collection("trips")
        .orderBy("createdAt", descending: true)
        .snapshots();
  }

  /// Get One Trip
  Future<DocumentSnapshot<Map<String, dynamic>>> getTrip(
      String tripId) async {
    final user = _auth.currentUser;

    if (user == null) {
      throw Exception("User not logged in");
    }

    return await _firestore
        .collection("users")
        .doc(user.uid)
        .collection("trips")
        .doc(tripId)
        .get();
  }

  /// Update Trip
  Future<void> updateTrip(TripModel trip) async {
    final user = _auth.currentUser;

    if (user == null) {
      throw Exception("User not logged in");
    }

    await _firestore
        .collection("users")
        .doc(user.uid)
        .collection("trips")
        .doc(trip.id)
        .update(trip.toMap());
  }

  /// Delete Trip
  Future<void> deleteTrip(String tripId) async {
    final user = _auth.currentUser;

    if (user == null) {
      throw Exception("User not logged in");
    }

    await _firestore
        .collection("users")
        .doc(user.uid)
        .collection("trips")
        .doc(tripId)
        .delete();
  }

  /// Mark an active trip as completed and save its final tracking values.
  Future<void> completeTrip({
    required String tripId,
    required int actualDurationSeconds,
    required int remainingDistanceMeters,
    double actualDistanceMeters = 0,
    double averageSpeedKmh = 0,
    double maximumSpeedKmh = 0,
    double? finalLatitude,
    double? finalLongitude,
  }) async {
    final user = _auth.currentUser;

    if (user == null) {
      throw Exception("User not logged in");
    }

    await _firestore
        .collection("users")
        .doc(user.uid)
        .collection("trips")
        .doc(tripId)
        .update({
      "status": "Completed",
      "completedAt": FieldValue.serverTimestamp(),
      "actualDurationSeconds": actualDurationSeconds,
      "remainingDistanceMeters": remainingDistanceMeters,
      "actualDistanceMeters": actualDistanceMeters,
      "averageSpeedKmh": averageSpeedKmh,
      "maximumSpeedKmh": maximumSpeedKmh,
      if (finalLatitude != null) "finalLatitude": finalLatitude,
      if (finalLongitude != null) "finalLongitude": finalLongitude,
    });
  }

  /// Update only the status of a trip.
  Future<void> updateTripStatus({
    required String tripId,
    required String status,
  }) async {
    final user = _auth.currentUser;

    if (user == null) {
      throw Exception("User not logged in");
    }

    await _firestore
        .collection("users")
        .doc(user.uid)
        .collection("trips")
        .doc(tripId)
        .update({
      "status": status,
      "statusUpdatedAt": FieldValue.serverTimestamp(),
    });
  }

}
