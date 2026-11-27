import 'dart:convert';

import 'package:google_maps_flutter/google_maps_flutter.dart';
import 'package:http/http.dart' as http;

class RouteNavigationStep {
  final int distanceMeters;
  final Duration duration;
  final String maneuver;
  final String instruction;
  final LatLng startLocation;
  final LatLng endLocation;
  final List<LatLng> polylinePoints;

  const RouteNavigationStep({
    required this.distanceMeters,
    required this.duration,
    required this.maneuver,
    required this.instruction,
    required this.startLocation,
    required this.endLocation,
    required this.polylinePoints,
  });

  String get formattedDistance {
    if (distanceMeters < 1000) {
      return '$distanceMeters m';
    }

    return '${(distanceMeters / 1000).toStringAsFixed(1)} km';
  }
}

class MapRouteResult {
  final int distanceMeters;
  final Duration duration;
  final List<LatLng> polylinePoints;
  final List<RouteNavigationStep> navigationSteps;

  const MapRouteResult({
    required this.distanceMeters,
    required this.duration,
    required this.polylinePoints,
    this.navigationSteps = const [],
  });

  double get distanceKilometres => distanceMeters / 1000;

  String get formattedDistance {
    if (distanceMeters < 1000) {
      return '$distanceMeters m';
    }

    return '${distanceKilometres.toStringAsFixed(1)} km';
  }

  String get formattedDuration {
    final totalMinutes = duration.inMinutes;

    if (totalMinutes < 1) {
      return '< 1 min';
    }

    if (totalMinutes < 60) {
      return '$totalMinutes min';
    }

    final hours = totalMinutes ~/ 60;
    final minutes = totalMinutes % 60;

    return minutes == 0
        ? '$hours hr'
        : '$hours hr $minutes min';
  }
}

class MapService {
  static const String _computeRoutesEndpoint =
      'https://routes.googleapis.com/directions/v2:computeRoutes';

  final String apiKey;

  const MapService({
    required this.apiKey,
  });

  Future<MapRouteResult> calculateDrivingRoute({
    required LatLng origin,
    required LatLng destination,
  }) async {
    if (apiKey.trim().isEmpty) {
      throw const MapServiceException(
        'Routes API key is missing. Start the app using '
            '--dart-define-from-file=api_keys.json.',
      );
    }

    final response = await http
        .post(
      Uri.parse(_computeRoutesEndpoint),
      headers: {
        'Content-Type': 'application/json',
        'X-Goog-Api-Key': apiKey,
        'X-Goog-FieldMask': [
          'routes.distanceMeters',
          'routes.duration',
          'routes.polyline.encodedPolyline',
          'routes.legs.steps.distanceMeters',
          'routes.legs.steps.staticDuration',
          'routes.legs.steps.navigationInstruction.maneuver',
          'routes.legs.steps.navigationInstruction.instructions',
          'routes.legs.steps.startLocation.latLng',
          'routes.legs.steps.endLocation.latLng',
          'routes.legs.steps.polyline.encodedPolyline',
        ].join(','),
      },
      body: jsonEncode({
        'origin': {
          'location': {
            'latLng': {
              'latitude': origin.latitude,
              'longitude': origin.longitude,
            },
          },
        },
        'destination': {
          'location': {
            'latLng': {
              'latitude': destination.latitude,
              'longitude': destination.longitude,
            },
          },
        },
        'travelMode': 'DRIVE',
        'routingPreference': 'TRAFFIC_AWARE',
        'computeAlternativeRoutes': false,
        'polylineQuality': 'HIGH_QUALITY',
        'languageCode': 'en-IN',
        'units': 'METRIC',
      }),
    )
        .timeout(const Duration(seconds: 25));

    if (response.statusCode < 200 || response.statusCode >= 300) {
      throw MapServiceException(_extractErrorMessage(response));
    }

    final decoded = jsonDecode(response.body);

    if (decoded is! Map<String, dynamic>) {
      throw const MapServiceException(
        'Invalid response received from Routes API.',
      );
    }

    final routes = decoded['routes'];

    if (routes is! List || routes.isEmpty) {
      throw const MapServiceException(
        'No driving route was found for this destination.',
      );
    }

    final firstRoute = routes.first;

    if (firstRoute is! Map<String, dynamic>) {
      throw const MapServiceException(
        'Invalid route information received.',
      );
    }

    final distanceMeters = _readInteger(firstRoute['distanceMeters']);
    final duration = _parseDuration(firstRoute['duration']?.toString());

    final routePolyline = _readEncodedPolyline(firstRoute['polyline']);

    if (routePolyline.isEmpty) {
      throw const MapServiceException('Route polyline was unavailable.');
    }

    final routePoints = decodePolyline(routePolyline);

    if (routePoints.isEmpty) {
      throw const MapServiceException('Unable to decode the route.');
    }

    return MapRouteResult(
      distanceMeters: distanceMeters,
      duration: duration,
      polylinePoints: routePoints,
      navigationSteps: _parseNavigationSteps(firstRoute['legs']),
    );
  }

  List<RouteNavigationStep> _parseNavigationSteps(dynamic legsData) {
    if (legsData is! List) {
      return const [];
    }

    final result = <RouteNavigationStep>[];

    for (final legData in legsData) {
      if (legData is! Map<String, dynamic>) {
        continue;
      }

      final stepsData = legData['steps'];

      if (stepsData is! List) {
        continue;
      }

      for (final stepData in stepsData) {
        if (stepData is! Map<String, dynamic>) {
          continue;
        }

        final instructionData = stepData['navigationInstruction'];
        final instructionMap = instructionData is Map<String, dynamic>
            ? instructionData
            : const <String, dynamic>{};

        final instruction =
            instructionMap['instructions']?.toString().trim() ?? '';

        final maneuver =
            instructionMap['maneuver']?.toString().trim() ?? 'STRAIGHT';

        final startLocation = _readLatLng(stepData['startLocation']);
        final endLocation = _readLatLng(stepData['endLocation']);

        if (startLocation == null || endLocation == null) {
          continue;
        }

        final encodedStepPolyline =
        _readEncodedPolyline(stepData['polyline']);

        result.add(
          RouteNavigationStep(
            distanceMeters: _readInteger(stepData['distanceMeters']),
            duration: _parseDuration(
              stepData['staticDuration']?.toString(),
            ),
            maneuver: maneuver,
            instruction: instruction.isEmpty
                ? _fallbackInstruction(maneuver)
                : instruction,
            startLocation: startLocation,
            endLocation: endLocation,
            polylinePoints: encodedStepPolyline.isEmpty
                ? const []
                : decodePolyline(encodedStepPolyline),
          ),
        );
      }
    }

    return result;
  }

  LatLng? _readLatLng(dynamic locationData) {
    if (locationData is! Map<String, dynamic>) {
      return null;
    }

    final latLngData = locationData['latLng'];

    if (latLngData is! Map<String, dynamic>) {
      return null;
    }

    final latitude = _readDouble(latLngData['latitude']);
    final longitude = _readDouble(latLngData['longitude']);

    if (latitude == null || longitude == null) {
      return null;
    }

    return LatLng(latitude, longitude);
  }

  String _readEncodedPolyline(dynamic polylineData) {
    if (polylineData is! Map<String, dynamic>) {
      return '';
    }

    return polylineData['encodedPolyline']?.toString() ?? '';
  }

  String _fallbackInstruction(String maneuver) {
    switch (maneuver) {
      case 'TURN_LEFT':
        return 'Turn left';
      case 'TURN_RIGHT':
        return 'Turn right';
      case 'TURN_SLIGHT_LEFT':
        return 'Keep slightly left';
      case 'TURN_SLIGHT_RIGHT':
        return 'Keep slightly right';
      case 'TURN_SHARP_LEFT':
        return 'Make a sharp left';
      case 'TURN_SHARP_RIGHT':
        return 'Make a sharp right';
      case 'UTURN_LEFT':
      case 'UTURN_RIGHT':
        return 'Make a U-turn';
      case 'MERGE':
        return 'Merge';
      case 'RAMP_LEFT':
        return 'Take the ramp on the left';
      case 'RAMP_RIGHT':
        return 'Take the ramp on the right';
      case 'FORK_LEFT':
        return 'Keep left at the fork';
      case 'FORK_RIGHT':
        return 'Keep right at the fork';
      case 'ROUNDABOUT_LEFT':
      case 'ROUNDABOUT_RIGHT':
        return 'Enter the roundabout';
      case 'DESTINATION':
        return 'You have arrived at your destination';
      case 'DEPART':
        return 'Start driving';
      default:
        return 'Continue straight';
    }
  }

  int _readInteger(dynamic value) {
    if (value is int) {
      return value;
    }

    if (value is num) {
      return value.round();
    }

    return int.tryParse(value?.toString() ?? '') ?? 0;
  }

  double? _readDouble(dynamic value) {
    if (value is num) {
      return value.toDouble();
    }

    return double.tryParse(value?.toString() ?? '');
  }

  Duration _parseDuration(String? value) {
    if (value == null || value.isEmpty) {
      return Duration.zero;
    }

    final secondsValue = value.endsWith('s')
        ? value.substring(0, value.length - 1)
        : value;

    final seconds = double.tryParse(secondsValue) ?? 0;

    return Duration(milliseconds: (seconds * 1000).round());
  }

  String _extractErrorMessage(http.Response response) {
    try {
      final decoded = jsonDecode(response.body);

      if (decoded is Map<String, dynamic>) {
        final error = decoded['error'];

        if (error is Map<String, dynamic>) {
          final message = error['message']?.toString();

          if (message != null && message.trim().isNotEmpty) {
            return message;
          }
        }
      }
    } catch (_) {
      // Return the status-code fallback below.
    }

    return 'Route request failed with status ${response.statusCode}.';
  }

  List<LatLng> decodePolyline(String encoded) {
    final points = <LatLng>[];

    var index = 0;
    var latitude = 0;
    var longitude = 0;

    while (index < encoded.length) {
      var result = 0;
      var shift = 0;
      var byte = 0;

      do {
        if (index >= encoded.length) {
          return points;
        }

        byte = encoded.codeUnitAt(index++) - 63;
        result |= (byte & 0x1F) << shift;
        shift += 5;
      } while (byte >= 0x20);

      final latitudeChange =
      (result & 1) != 0 ? ~(result >> 1) : result >> 1;

      latitude += latitudeChange;
      result = 0;
      shift = 0;

      do {
        if (index >= encoded.length) {
          return points;
        }

        byte = encoded.codeUnitAt(index++) - 63;
        result |= (byte & 0x1F) << shift;
        shift += 5;
      } while (byte >= 0x20);

      final longitudeChange =
      (result & 1) != 0 ? ~(result >> 1) : result >> 1;

      longitude += longitudeChange;

      points.add(
        LatLng(
          latitude / 100000,
          longitude / 100000,
        ),
      );
    }

    return points;
  }
}

class MapServiceException implements Exception {
  final String message;

  const MapServiceException(this.message);

  @override
  String toString() => message;
}
