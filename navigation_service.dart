import 'dart:math' as math;

import 'package:google_maps_flutter/google_maps_flutter.dart';

class RouteDeviationResult {
  final bool isOffRoute;
  final double distanceFromRouteMeters;
  final LatLng? nearestRoutePoint;

  const RouteDeviationResult({
    required this.isOffRoute,
    required this.distanceFromRouteMeters,
    required this.nearestRoutePoint,
  });
}

class NavigationService {
  const NavigationService();

  RouteDeviationResult checkRouteDeviation({
    required LatLng currentLocation,
    required List<LatLng> routePoints,
    double offRouteThresholdMeters = 55,
  }) {
    if (routePoints.isEmpty) {
      return const RouteDeviationResult(
        isOffRoute: false,
        distanceFromRouteMeters: 0,
        nearestRoutePoint: null,
      );
    }

    if (routePoints.length == 1) {
      final distance = _distanceMeters(
        currentLocation,
        routePoints.first,
      );

      return RouteDeviationResult(
        isOffRoute: distance > offRouteThresholdMeters,
        distanceFromRouteMeters: distance,
        nearestRoutePoint: routePoints.first,
      );
    }

    var minimumDistance = double.infinity;
    LatLng? nearestPoint;

    for (var index = 0; index < routePoints.length - 1; index++) {
      final result = _distanceToSegmentMeters(
        point: currentLocation,
        segmentStart: routePoints[index],
        segmentEnd: routePoints[index + 1],
      );

      if (result.distanceMeters < minimumDistance) {
        minimumDistance = result.distanceMeters;
        nearestPoint = result.nearestPoint;
      }
    }

    return RouteDeviationResult(
      isOffRoute: minimumDistance > offRouteThresholdMeters,
      distanceFromRouteMeters: minimumDistance,
      nearestRoutePoint: nearestPoint,
    );
  }

  _SegmentDistanceResult _distanceToSegmentMeters({
    required LatLng point,
    required LatLng segmentStart,
    required LatLng segmentEnd,
  }) {
    final referenceLatitude =
        (segmentStart.latitude + segmentEnd.latitude + point.latitude) / 3;

    final metresPerDegreeLatitude = 111320.0;
    final metresPerDegreeLongitude =
        111320.0 * math.cos(referenceLatitude * math.pi / 180);

    final startX = segmentStart.longitude * metresPerDegreeLongitude;
    final startY = segmentStart.latitude * metresPerDegreeLatitude;

    final endX = segmentEnd.longitude * metresPerDegreeLongitude;
    final endY = segmentEnd.latitude * metresPerDegreeLatitude;

    final pointX = point.longitude * metresPerDegreeLongitude;
    final pointY = point.latitude * metresPerDegreeLatitude;

    final segmentX = endX - startX;
    final segmentY = endY - startY;
    final segmentLengthSquared =
        segmentX * segmentX + segmentY * segmentY;

    double projection;

    if (segmentLengthSquared == 0) {
      projection = 0;
    } else {
      projection = (
          (pointX - startX) * segmentX +
              (pointY - startY) * segmentY
      ) / segmentLengthSquared;

      projection = projection.clamp(0.0, 1.0);
    }

    final nearestX = startX + projection * segmentX;
    final nearestY = startY + projection * segmentY;

    final deltaX = pointX - nearestX;
    final deltaY = pointY - nearestY;

    final distance = math.sqrt(
      deltaX * deltaX + deltaY * deltaY,
    );

    final nearestLatitude =
        nearestY / metresPerDegreeLatitude;

    final nearestLongitude = metresPerDegreeLongitude == 0
        ? segmentStart.longitude
        : nearestX / metresPerDegreeLongitude;

    return _SegmentDistanceResult(
      distanceMeters: distance,
      nearestPoint: LatLng(
        nearestLatitude,
        nearestLongitude,
      ),
    );
  }

  double _distanceMeters(
      LatLng first,
      LatLng second,
      ) {
    const earthRadius = 6371000.0;

    final firstLatitude = first.latitude * math.pi / 180;
    final secondLatitude = second.latitude * math.pi / 180;

    final latitudeDifference =
        (second.latitude - first.latitude) * math.pi / 180;

    final longitudeDifference =
        (second.longitude - first.longitude) * math.pi / 180;

    final haversine =
        math.sin(latitudeDifference / 2) *
            math.sin(latitudeDifference / 2) +
            math.cos(firstLatitude) *
                math.cos(secondLatitude) *
                math.sin(longitudeDifference / 2) *
                math.sin(longitudeDifference / 2);

    final angularDistance = 2 * math.atan2(
      math.sqrt(haversine),
      math.sqrt(1 - haversine),
    );

    return earthRadius * angularDistance;
  }
}

class _SegmentDistanceResult {
  final double distanceMeters;
  final LatLng nearestPoint;

  const _SegmentDistanceResult({
    required this.distanceMeters,
    required this.nearestPoint,
  });
}
