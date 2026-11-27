import 'dart:math' as math;

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:google_maps_flutter/google_maps_flutter.dart';

import '../services/trip_service.dart';

class TripSummaryScreen extends StatefulWidget {
  final String tripId;
  final String tripName;
  final String destinationName;
  final Duration actualDuration;
  final double actualDistanceMeters;
  final double averageSpeedKmh;
  final double maximumSpeedKmh;
  final List<LatLng> routePoints;
  final LatLng? startLocation;
  final LatLng? endLocation;

  const TripSummaryScreen({
    super.key,
    required this.tripId,
    required this.tripName,
    required this.destinationName,
    required this.actualDuration,
    required this.actualDistanceMeters,
    required this.averageSpeedKmh,
    required this.maximumSpeedKmh,
    required this.routePoints,
    this.startLocation,
    this.endLocation,
  });

  @override
  State<TripSummaryScreen> createState() =>
      _TripSummaryScreenState();
}

class _TripSummaryScreenState
    extends State<TripSummaryScreen> {
  final TripService _tripService = TripService();

  Map<String, dynamic>? _tripData;
  bool _isLoading = true;
  String? _errorMessage;

  @override
  void initState() {
    super.initState();
    _loadTrip();
  }

  Future<void> _loadTrip() async {
    try {
      final snapshot =
      await _tripService.getTrip(widget.tripId);

      if (!mounted) return;

      setState(() {
        _tripData = snapshot.data();
        _isLoading = false;
      });
    } catch (error) {
      if (!mounted) return;

      setState(() {
        _isLoading = false;
        _errorMessage = error.toString();
      });
    }
  }

  String get _formattedDistance {
    if (widget.actualDistanceMeters < 1000) {
      return '${widget.actualDistanceMeters.round()} m';
    }

    return '${(widget.actualDistanceMeters / 1000).toStringAsFixed(1)} km';
  }

  String get _formattedDuration {
    final totalMinutes = widget.actualDuration.inMinutes;

    if (totalMinutes < 1) {
      return '${widget.actualDuration.inSeconds} sec';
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

  double _readDouble(String field) {
    final value = _tripData?[field];

    if (value is num) {
      return value.toDouble();
    }

    return double.tryParse(value?.toString() ?? '') ?? 0;
  }

  String _readText(
      String field, {
        String fallback = 'Not available',
      }) {
    final value = _tripData?[field]?.toString().trim();

    if (value == null || value.isEmpty) {
      return fallback;
    }

    return value;
  }

  String _formatDate() {
    final value = _tripData?['completedAt'];

    final date = value is Timestamp
        ? value.toDate()
        : DateTime.now();

    final day = date.day.toString().padLeft(2, '0');
    final month = date.month.toString().padLeft(2, '0');
    final hour = date.hour % 12 == 0 ? 12 : date.hour % 12;
    final minute = date.minute.toString().padLeft(2, '0');
    final period = date.hour >= 12 ? 'PM' : 'AM';

    return '$day/$month/${date.year} • '
        '$hour:$minute $period';
  }

  Set<Marker> get _markers {
    final markers = <Marker>{};

    final start = widget.startLocation;
    final end = widget.endLocation;

    if (start != null) {
      markers.add(
        Marker(
          markerId: const MarkerId('summary_start'),
          position: start,
          infoWindow: const InfoWindow(
            title: 'Trip start',
          ),
          icon: BitmapDescriptor.defaultMarkerWithHue(
            BitmapDescriptor.hueAzure,
          ),
        ),
      );
    }

    if (end != null) {
      markers.add(
        Marker(
          markerId: const MarkerId('summary_end'),
          position: end,
          infoWindow: InfoWindow(
            title: widget.destinationName,
          ),
          icon: BitmapDescriptor.defaultMarkerWithHue(
            BitmapDescriptor.hueRed,
          ),
        ),
      );
    }

    return markers;
  }

  Set<Polyline> get _polylines {
    if (widget.routePoints.length < 2) {
      return {};
    }

    return {
      Polyline(
        polylineId: const PolylineId('summary_route'),
        points: widget.routePoints,
        width: 6,
        color: Theme.of(context).colorScheme.primary,
        startCap: Cap.roundCap,
        endCap: Cap.roundCap,
        jointType: JointType.round,
      ),
    };
  }

  LatLng get _initialTarget {
    if (widget.routePoints.isNotEmpty) {
      return widget.routePoints.first;
    }

    return widget.startLocation ??
        widget.endLocation ??
        const LatLng(13.0827, 80.2707);
  }

  Future<void> _fitRoute(
      GoogleMapController controller,
      ) async {
    if (widget.routePoints.length < 2) {
      return;
    }

    var minLat = widget.routePoints.first.latitude;
    var maxLat = widget.routePoints.first.latitude;
    var minLng = widget.routePoints.first.longitude;
    var maxLng = widget.routePoints.first.longitude;

    for (final point in widget.routePoints) {
      minLat = math.min(minLat, point.latitude);
      maxLat = math.max(maxLat, point.latitude);
      minLng = math.min(minLng, point.longitude);
      maxLng = math.max(maxLng, point.longitude);
    }

    if (minLat == maxLat) {
      minLat -= 0.005;
      maxLat += 0.005;
    }

    if (minLng == maxLng) {
      minLng -= 0.005;
      maxLng += 0.005;
    }

    await Future<void>.delayed(
      const Duration(milliseconds: 350),
    );

    await controller.animateCamera(
      CameraUpdate.newLatLngBounds(
        LatLngBounds(
          southwest: LatLng(minLat, minLng),
          northeast: LatLng(maxLat, maxLng),
        ),
        55,
      ),
    );
  }

  Widget _metricCard({
    required IconData icon,
    required String label,
    required String value,
  }) {
    final colorScheme = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;

    return Container(
      padding: const EdgeInsets.all(15),
      decoration: BoxDecoration(
        color: colorScheme.surfaceContainer,
        borderRadius: BorderRadius.circular(21),
        border: Border.all(
          color: colorScheme.outlineVariant,
        ),
      ),
      child: Column(
        children: [
          Icon(
            icon,
            color: colorScheme.primary,
            size: 26,
          ),
          const SizedBox(height: 9),
          FittedBox(
            fit: BoxFit.scaleDown,
            child: Text(
              value,
              style: textTheme.titleLarge?.copyWith(
                fontWeight: FontWeight.w900,
              ),
            ),
          ),
          const SizedBox(height: 4),
          Text(
            label,
            textAlign: TextAlign.center,
            style: textTheme.bodySmall?.copyWith(
              color: colorScheme.onSurfaceVariant,
            ),
          ),
        ],
      ),
    );
  }

  Widget _detailRow({
    required IconData icon,
    required String label,
    required String value,
  }) {
    final colorScheme = Theme.of(context).colorScheme;

    return Padding(
      padding: const EdgeInsets.symmetric(
        vertical: 9,
      ),
      child: Row(
        children: [
          Container(
            width: 42,
            height: 42,
            decoration: BoxDecoration(
              color: colorScheme.primaryContainer,
              borderRadius: BorderRadius.circular(13),
            ),
            child: Icon(
              icon,
              color: colorScheme.onPrimaryContainer,
              size: 21,
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Text(
              label,
              style: TextStyle(
                color: colorScheme.onSurfaceVariant,
              ),
            ),
          ),
          Flexible(
            child: Text(
              value,
              textAlign: TextAlign.end,
              style: const TextStyle(
                fontWeight: FontWeight.w900,
              ),
            ),
          ),
        ],
      ),
    );
  }

  void _finish() {
    Navigator.pop(context, true);
  }

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;

    final fuelCost = _readDouble('estimatedFuelCost');
    final totalExpense = _readDouble('estimatedExpense');

    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, result) {
        if (!didPop) {
          _finish();
        }
      },
      child: Scaffold(
        appBar: AppBar(
          automaticallyImplyLeading: false,
          title: const Text('Trip Summary'),
          actions: [
            IconButton(
              tooltip: 'Done',
              onPressed: _finish,
              icon: const Icon(Icons.close_rounded),
            ),
          ],
        ),
        body: SafeArea(
          child: ListView(
            padding: const EdgeInsets.fromLTRB(
              16,
              12,
              16,
              28,
            ),
            children: [
              Container(
                padding: const EdgeInsets.all(22),
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(28),
                  gradient: LinearGradient(
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                    colors: [
                      colorScheme.primary,
                      colorScheme.secondary,
                    ],
                  ),
                  boxShadow: [
                    BoxShadow(
                      color: colorScheme.primary.withValues(
                        alpha: 0.25,
                      ),
                      blurRadius: 26,
                      offset: const Offset(0, 12),
                    ),
                  ],
                ),
                child: Column(
                  children: [
                    Container(
                      width: 74,
                      height: 74,
                      decoration: BoxDecoration(
                        color: colorScheme.onPrimary.withValues(
                          alpha: 0.16,
                        ),
                        shape: BoxShape.circle,
                      ),
                      child: Icon(
                        Icons.check_rounded,
                        color: colorScheme.onPrimary,
                        size: 45,
                      ),
                    ),
                    const SizedBox(height: 15),
                    Text(
                      'Trip Completed!',
                      textAlign: TextAlign.center,
                      style: textTheme.headlineSmall?.copyWith(
                        color: colorScheme.onPrimary,
                        fontWeight: FontWeight.w900,
                      ),
                    ),
                    const SizedBox(height: 7),
                    Text(
                      widget.tripName,
                      textAlign: TextAlign.center,
                      style: textTheme.titleMedium?.copyWith(
                        color: colorScheme.onPrimary.withValues(
                          alpha: 0.92,
                        ),
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    const SizedBox(height: 5),
                    Text(
                      _formatDate(),
                      style: textTheme.bodySmall?.copyWith(
                        color: colorScheme.onPrimary.withValues(
                          alpha: 0.78,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 20),

              ClipRRect(
                borderRadius: BorderRadius.circular(25),
                child: SizedBox(
                  height: 230,
                  child: GoogleMap(
                    initialCameraPosition: CameraPosition(
                      target: _initialTarget,
                      zoom: 13,
                    ),
                    onMapCreated: _fitRoute,
                    markers: _markers,
                    polylines: _polylines,
                    zoomControlsEnabled: false,
                    mapToolbarEnabled: false,
                    myLocationButtonEnabled: false,
                    liteModeEnabled: true,
                  ),
                ),
              ),
              const SizedBox(height: 20),

              GridView.count(
                crossAxisCount: 2,
                shrinkWrap: true,
                physics:
                const NeverScrollableScrollPhysics(),
                mainAxisSpacing: 12,
                crossAxisSpacing: 12,
                childAspectRatio: 1.12,
                children: [
                  _metricCard(
                    icon: Icons.route_rounded,
                    label: 'Distance travelled',
                    value: _formattedDistance,
                  ),
                  _metricCard(
                    icon: Icons.timer_outlined,
                    label: 'Trip duration',
                    value: _formattedDuration,
                  ),
                  _metricCard(
                    icon: Icons.speed_rounded,
                    label: 'Average speed',
                    value:
                    '${widget.averageSpeedKmh.toStringAsFixed(0)} km/h',
                  ),
                  _metricCard(
                    icon: Icons.rocket_launch_outlined,
                    label: 'Maximum speed',
                    value:
                    '${widget.maximumSpeedKmh.toStringAsFixed(0)} km/h',
                  ),
                ],
              ),
              const SizedBox(height: 20),

              Container(
                padding: const EdgeInsets.all(18),
                decoration: BoxDecoration(
                  color: colorScheme.surfaceContainer,
                  borderRadius: BorderRadius.circular(24),
                  border: Border.all(
                    color: colorScheme.outlineVariant,
                  ),
                ),
                child: Column(
                  children: [
                    _detailRow(
                      icon: Icons.trip_origin_rounded,
                      label: 'Started from',
                      value: _readText(
                        'startLocation',
                        fallback: 'Current Location',
                      ),
                    ),
                    const Divider(height: 1),
                    _detailRow(
                      icon: Icons.location_on_rounded,
                      label: 'Destination',
                      value: widget.destinationName,
                    ),
                    const Divider(height: 1),
                    _detailRow(
                      icon:
                      Icons.directions_car_filled_rounded,
                      label: 'Vehicle',
                      value: _readText('vehicleName'),
                    ),
                    const Divider(height: 1),
                    _detailRow(
                      icon: Icons.local_gas_station_rounded,
                      label: 'Estimated fuel cost',
                      value: '₹${fuelCost.toStringAsFixed(0)}',
                    ),
                    const Divider(height: 1),
                    _detailRow(
                      icon:
                      Icons.account_balance_wallet_outlined,
                      label: 'Estimated expense',
                      value:
                      '₹${totalExpense.toStringAsFixed(0)}',
                    ),
                  ],
                ),
              ),

              if (_isLoading) ...[
                const SizedBox(height: 18),
                const Center(
                  child: CircularProgressIndicator(),
                ),
              ],

              if (_errorMessage != null) ...[
                const SizedBox(height: 14),
                Text(
                  'Some saved trip details could not be loaded.',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    color: colorScheme.error,
                  ),
                ),
              ],

              const SizedBox(height: 22),
              SizedBox(
                height: 56,
                child: FilledButton.icon(
                  onPressed: _finish,
                  icon: const Icon(Icons.done_rounded),
                  label: const Text(
                    'Done',
                    style: TextStyle(
                      fontWeight: FontWeight.w900,
                      fontSize: 16,
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
