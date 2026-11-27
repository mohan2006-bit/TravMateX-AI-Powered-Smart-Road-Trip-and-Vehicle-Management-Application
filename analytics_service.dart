import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

import 'analytics_model.dart';

class AnalyticsService {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  final FirebaseAuth _auth = FirebaseAuth.instance;

  Future<AnalyticsModel> getAnalytics() async {
    final user = _auth.currentUser;

    if (user == null) {
      return AnalyticsModel.empty();
    }

    try {
      final results = await Future.wait([
        _firestore
            .collection('users')
            .doc(user.uid)
            .collection('trips')
            .get(),
        _firestore
            .collection('users')
            .doc(user.uid)
            .collection('fuel_logs')
            .get(),
        _firestore
            .collection('users')
            .doc(user.uid)
            .collection('vehicles')
            .get(),
      ]);

      final tripSnapshot =
      results[0] as QuerySnapshot<Map<String, dynamic>>;

      final fuelSnapshot =
      results[1] as QuerySnapshot<Map<String, dynamic>>;

      final vehicleSnapshot =
      results[2] as QuerySnapshot<Map<String, dynamic>>;

      final trips = tripSnapshot.docs.map((document) {
        final data = document.data();

        return <String, dynamic>{
          ...data,
          'id': data['id'] ?? document.id,
        };
      }).toList();

      final fuelLogs = fuelSnapshot.docs.map((document) {
        final data = document.data();

        return <String, dynamic>{
          ...data,
          'id': data['id'] ?? document.id,
        };
      }).toList();

      final vehicles = vehicleSnapshot.docs.map((document) {
        final data = document.data();

        return <String, dynamic>{
          ...data,
          'id': data['id'] ?? document.id,
        };
      }).toList();

      double totalDistance = 0;
      double tripEstimatedFuelCost = 0;
      double totalExpense = 0;

      for (final trip in trips) {
        totalDistance += _number(
          trip['totalDistance'],
        );

        tripEstimatedFuelCost += _number(
          trip['estimatedFuelCost'],
        );

        totalExpense += _number(
          trip['estimatedExpense'],
        );
      }

      double actualFuelQuantity = 0;
      double actualFuelCost = 0;

      for (final log in fuelLogs) {
        actualFuelQuantity += _number(
          log['quantity'],
        );

        actualFuelCost += _number(
          log['totalCost'],
        );
      }

      final totalFuelCost = actualFuelCost > 0
          ? actualFuelCost
          : tripEstimatedFuelCost;

      final averageMileage = actualFuelQuantity > 0
          ? totalDistance / actualFuelQuantity
          : 0.0;

      final costPerKm = totalDistance > 0
          ? totalFuelCost / totalDistance
          : 0.0;

      final monthlyData = _buildMonthlyData(
        trips: trips,
        fuelLogs: fuelLogs,
      );

      final fuelTypeDistribution =
      _buildCategoryDistribution(
        records: fuelLogs,
        categoryField: 'fuelType',
        valueField: 'quantity',
        fallbackName: 'Other',
      );

      final fuelStationUsage =
      _buildCategoryDistribution(
        records: fuelLogs,
        categoryField: 'fuelStation',
        valueField: null,
        fallbackName: 'Other',
      );

      final paymentMethodDistribution =
      _buildCategoryDistribution(
        records: fuelLogs,
        categoryField: 'paymentMethod',
        valueField: null,
        fallbackName: 'Other',
      );

      final vehicleAnalytics = _buildVehicleAnalytics(
        vehicles: vehicles,
        trips: trips,
        fuelLogs: fuelLogs,
      );

      return AnalyticsModel(
        totalTrips: trips.length,
        totalFuelLogs: fuelLogs.length,
        totalDistance: totalDistance,
        totalFuelUsed: actualFuelQuantity,
        totalFuelCost: totalFuelCost,
        averageMileage: averageMileage,
        totalExpense: totalExpense,
        costPerKm: costPerKm,
        monthlyData: monthlyData,
        fuelTypeDistribution: fuelTypeDistribution,
        fuelStationUsage: fuelStationUsage,
        paymentMethodDistribution:
        paymentMethodDistribution,
        vehicleAnalytics: vehicleAnalytics,
      );
    } catch (error) {
      throw Exception(
        'Unable to calculate analytics: $error',
      );
    }
  }

  List<MonthlyAnalyticsData> _buildMonthlyData({
    required List<Map<String, dynamic>> trips,
    required List<Map<String, dynamic>> fuelLogs,
  }) {
    final Map<String, _MutableMonthlyData> monthlyMap = {};

    for (final trip in trips) {
      final date = _dateFromValue(
        trip['startDate'] ?? trip['createdAt'],
      );

      if (date == null) {
        continue;
      }

      final key = _monthKey(date);

      final entry = monthlyMap.putIfAbsent(
        key,
            () => _MutableMonthlyData(
          year: date.year,
          month: date.month,
        ),
      );

      entry.distance += _number(
        trip['totalDistance'],
      );

      entry.tripExpense += _number(
        trip['estimatedExpense'],
      );

      entry.tripCount += 1;
    }

    for (final log in fuelLogs) {
      final date = _dateFromValue(
        log['fuelDate'] ?? log['createdAt'],
      );

      if (date == null) {
        continue;
      }

      final key = _monthKey(date);

      final entry = monthlyMap.putIfAbsent(
        key,
            () => _MutableMonthlyData(
          year: date.year,
          month: date.month,
        ),
      );

      entry.fuelCost += _number(
        log['totalCost'],
      );

      entry.fuelQuantity += _number(
        log['quantity'],
      );
    }

    final result = monthlyMap.values.map((entry) {
      return MonthlyAnalyticsData(
        year: entry.year,
        month: entry.month,
        fuelCost: entry.fuelCost,
        tripExpense: entry.tripExpense,
        distance: entry.distance,
        fuelQuantity: entry.fuelQuantity,
        tripCount: entry.tripCount,
      );
    }).toList();

    result.sort((first, second) {
      final firstDate = DateTime(
        first.year,
        first.month,
      );

      final secondDate = DateTime(
        second.year,
        second.month,
      );

      return firstDate.compareTo(secondDate);
    });

    return result;
  }

  List<CategoryAnalyticsData> _buildCategoryDistribution({
    required List<Map<String, dynamic>> records,
    required String categoryField,
    required String? valueField,
    required String fallbackName,
  }) {
    final Map<String, double> totals = {};

    for (final record in records) {
      final category = _text(
        record[categoryField],
        fallbackName,
      );

      final value = valueField == null
          ? 1.0
          : _number(record[valueField]);

      totals.update(
        category,
            (existing) => existing + value,
        ifAbsent: () => value,
      );
    }

    final result = totals.entries.map((entry) {
      return CategoryAnalyticsData(
        name: entry.key,
        value: entry.value,
      );
    }).toList();

    result.sort(
          (first, second) =>
          second.value.compareTo(first.value),
    );

    return result;
  }

  List<VehicleAnalyticsData> _buildVehicleAnalytics({
    required List<Map<String, dynamic>> vehicles,
    required List<Map<String, dynamic>> trips,
    required List<Map<String, dynamic>> fuelLogs,
  }) {
    final Map<String, _MutableVehicleData> vehicleMap = {};

    for (final vehicle in vehicles) {
      final vehicleId = _text(
        vehicle['id'],
      );

      if (vehicleId.isEmpty) {
        continue;
      }

      vehicleMap[vehicleId] = _MutableVehicleData(
        vehicleId: vehicleId,
        vehicleName: _text(
          vehicle['vehicleName'],
          'Unnamed Vehicle',
        ),
        fuelType: _text(
          vehicle['fuelType'],
          'Unknown',
        ),
      );
    }

    for (final trip in trips) {
      final vehicleId = _text(
        trip['vehicleId'],
      );

      if (vehicleId.isEmpty) {
        continue;
      }

      final entry = vehicleMap.putIfAbsent(
        vehicleId,
            () => _MutableVehicleData(
          vehicleId: vehicleId,
          vehicleName: _text(
            trip['vehicleName'],
            'Vehicle',
          ),
          fuelType: 'Unknown',
        ),
      );

      entry.distance += _number(
        trip['totalDistance'],
      );

      entry.tripCount += 1;
    }

    for (final log in fuelLogs) {
      final vehicleId = _text(
        log['vehicleId'],
      );

      if (vehicleId.isEmpty) {
        continue;
      }

      final entry = vehicleMap.putIfAbsent(
        vehicleId,
            () => _MutableVehicleData(
          vehicleId: vehicleId,
          vehicleName: _text(
            log['vehicleName'],
            'Vehicle',
          ),
          fuelType: _text(
            log['fuelType'],
            'Unknown',
          ),
        ),
      );

      if (entry.fuelType == 'Unknown') {
        entry.fuelType = _text(
          log['fuelType'],
          'Unknown',
        );
      }

      entry.fuelQuantity += _number(
        log['quantity'],
      );

      entry.fuelCost += _number(
        log['totalCost'],
      );

      entry.fuelLogCount += 1;
    }

    final result = vehicleMap.values.map((entry) {
      final mileage = entry.fuelQuantity > 0
          ? entry.distance / entry.fuelQuantity
          : 0.0;

      return VehicleAnalyticsData(
        vehicleId: entry.vehicleId,
        vehicleName: entry.vehicleName,
        fuelType: entry.fuelType,
        fuelQuantity: entry.fuelQuantity,
        fuelCost: entry.fuelCost,
        distance: entry.distance,
        averageMileage: mileage,
        fuelLogCount: entry.fuelLogCount,
        tripCount: entry.tripCount,
      );
    }).toList();

    result.sort(
          (first, second) =>
          second.fuelCost.compareTo(first.fuelCost),
    );

    return result;
  }

  DateTime? _dateFromValue(dynamic value) {
    if (value is Timestamp) {
      return value.toDate();
    }

    if (value is DateTime) {
      return value;
    }

    if (value is String) {
      return DateTime.tryParse(value);
    }

    return null;
  }

  String _monthKey(DateTime date) {
    return '${date.year}-${date.month.toString().padLeft(2, '0')}';
  }

  String _text(
      dynamic value, [
        String fallback = '',
      ]) {
    final result = value?.toString().trim() ?? '';

    return result.isEmpty ? fallback : result;
  }

  double _number(dynamic value) {
    if (value is num) {
      return value.toDouble();
    }

    return double.tryParse(
      value?.toString() ?? '',
    ) ??
        0;
  }
}

class _MutableMonthlyData {
  final int year;
  final int month;

  double fuelCost;
  double tripExpense;
  double distance;
  double fuelQuantity;
  int tripCount;

  _MutableMonthlyData({
    required this.year,
    required this.month,
    this.fuelCost = 0,
    this.tripExpense = 0,
    this.distance = 0,
    this.fuelQuantity = 0,
    this.tripCount = 0,
  });
}

class _MutableVehicleData {
  final String vehicleId;
  final String vehicleName;

  String fuelType;

  double fuelQuantity;
  double fuelCost;
  double distance;

  int fuelLogCount;
  int tripCount;

  _MutableVehicleData({
    required this.vehicleId,
    required this.vehicleName,
    required this.fuelType,
    this.fuelQuantity = 0,
    this.fuelCost = 0,
    this.distance = 0,
    this.fuelLogCount = 0,
    this.tripCount = 0,
  });
}