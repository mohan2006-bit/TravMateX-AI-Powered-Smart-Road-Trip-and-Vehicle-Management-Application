class MonthlyAnalyticsData {
  final int year;
  final int month;
  final double fuelCost;
  final double tripExpense;
  final double distance;
  final double fuelQuantity;
  final int tripCount;

  const MonthlyAnalyticsData({
    required this.year,
    required this.month,
    required this.fuelCost,
    required this.tripExpense,
    required this.distance,
    required this.fuelQuantity,
    required this.tripCount,
  });

  String get monthLabel {
    const months = <String>[
      'Jan',
      'Feb',
      'Mar',
      'Apr',
      'May',
      'Jun',
      'Jul',
      'Aug',
      'Sep',
      'Oct',
      'Nov',
      'Dec',
    ];

    if (month < 1 || month > 12) {
      return '';
    }

    return months[month - 1];
  }

  String get fullLabel {
    return '$monthLabel $year';
  }

  MonthlyAnalyticsData copyWith({
    int? year,
    int? month,
    double? fuelCost,
    double? tripExpense,
    double? distance,
    double? fuelQuantity,
    int? tripCount,
  }) {
    return MonthlyAnalyticsData(
      year: year ?? this.year,
      month: month ?? this.month,
      fuelCost: fuelCost ?? this.fuelCost,
      tripExpense: tripExpense ?? this.tripExpense,
      distance: distance ?? this.distance,
      fuelQuantity: fuelQuantity ?? this.fuelQuantity,
      tripCount: tripCount ?? this.tripCount,
    );
  }
}

class CategoryAnalyticsData {
  final String name;
  final double value;

  const CategoryAnalyticsData({
    required this.name,
    required this.value,
  });
}

class VehicleAnalyticsData {
  final String vehicleId;
  final String vehicleName;
  final String fuelType;
  final double fuelQuantity;
  final double fuelCost;
  final double distance;
  final double averageMileage;
  final int fuelLogCount;
  final int tripCount;

  const VehicleAnalyticsData({
    required this.vehicleId,
    required this.vehicleName,
    required this.fuelType,
    required this.fuelQuantity,
    required this.fuelCost,
    required this.distance,
    required this.averageMileage,
    required this.fuelLogCount,
    required this.tripCount,
  });
}

class AnalyticsModel {
  final int totalTrips;
  final int totalFuelLogs;

  final double totalDistance;
  final double totalFuelUsed;
  final double totalFuelCost;
  final double averageMileage;
  final double totalExpense;
  final double costPerKm;

  final List<MonthlyAnalyticsData> monthlyData;
  final List<CategoryAnalyticsData> fuelTypeDistribution;
  final List<CategoryAnalyticsData> fuelStationUsage;
  final List<CategoryAnalyticsData> paymentMethodDistribution;
  final List<VehicleAnalyticsData> vehicleAnalytics;

  const AnalyticsModel({
    required this.totalTrips,
    required this.totalFuelLogs,
    required this.totalDistance,
    required this.totalFuelUsed,
    required this.totalFuelCost,
    required this.averageMileage,
    required this.totalExpense,
    required this.costPerKm,
    required this.monthlyData,
    required this.fuelTypeDistribution,
    required this.fuelStationUsage,
    required this.paymentMethodDistribution,
    required this.vehicleAnalytics,
  });

  factory AnalyticsModel.empty() {
    return const AnalyticsModel(
      totalTrips: 0,
      totalFuelLogs: 0,
      totalDistance: 0,
      totalFuelUsed: 0,
      totalFuelCost: 0,
      averageMileage: 0,
      totalExpense: 0,
      costPerKm: 0,
      monthlyData: [],
      fuelTypeDistribution: [],
      fuelStationUsage: [],
      paymentMethodDistribution: [],
      vehicleAnalytics: [],
    );
  }

  bool get hasData {
    return totalTrips > 0 ||
        totalFuelLogs > 0 ||
        totalDistance > 0 ||
        totalFuelCost > 0;
  }

  MonthlyAnalyticsData? get highestFuelCostMonth {
    if (monthlyData.isEmpty) {
      return null;
    }

    return monthlyData.reduce(
          (current, next) {
        return next.fuelCost > current.fuelCost
            ? next
            : current;
      },
    );
  }

  MonthlyAnalyticsData? get highestDistanceMonth {
    if (monthlyData.isEmpty) {
      return null;
    }

    return monthlyData.reduce(
          (current, next) {
        return next.distance > current.distance
            ? next
            : current;
      },
    );
  }

  CategoryAnalyticsData? get mostUsedFuelType {
    if (fuelTypeDistribution.isEmpty) {
      return null;
    }

    return fuelTypeDistribution.reduce(
          (current, next) {
        return next.value > current.value
            ? next
            : current;
      },
    );
  }

  VehicleAnalyticsData? get bestMileageVehicle {
    final validVehicles = vehicleAnalytics.where(
          (vehicle) => vehicle.averageMileage > 0,
    );

    if (validVehicles.isEmpty) {
      return null;
    }

    return validVehicles.reduce(
          (current, next) {
        return next.averageMileage >
            current.averageMileage
            ? next
            : current;
      },
    );
  }
}