import 'dart:convert';

import 'package:google_maps_flutter/google_maps_flutter.dart';
import 'package:http/http.dart' as http;

class PlaceSuggestion {
  final String placeId;
  final String fullText;
  final String mainText;
  final String secondaryText;
  final int? distanceMeters;

  const PlaceSuggestion({
    required this.placeId,
    required this.fullText,
    required this.mainText,
    required this.secondaryText,
    this.distanceMeters,
  });
}

class PlaceDetailsResult {
  final String placeId;
  final String name;
  final String address;
  final LatLng location;

  const PlaceDetailsResult({
    required this.placeId,
    required this.name,
    required this.address,
    required this.location,
  });
}

class PlaceSearchService {
  static const String _autocompleteEndpoint =
      'https://places.googleapis.com/v1/places:autocomplete';

  final String apiKey;

  const PlaceSearchService({
    required this.apiKey,
  });

  Future<List<PlaceSuggestion>> autocomplete({
    required String input,
    LatLng? origin,
    String? sessionToken,
  }) async {
    final query = input.trim();

    if (query.length < 2) {
      return const [];
    }

    _checkApiKey();

    final body = <String, dynamic>{
      'input': query,
      'languageCode': 'en',
      'regionCode': 'IN',
      'includedRegionCodes': ['in'],
      'includeQueryPredictions': false,
    };

    if (sessionToken != null && sessionToken.isNotEmpty) {
      body['sessionToken'] = sessionToken;
    }

    if (origin != null) {
      body['origin'] = {
        'latitude': origin.latitude,
        'longitude': origin.longitude,
      };

      body['locationBias'] = {
        'circle': {
          'center': {
            'latitude': origin.latitude,
            'longitude': origin.longitude,
          },
          'radius': 50000.0,
        },
      };
    }

    final response = await http
        .post(
      Uri.parse(_autocompleteEndpoint),
      headers: {
        'Content-Type': 'application/json',
        'X-Goog-Api-Key': apiKey,
        'X-Goog-FieldMask':
        'suggestions.placePrediction.placeId,'
            'suggestions.placePrediction.text.text,'
            'suggestions.placePrediction.structuredFormat.mainText.text,'
            'suggestions.placePrediction.structuredFormat.secondaryText.text,'
            'suggestions.placePrediction.distanceMeters',
      },
      body: jsonEncode(body),
    )
        .timeout(const Duration(seconds: 20));

    if (response.statusCode < 200 ||
        response.statusCode >= 300) {
      throw PlaceSearchException(
        _extractError(response),
      );
    }

    final decoded = jsonDecode(response.body);

    if (decoded is! Map<String, dynamic>) {
      return const [];
    }

    final suggestions = decoded['suggestions'];

    if (suggestions is! List) {
      return const [];
    }

    final results = <PlaceSuggestion>[];

    for (final suggestion in suggestions) {
      if (suggestion is! Map<String, dynamic>) {
        continue;
      }

      final prediction = suggestion['placePrediction'];

      if (prediction is! Map<String, dynamic>) {
        continue;
      }

      final placeId =
          prediction['placeId']?.toString().trim() ?? '';

      if (placeId.isEmpty) {
        continue;
      }

      final textData = prediction['text'];
      final structured = prediction['structuredFormat'];

      final fullText = textData is Map<String, dynamic>
          ? textData['text']?.toString() ?? ''
          : '';

      String mainText = '';
      String secondaryText = '';

      if (structured is Map<String, dynamic>) {
        final main = structured['mainText'];
        final secondary = structured['secondaryText'];

        if (main is Map<String, dynamic>) {
          mainText = main['text']?.toString() ?? '';
        }

        if (secondary is Map<String, dynamic>) {
          secondaryText =
              secondary['text']?.toString() ?? '';
        }
      }

      results.add(
        PlaceSuggestion(
          placeId: placeId,
          fullText: fullText,
          mainText: mainText.isEmpty
              ? fullText
              : mainText,
          secondaryText: secondaryText,
          distanceMeters: _toInt(
            prediction['distanceMeters'],
          ),
        ),
      );
    }

    return results;
  }

  Future<PlaceDetailsResult> getPlaceDetails({
    required String placeId,
    String? sessionToken,
  }) async {
    _checkApiKey();

    final uri = Uri.parse(
      'https://places.googleapis.com/v1/places/$placeId',
    ).replace(
      queryParameters: {
        'languageCode': 'en',
        'regionCode': 'IN',
        if (sessionToken != null &&
            sessionToken.isNotEmpty)
          'sessionToken': sessionToken,
      },
    );

    final response = await http
        .get(
      uri,
      headers: {
        'X-Goog-Api-Key': apiKey,
        'X-Goog-FieldMask':
        'id,displayName,formattedAddress,location',
      },
    )
        .timeout(const Duration(seconds: 20));

    if (response.statusCode < 200 ||
        response.statusCode >= 300) {
      throw PlaceSearchException(
        _extractError(response),
      );
    }

    final decoded = jsonDecode(response.body);

    if (decoded is! Map<String, dynamic>) {
      throw const PlaceSearchException(
        'Invalid place details response.',
      );
    }

    final location = decoded['location'];

    if (location is! Map<String, dynamic>) {
      throw const PlaceSearchException(
        'Selected place has no location coordinates.',
      );
    }

    final latitude = _toDouble(location['latitude']);
    final longitude = _toDouble(location['longitude']);

    final displayName = decoded['displayName'];

    final name = displayName is Map<String, dynamic>
        ? displayName['text']?.toString() ?? ''
        : '';

    return PlaceDetailsResult(
      placeId: decoded['id']?.toString() ?? placeId,
      name: name.isEmpty ? 'Destination' : name,
      address:
      decoded['formattedAddress']?.toString() ?? '',
      location: LatLng(latitude, longitude),
    );
  }

  void _checkApiKey() {
    if (apiKey.trim().isEmpty) {
      throw const PlaceSearchException(
        'Places API key is missing. Start the app with '
            '--dart-define=GOOGLE_PLACES_API_KEY=YOUR_KEY.',
      );
    }
  }

  String _extractError(http.Response response) {
    try {
      final decoded = jsonDecode(response.body);

      if (decoded is Map<String, dynamic>) {
        final error = decoded['error'];

        if (error is Map<String, dynamic>) {
          final message = error['message']?.toString();

          if (message != null &&
              message.trim().isNotEmpty) {
            return message;
          }
        }
      }
    } catch (_) {
      // Return fallback below.
    }

    return 'Places request failed '
        '(${response.statusCode}).';
  }

  int? _toInt(dynamic value) {
    if (value is int) {
      return value;
    }

    if (value is num) {
      return value.round();
    }

    return int.tryParse(value?.toString() ?? '');
  }

  double _toDouble(dynamic value) {
    if (value is num) {
      return value.toDouble();
    }

    return double.tryParse(value?.toString() ?? '') ??
        0;
  }
}

class PlaceSearchException implements Exception {
  final String message;

  const PlaceSearchException(this.message);

  @override
  String toString() => message;
}