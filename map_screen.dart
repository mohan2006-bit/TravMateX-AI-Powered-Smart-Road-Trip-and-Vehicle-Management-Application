import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:geolocator/geolocator.dart';
import 'package:google_maps_flutter/google_maps_flutter.dart';
import 'package:uuid/uuid.dart';

import '../active_trip/active_trip_screen.dart';
import '../trip/create_trip_screen.dart';
import 'location_service.dart';
import 'map_service.dart';
import 'place_search_service.dart';

class MapScreen extends StatefulWidget {
  const MapScreen({super.key});

  @override
  State<MapScreen> createState() => _MapScreenState();
}

class _MapScreenState extends State<MapScreen> {
  static const CameraPosition _defaultCamera =
  CameraPosition(
    target: LatLng(13.0827, 80.2707),
    zoom: 11,
  );

  static const String _routesApiKey =
  String.fromEnvironment(
    'GOOGLE_ROUTES_API_KEY',
  );

  static const String _placesApiKey =
  String.fromEnvironment(
    'GOOGLE_PLACES_API_KEY',
  );

  final LocationService _locationService =
  LocationService();

  final TextEditingController _searchController =
  TextEditingController();

  final FocusNode _searchFocusNode = FocusNode();

  final Uuid _uuid = const Uuid();

  late final MapService _mapService;
  late final PlaceSearchService _placeSearchService;

  GoogleMapController? _mapController;

  Timer? _searchDebounce;

  Position? _currentPosition;
  PlaceDetailsResult? _selectedPlace;
  MapRouteResult? _routeResult;

  List<PlaceSuggestion> _suggestions = [];

  bool _isLoadingLocation = true;
  bool _isSearching = false;
  bool _isSelectingPlace = false;
  bool _isCalculatingRoute = false;
  bool _isMapReady = false;
  bool _showTraffic = false;
  bool _showSuggestions = false;

  String? _locationError;
  String? _searchError;
  String? _routeError;
  String _sessionToken = '';

  MapType _mapType = MapType.normal;

  @override
  void initState() {
    super.initState();

    _mapService = const MapService(
      apiKey: _routesApiKey,
    );

    _placeSearchService = const PlaceSearchService(
      apiKey: _placesApiKey,
    );

    _startSearchSession();
    _loadCurrentLocation();

    _searchFocusNode.addListener(
      _handleSearchFocusChanged,
    );
  }

  @override
  void dispose() {
    _searchDebounce?.cancel();
    _searchFocusNode.removeListener(
      _handleSearchFocusChanged,
    );
    _searchFocusNode.dispose();
    _searchController.dispose();
    _mapController?.dispose();

    super.dispose();
  }

  LatLng? get _origin {
    final position = _currentPosition;

    if (position == null) {
      return null;
    }

    return LatLng(
      position.latitude,
      position.longitude,
    );
  }

  LatLng? get _destination {
    return _selectedPlace?.location;
  }

  Set<Marker> get _markers {
    final markers = <Marker>{};
    final origin = _origin;
    final selectedPlace = _selectedPlace;

    if (origin != null) {
      markers.add(
        Marker(
          markerId: const MarkerId('origin'),
          position: origin,
          icon: BitmapDescriptor.defaultMarkerWithHue(
            BitmapDescriptor.hueAzure,
          ),
          infoWindow: const InfoWindow(
            title: 'Current Location',
            snippet: 'Route starting point',
          ),
        ),
      );
    }

    if (selectedPlace != null) {
      markers.add(
        Marker(
          markerId: const MarkerId('destination'),
          position: selectedPlace.location,
          icon: BitmapDescriptor.defaultMarkerWithHue(
            BitmapDescriptor.hueRed,
          ),
          infoWindow: InfoWindow(
            title: selectedPlace.name,
            snippet: selectedPlace.address,
          ),
        ),
      );
    }

    return markers;
  }

  Set<Polyline> get _polylines {
    final route = _routeResult;

    if (route == null ||
        route.polylinePoints.isEmpty) {
      return {};
    }

    return {
      Polyline(
        polylineId: const PolylineId(
          'driving_route',
        ),
        points: route.polylinePoints,
        width: 6,
        color: Theme.of(context).colorScheme.primary,
        startCap: Cap.roundCap,
        endCap: Cap.roundCap,
        jointType: JointType.round,
      ),
    };
  }

  void _startSearchSession() {
    _sessionToken = _uuid.v4();
  }

  void _handleSearchFocusChanged() {
    if (!mounted) return;

    if (_searchFocusNode.hasFocus &&
        _searchController.text.trim().length >= 2) {
      setState(() {
        _showSuggestions = true;
      });
    }
  }

  Future<void> _loadCurrentLocation() async {
    setState(() {
      _isLoadingLocation = true;
      _locationError = null;
    });

    try {
      final position =
      await _locationService.getCurrentPosition();

      if (!mounted) return;

      setState(() {
        _currentPosition = position;
        _isLoadingLocation = false;
      });

      await _moveToCurrentLocation();
    } on LocationServiceDisabledException {
      if (!mounted) return;

      setState(() {
        _isLoadingLocation = false;
        _locationError =
        'Location service is switched off.';
      });
    } on LocationPermissionDeniedException catch (error) {
      if (!mounted) return;

      setState(() {
        _isLoadingLocation = false;
        _locationError = error.message;
      });
    } catch (error) {
      if (!mounted) return;

      setState(() {
        _isLoadingLocation = false;
        _locationError =
        'Unable to get your location: $error';
      });
    }
  }

  Future<void> _moveToCurrentLocation() async {
    final controller = _mapController;
    final origin = _origin;

    if (controller == null || origin == null) {
      return;
    }

    await controller.animateCamera(
      CameraUpdate.newCameraPosition(
        CameraPosition(
          target: origin,
          zoom: 16,
          tilt: 30,
        ),
      ),
    );
  }

  void _onMapCreated(
      GoogleMapController controller,
      ) {
    _mapController = controller;

    if (mounted) {
      setState(() {
        _isMapReady = true;
      });
    }

    _moveToCurrentLocation();
  }

  void _onSearchChanged(String value) {
    _searchDebounce?.cancel();

    final query = value.trim();

    if (query.length < 2) {
      setState(() {
        _suggestions = [];
        _showSuggestions = false;
        _isSearching = false;
        _searchError = null;
      });

      return;
    }

    _searchDebounce = Timer(
      const Duration(milliseconds: 450),
          () {
        _searchPlaces(query);
      },
    );
  }

  Future<void> _searchPlaces(String query) async {
    setState(() {
      _isSearching = true;
      _showSuggestions = true;
      _searchError = null;
    });

    try {
      final results =
      await _placeSearchService.autocomplete(
        input: query,
        origin: _origin,
        sessionToken: _sessionToken,
      );

      if (!mounted) return;

      if (_searchController.text.trim() != query) {
        return;
      }

      setState(() {
        _suggestions = results;
        _isSearching = false;
      });
    } on PlaceSearchException catch (error) {
      if (!mounted) return;

      setState(() {
        _isSearching = false;
        _suggestions = [];
        _searchError = error.message;
      });
    } catch (error) {
      if (!mounted) return;

      setState(() {
        _isSearching = false;
        _suggestions = [];
        _searchError =
        'Unable to search places: $error';
      });
    }
  }

  Future<void> _selectSuggestion(
      PlaceSuggestion suggestion,
      ) async {
    FocusScope.of(context).unfocus();

    setState(() {
      _isSelectingPlace = true;
      _showSuggestions = false;
      _suggestions = [];
      _searchError = null;
      _routeError = null;
      _routeResult = null;
    });

    try {
      final place =
      await _placeSearchService.getPlaceDetails(
        placeId: suggestion.placeId,
        sessionToken: _sessionToken,
      );

      if (!mounted) return;

      setState(() {
        _selectedPlace = place;
        _searchController.text = place.name;
        _isSelectingPlace = false;
      });

      _startSearchSession();

      await _moveToDestination();
      await _calculateRoute();
    } on PlaceSearchException catch (error) {
      if (!mounted) return;

      setState(() {
        _isSelectingPlace = false;
        _searchError = error.message;
      });

      _showMessage(error.message);
    } catch (error) {
      if (!mounted) return;

      setState(() {
        _isSelectingPlace = false;
        _searchError =
        'Unable to load selected place: $error';
      });

      _showMessage(
        'Unable to load the selected destination.',
      );
    }
  }

  Future<void> _moveToDestination() async {
    final controller = _mapController;
    final destination = _destination;

    if (controller == null ||
        destination == null) {
      return;
    }

    await controller.animateCamera(
      CameraUpdate.newCameraPosition(
        CameraPosition(
          target: destination,
          zoom: 15,
        ),
      ),
    );
  }

  Future<void> _calculateRoute() async {
    final origin = _origin;
    final destination = _destination;

    if (origin == null) {
      _showMessage(
        'Current location is unavailable.',
      );
      return;
    }

    if (destination == null) {
      _showMessage(
        'Search and select a destination.',
      );
      return;
    }

    setState(() {
      _isCalculatingRoute = true;
      _routeError = null;
    });

    try {
      final result =
      await _mapService.calculateDrivingRoute(
        origin: origin,
        destination: destination,
      );

      if (!mounted) return;

      setState(() {
        _routeResult = result;
        _isCalculatingRoute = false;
      });

      await _fitRouteToMap(
        result.polylinePoints,
      );
    } on MapServiceException catch (error) {
      if (!mounted) return;

      setState(() {
        _isCalculatingRoute = false;
        _routeError = error.message;
      });

      _showMessage(error.message);
    } catch (error) {
      if (!mounted) return;

      setState(() {
        _isCalculatingRoute = false;
        _routeError =
        'Unable to calculate route: $error';
      });

      _showMessage(
        'Unable to calculate the route.',
      );
    }
  }

  Future<void> _fitRouteToMap(
      List<LatLng> points,
      ) async {
    final controller = _mapController;

    if (controller == null || points.isEmpty) {
      return;
    }

    var minimumLatitude = points.first.latitude;
    var maximumLatitude = points.first.latitude;
    var minimumLongitude =
        points.first.longitude;
    var maximumLongitude =
        points.first.longitude;

    for (final point in points) {
      minimumLatitude = math.min(
        minimumLatitude,
        point.latitude,
      );

      maximumLatitude = math.max(
        maximumLatitude,
        point.latitude,
      );

      minimumLongitude = math.min(
        minimumLongitude,
        point.longitude,
      );

      maximumLongitude = math.max(
        maximumLongitude,
        point.longitude,
      );
    }

    if (minimumLatitude == maximumLatitude) {
      minimumLatitude -= 0.005;
      maximumLatitude += 0.005;
    }

    if (minimumLongitude == maximumLongitude) {
      minimumLongitude -= 0.005;
      maximumLongitude += 0.005;
    }

    final bounds = LatLngBounds(
      southwest: LatLng(
        minimumLatitude,
        minimumLongitude,
      ),
      northeast: LatLng(
        maximumLatitude,
        maximumLongitude,
      ),
    );

    await Future<void>.delayed(
      const Duration(milliseconds: 250),
    );

    if (!mounted) return;

    await controller.animateCamera(
      CameraUpdate.newLatLngBounds(
        bounds,
        75,
      ),
    );
  }

  void _clearDestination() {
    _searchDebounce?.cancel();
    _searchController.clear();
    _searchFocusNode.unfocus();

    setState(() {
      _selectedPlace = null;
      _routeResult = null;
      _routeError = null;
      _searchError = null;
      _suggestions = [];
      _showSuggestions = false;
      _isSearching = false;
      _isSelectingPlace = false;
      _isCalculatingRoute = false;
    });

    _startSearchSession();
    _moveToCurrentLocation();
  }

  void _showMessage(String message) {
    if (!mounted) return;

    ScaffoldMessenger.of(context)
        .hideCurrentSnackBar();

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        behavior: SnackBarBehavior.floating,
      ),
    );
  }

  String _formatSuggestionDistance(
      int? distanceMeters,
      ) {
    if (distanceMeters == null) {
      return '';
    }

    if (distanceMeters < 1000) {
      return '$distanceMeters m away';
    }

    return '${(distanceMeters / 1000).toStringAsFixed(1)} km away';
  }

  Future<void> _showMapTypeSelector() async {
    final selected =
    await showModalBottomSheet<MapType>(
      context: context,
      showDragHandle: true,
      builder: (sheetContext) {
        return SafeArea(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(
              18,
              4,
              18,
              24,
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  'Choose Map Type',
                  style: Theme.of(sheetContext)
                      .textTheme
                      .titleLarge
                      ?.copyWith(
                    fontWeight: FontWeight.w900,
                  ),
                ),
                const SizedBox(height: 16),
                _mapTypeTile(
                  context: sheetContext,
                  title: 'Normal',
                  subtitle: 'Standard road map',
                  icon: Icons.map_outlined,
                  type: MapType.normal,
                ),
                _mapTypeTile(
                  context: sheetContext,
                  title: 'Satellite',
                  subtitle: 'Satellite imagery',
                  icon:
                  Icons.satellite_alt_outlined,
                  type: MapType.satellite,
                ),
                _mapTypeTile(
                  context: sheetContext,
                  title: 'Terrain',
                  subtitle: 'Terrain and roads',
                  icon: Icons.terrain_outlined,
                  type: MapType.terrain,
                ),
                _mapTypeTile(
                  context: sheetContext,
                  title: 'Hybrid',
                  subtitle:
                  'Satellite imagery with roads',
                  icon: Icons.layers_outlined,
                  type: MapType.hybrid,
                ),
              ],
            ),
          ),
        );
      },
    );

    if (selected == null || !mounted) {
      return;
    }

    setState(() {
      _mapType = selected;
    });
  }

  Widget _mapTypeTile({
    required BuildContext context,
    required String title,
    required String subtitle,
    required IconData icon,
    required MapType type,
  }) {
    final selected = _mapType == type;
    final colorScheme =
        Theme.of(context).colorScheme;

    return ListTile(
      leading: CircleAvatar(
        backgroundColor: selected
            ? colorScheme.primaryContainer
            : colorScheme
            .surfaceContainerHighest,
        foregroundColor: selected
            ? colorScheme.onPrimaryContainer
            : colorScheme.onSurfaceVariant,
        child: Icon(icon),
      ),
      title: Text(
        title,
        style: const TextStyle(
          fontWeight: FontWeight.w800,
        ),
      ),
      subtitle: Text(subtitle),
      trailing: selected
          ? Icon(
        Icons.check_circle_rounded,
        color: colorScheme.primary,
      )
          : null,
      onTap: () {
        Navigator.pop(context, type);
      },
    );
  }

  Widget _buildSearchPanel() {
    final colorScheme =
        Theme.of(context).colorScheme;

    return Column(
      children: [
        Material(
          elevation: 6,
          color: colorScheme.surface,
          borderRadius: BorderRadius.circular(22),
          child: TextField(
            controller: _searchController,
            focusNode: _searchFocusNode,
            textInputAction: TextInputAction.search,
            onChanged: _onSearchChanged,
            onSubmitted: (value) {
              final query = value.trim();

              if (query.length >= 2) {
                _searchPlaces(query);
              }
            },
            decoration: InputDecoration(
              hintText: 'Where do you want to go?',
              prefixIcon: const Icon(
                Icons.search_rounded,
              ),
              suffixIcon: _isSearching ||
                  _isSelectingPlace
                  ? const Padding(
                padding: EdgeInsets.all(15),
                child: SizedBox(
                  width: 22,
                  height: 22,
                  child:
                  CircularProgressIndicator(
                    strokeWidth: 2.2,
                  ),
                ),
              )
                  : _searchController.text.isNotEmpty
                  ? IconButton(
                tooltip: 'Clear',
                onPressed: _clearDestination,
                icon: const Icon(
                  Icons.close_rounded,
                ),
              )
                  : const Icon(
                Icons.location_on_outlined,
              ),
              border: InputBorder.none,
              enabledBorder: InputBorder.none,
              focusedBorder: InputBorder.none,
              contentPadding:
              const EdgeInsets.symmetric(
                horizontal: 18,
                vertical: 18,
              ),
            ),
          ),
        ),
        if (_showSuggestions)
          _buildSuggestionsPanel(),
      ],
    );
  }

  Widget _buildSuggestionsPanel() {
    final colorScheme =
        Theme.of(context).colorScheme;
    final textTheme =
        Theme.of(context).textTheme;

    final mediaQuery = MediaQuery.of(context);
    final availableHeight = mediaQuery.size.height -
        mediaQuery.viewInsets.bottom -
        mediaQuery.padding.top -
        kToolbarHeight -
        190;

    final suggestionPanelHeight = math.max(
      140.0,
      math.min(330.0, availableHeight),
    );

    return Container(
      constraints: BoxConstraints(
        maxHeight: suggestionPanelHeight,
      ),
      margin: const EdgeInsets.only(top: 8),
      decoration: BoxDecoration(
        color: colorScheme.surface,
        borderRadius: BorderRadius.circular(22),
        border: Border.all(
          color: colorScheme.outlineVariant,
        ),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(
              alpha: 0.12,
            ),
            blurRadius: 20,
            offset: const Offset(0, 8),
          ),
        ],
      ),
      child: _isSearching
          ? const Padding(
        padding: EdgeInsets.all(28),
        child: Center(
          child: CircularProgressIndicator(),
        ),
      )
          : _searchError != null
          ? Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          children: [
            Icon(
              Icons.error_outline_rounded,
              color: colorScheme.error,
            ),
            const SizedBox(height: 8),
            Text(
              _searchError!,
              textAlign: TextAlign.center,
              style:
              textTheme.bodyMedium?.copyWith(
                color: colorScheme.error,
              ),
            ),
          ],
        ),
      )
          : _suggestions.isEmpty
          ? Padding(
        padding:
        const EdgeInsets.all(22),
        child: Text(
          'No destinations found.',
          textAlign: TextAlign.center,
          style: textTheme.bodyMedium
              ?.copyWith(
            color: colorScheme
                .onSurfaceVariant,
          ),
        ),
      )
          : ListView.separated(
        shrinkWrap: true,
        primary: false,
        keyboardDismissBehavior:
        ScrollViewKeyboardDismissBehavior.onDrag,
        padding:
        const EdgeInsets.symmetric(
          vertical: 7,
        ),
        itemCount: math.min(_suggestions.length, 5),
        separatorBuilder: (
            context,
            index,
            ) {
          return Divider(
            height: 1,
            indent: 66,
            color:
            colorScheme.outlineVariant,
          );
        },
        itemBuilder: (context, index) {
          final suggestion =
          _suggestions[index];

          final distance =
          _formatSuggestionDistance(
            suggestion.distanceMeters,
          );

          return ListTile(
            leading: CircleAvatar(
              backgroundColor:
              colorScheme
                  .primaryContainer,
              foregroundColor:
              colorScheme
                  .onPrimaryContainer,
              child: const Icon(
                Icons.place_outlined,
              ),
            ),
            title: Text(
              suggestion.mainText,
              maxLines: 1,
              overflow:
              TextOverflow.ellipsis,
              style: const TextStyle(
                fontWeight:
                FontWeight.w800,
              ),
            ),
            subtitle: Column(
              crossAxisAlignment:
              CrossAxisAlignment.start,
              children: [
                if (suggestion
                    .secondaryText
                    .isNotEmpty)
                  Text(
                    suggestion
                        .secondaryText,
                    maxLines: 2,
                    overflow: TextOverflow
                        .ellipsis,
                  ),
                if (distance.isNotEmpty)
                  Text(
                    distance,
                    style: TextStyle(
                      color: colorScheme
                          .primary,
                      fontWeight:
                      FontWeight.w700,
                    ),
                  ),
              ],
            ),
            trailing: const Icon(
              Icons
                  .north_west_rounded,
            ),
            onTap: () {
              _selectSuggestion(
                suggestion,
              );
            },
          );
        },
      ),
    );
  }

  Widget _buildMapButton({
    required IconData icon,
    required String tooltip,
    required VoidCallback onPressed,
    bool selected = false,
  }) {
    final colorScheme =
        Theme.of(context).colorScheme;

    return Material(
      elevation: 4,
      color: selected
          ? colorScheme.primaryContainer
          : colorScheme.surface,
      shape: const CircleBorder(),
      child: IconButton(
        tooltip: tooltip,
        onPressed: onPressed,
        icon: Icon(
          icon,
          color: selected
              ? colorScheme.onPrimaryContainer
              : colorScheme.onSurface,
        ),
      ),
    );
  }

  Future<void> _openStartTrip() async {
    final place = _selectedPlace;
    final route = _routeResult;

    if (place == null || route == null) {
      _showMessage(
        'Search for a destination and wait for the route to load.',
      );
      return;
    }

    final now = DateTime.now();

    final tripId = await Navigator.push<String>(
      context,
      MaterialPageRoute(
        builder: (_) => CreateTripScreen(

          initialTripName: 'Trip to ${place.name}',
          initialStartLocation: 'Current Location',
          initialDestination: place.address.isNotEmpty
              ? place.address
              : place.name,
          initialDistance: route.distanceKilometres,
          initialStartDate: now,
          initialEndDate: now,
          initialStatus: 'Active',
        ),
      ),
    );

    if (!mounted || tripId == null || tripId.isEmpty) return;

    final completed = await Navigator.push<bool>(
      context,
      MaterialPageRoute(
        builder: (_) => ActiveTripScreen(
          tripId: tripId,
          tripName: 'Trip to ${place.name}',
          destinationName: place.name,
          destination: place.location,
          initialRoutePoints: route.polylinePoints,
          initialDistanceMeters: route.distanceMeters,
          initialDuration: route.duration,
        ),
      ),
    );

    if (!mounted) return;

    if (completed == true) {
      _showMessage('Trip completed successfully.');
      _clearDestination();
    }
  }

  Widget _buildRouteSummary() {
    final colorScheme =
        Theme.of(context).colorScheme;
    final textTheme =
        Theme.of(context).textTheme;
    final route = _routeResult;
    final place = _selectedPlace;

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(17),
      decoration: BoxDecoration(
        color: colorScheme.surface,
        borderRadius: BorderRadius.circular(23),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(
              alpha: 0.13,
            ),
            blurRadius: 22,
            offset: const Offset(0, 9),
          ),
        ],
      ),
      child: _isCalculatingRoute
          ? const Row(
        children: [
          SizedBox(
            width: 25,
            height: 25,
            child: CircularProgressIndicator(
              strokeWidth: 2.5,
            ),
          ),
          SizedBox(width: 14),
          Expanded(
            child: Text(
              'Calculating the best route...',
              style: TextStyle(
                fontWeight: FontWeight.w800,
              ),
            ),
          ),
        ],
      )
          : place == null
          ? Row(
        children: [
          CircleAvatar(
            backgroundColor:
            colorScheme.primaryContainer,
            foregroundColor:
            colorScheme
                .onPrimaryContainer,
            child: const Icon(
              Icons.my_location_rounded,
            ),
          ),
          const SizedBox(width: 13),
          Expanded(
            child: Column(
              crossAxisAlignment:
              CrossAxisAlignment.start,
              children: [
                Text(
                  'Current Location',
                  style:
                  textTheme.titleMedium
                      ?.copyWith(
                    fontWeight:
                    FontWeight.w900,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  _origin == null
                      ? 'Location unavailable'
                      : '${_origin!.latitude.toStringAsFixed(5)}, '
                      '${_origin!.longitude.toStringAsFixed(5)}',
                  style: textTheme.bodySmall
                      ?.copyWith(
                    color: colorScheme
                        .onSurfaceVariant,
                  ),
                ),
              ],
            ),
          ),
          if (!_isMapReady)
            const SizedBox(
              width: 22,
              height: 22,
              child:
              CircularProgressIndicator(
                strokeWidth: 2,
              ),
            ),
        ],
      )
          : Column(
        children: [
          Row(
            children: [
              CircleAvatar(
                backgroundColor:
                colorScheme.errorContainer,
                foregroundColor:
                colorScheme
                    .onErrorContainer,
                child: const Icon(
                  Icons.location_on_rounded,
                ),
              ),
              const SizedBox(width: 13),
              Expanded(
                child: Column(
                  crossAxisAlignment:
                  CrossAxisAlignment.start,
                  children: [
                    Text(
                      place.name,
                      maxLines: 1,
                      overflow:
                      TextOverflow.ellipsis,
                      style: textTheme
                          .titleMedium
                          ?.copyWith(
                        fontWeight:
                        FontWeight.w900,
                      ),
                    ),
                    if (place.address.isNotEmpty)
                      Text(
                        place.address,
                        maxLines: 2,
                        overflow: TextOverflow
                            .ellipsis,
                        style: textTheme
                            .bodySmall
                            ?.copyWith(
                          color: colorScheme
                              .onSurfaceVariant,
                        ),
                      ),
                  ],
                ),
              ),
              IconButton(
                tooltip: 'Clear destination',
                onPressed: _clearDestination,
                icon: const Icon(
                  Icons.close_rounded,
                ),
              ),
            ],
          ),
          if (_routeError != null) ...[
            const SizedBox(height: 12),
            Text(
              _routeError!,
              style: TextStyle(
                color: colorScheme.error,
              ),
            ),
          ],
          if (route != null) ...[
            const SizedBox(height: 16),
            Row(
              children: [
                Expanded(
                  child: _routeMetric(
                    icon:
                    Icons.route_rounded,
                    label: 'Distance',
                    value: route
                        .formattedDistance,
                  ),
                ),
                Container(
                  width: 1,
                  height: 52,
                  color: colorScheme
                      .outlineVariant,
                ),
                Expanded(
                  child: _routeMetric(
                    icon:
                    Icons.schedule_rounded,
                    label: 'Travel time',
                    value: route
                        .formattedDuration,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 18),
            SizedBox(
              width: double.infinity,
              height: 54,
              child: FilledButton.icon(
                onPressed: _openStartTrip,
                icon: const Icon(
                  Icons.navigation_rounded,
                ),
                label: const Text(
                  'Start Trip',
                  style: TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }

  Widget _routeMetric({
    required IconData icon,
    required String label,
    required String value,
  }) {
    final colorScheme =
        Theme.of(context).colorScheme;
    final textTheme =
        Theme.of(context).textTheme;

    return Column(
      children: [
        Icon(
          icon,
          color: colorScheme.primary,
        ),
        const SizedBox(height: 6),
        Text(
          value,
          style: textTheme.titleMedium?.copyWith(
            fontWeight: FontWeight.w900,
          ),
        ),
        const SizedBox(height: 3),
        Text(
          label,
          style: textTheme.bodySmall?.copyWith(
            color: colorScheme.onSurfaceVariant,
          ),
        ),
      ],
    );
  }

  Widget _buildLocationError() {
    final colorScheme =
        Theme.of(context).colorScheme;

    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              Icons.location_off_outlined,
              size: 72,
              color: colorScheme.error,
            ),
            const SizedBox(height: 18),
            Text(
              _locationError ??
                  'Location is unavailable.',
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 20),
            FilledButton.icon(
              onPressed: _loadCurrentLocation,
              icon: const Icon(
                Icons.refresh_rounded,
              ),
              label: const Text('Try Again'),
            ),
            TextButton(
              onPressed:
              _locationService.openAppSettings,
              child: const Text(
                'Open App Settings',
              ),
            ),
            TextButton(
              onPressed:
              _locationService
                  .openLocationSettings,
              child: const Text(
                'Open Location Settings',
              ),
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    if (_isLoadingLocation &&
        _currentPosition == null) {
      return const Scaffold(
        body: Center(
          child: CircularProgressIndicator(),
        ),
      );
    }

    if (_locationError != null &&
        _currentPosition == null) {
      return Scaffold(
        appBar: AppBar(
          title: const Text('Explore Map'),
        ),
        body: _buildLocationError(),
      );
    }

    return Scaffold(
      resizeToAvoidBottomInset: true,
      appBar: AppBar(
        title: const Text('Explore Map'),
        actions: [
          IconButton(
            tooltip: 'Map type',
            onPressed: _showMapTypeSelector,
            icon: const Icon(
              Icons.layers_outlined,
            ),
          ),
        ],
      ),
      body: Stack(
        children: [
          Positioned.fill(
            child: GoogleMap(
              initialCameraPosition:
              _defaultCamera,
              onMapCreated: _onMapCreated,
              mapType: _mapType,
              markers: _markers,
              polylines: _polylines,
              trafficEnabled: _showTraffic,
              myLocationEnabled:
              _currentPosition != null,
              myLocationButtonEnabled: false,
              compassEnabled: true,
              zoomControlsEnabled: false,
              mapToolbarEnabled: false,
              buildingsEnabled: true,
              indoorViewEnabled: true,
              rotateGesturesEnabled: true,
              scrollGesturesEnabled: true,
              tiltGesturesEnabled: true,
              zoomGesturesEnabled: true,
              onTap: (_) {
                if (_showSuggestions) {
                  _searchFocusNode.unfocus();

                  setState(() {
                    _showSuggestions = false;
                  });
                }
              },
            ),
          ),
          SafeArea(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(
                16,
                12,
                16,
                16,
              ),
              child: Column(
                children: [
                  _buildSearchPanel(),
                  const Spacer(),
                  if (!_showSuggestions) ...[
                    Align(
                      alignment: Alignment.centerRight,
                      child: Column(
                        children: [
                          _buildMapButton(
                            icon: Icons.traffic_rounded,
                            tooltip: 'Traffic',
                            selected: _showTraffic,
                            onPressed: () {
                              setState(() {
                                _showTraffic = !_showTraffic;
                              });
                            },
                          ),
                          const SizedBox(height: 12),
                          _buildMapButton(
                            icon: Icons.layers_rounded,
                            tooltip: 'Map type',
                            onPressed: _showMapTypeSelector,
                          ),
                          const SizedBox(height: 12),
                          _buildMapButton(
                            icon: Icons.my_location_rounded,
                            tooltip: 'My location',
                            onPressed: _moveToCurrentLocation,
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 16),
                    _buildRouteSummary(),
                  ],
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}