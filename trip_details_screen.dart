import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';

import '../../services/trip_service.dart';
import 'edit_trip_screen.dart';

class TripDetailsScreen extends StatefulWidget {
  final String tripId;

  const TripDetailsScreen({
    super.key,
    required this.tripId,
  });

  @override
  State<TripDetailsScreen> createState() =>
      _TripDetailsScreenState();
}

class _TripDetailsScreenState extends State<TripDetailsScreen> {
  final TripService _tripService = TripService();

  bool _isLoading = true;
  Map<String, dynamic>? _trip;

  @override
  void initState() {
    super.initState();
    _loadTrip();
  }

  Future<void> _loadTrip() async {
    if (mounted) {
      setState(() {
        _isLoading = true;
      });
    }

    try {
      final snapshot = await _tripService.getTrip(widget.tripId);

      if (!mounted) return;

      setState(() {
        _trip = snapshot.exists ? snapshot.data() : null;
        _isLoading = false;
      });
    } catch (error) {
      if (!mounted) return;

      setState(() {
        _isLoading = false;
      });

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Unable to load trip: $error'),
          backgroundColor: Theme.of(context).colorScheme.error,
          behavior: SnackBarBehavior.floating,
        ),
      );
    }
  }

  String _text(
      dynamic value, [
        String fallback = 'Not provided',
      ]) {
    final result = value?.toString().trim() ?? '';

    return result.isEmpty ? fallback : result;
  }

  double _number(dynamic value) {
    if (value is num) {
      return value.toDouble();
    }

    return double.tryParse(value?.toString() ?? '') ?? 0;
  }

  String _formatNumber(double value) {
    if (value == value.roundToDouble()) {
      return value.toStringAsFixed(0);
    }

    return value.toStringAsFixed(1);
  }

  String _formatCurrency(dynamic value) {
    return '₹${_number(value).toStringAsFixed(0)}';
  }

  String _formatDate(dynamic value) {
    if (value is! Timestamp) {
      return 'Date unavailable';
    }

    final date = value.toDate();
    final day = date.day.toString().padLeft(2, '0');
    final month = date.month.toString().padLeft(2, '0');

    return '$day/$month/${date.year}';
  }

  String _formatDateTime(dynamic value) {
    if (value is! Timestamp) {
      return 'Not available';
    }

    final date = value.toDate();
    final day = date.day.toString().padLeft(2, '0');
    final month = date.month.toString().padLeft(2, '0');
    final hour = date.hour % 12 == 0 ? 12 : date.hour % 12;
    final minute = date.minute.toString().padLeft(2, '0');
    final period = date.hour >= 12 ? 'PM' : 'AM';

    return '$day/$month/${date.year} • '
        '$hour:${minute.toString().padLeft(2, '0')} $period';
  }

  String _formatDurationSeconds(dynamic value) {
    final seconds = _number(value).round();

    if (seconds <= 0) {
      return 'Not available';
    }

    final duration = Duration(seconds: seconds);
    final hours = duration.inHours;
    final minutes = duration.inMinutes.remainder(60);

    if (hours == 0) {
      return '$minutes min';
    }

    return minutes == 0
        ? '$hours hr'
        : '$hours hr $minutes min';
  }

  String _formatActualDistance(dynamic value) {
    final metres = _number(value);

    if (metres <= 0) {
      final plannedKm = _number(_trip?['totalDistance']);
      return '${_formatNumber(plannedKm)} km';
    }

    if (metres < 1000) {
      return '${metres.round()} m';
    }

    return '${(metres / 1000).toStringAsFixed(1)} km';
  }

  Color _statusColor(String status) {
    switch (status.toLowerCase()) {
      case 'upcoming':
        return Colors.orange;

      case 'active':
        return Colors.green;

      case 'completed':
        return Colors.blue;

      case 'cancelled':
        return Colors.red;

      default:
        return Colors.grey;
    }
  }

  IconData _statusIcon(String status) {
    switch (status.toLowerCase()) {
      case 'upcoming':
        return Icons.schedule_rounded;

      case 'active':
        return Icons.navigation_rounded;

      case 'completed':
        return Icons.check_circle_rounded;

      case 'cancelled':
        return Icons.cancel_rounded;

      default:
        return Icons.info_outline_rounded;
    }
  }

  double _statusProgress(String status) {
    switch (status.toLowerCase()) {
      case 'upcoming':
        return 0.20;

      case 'active':
        return 0.60;

      case 'completed':
        return 1.00;

      case 'cancelled':
        return 0.00;

      default:
        return 0.10;
    }
  }

  String _statusMessage(String status) {
    switch (status.toLowerCase()) {
      case 'upcoming':
        return 'Your journey is planned and ready to begin.';

      case 'active':
        return 'This journey is currently in progress.';

      case 'completed':
        return 'This journey has been completed successfully.';

      case 'cancelled':
        return 'This journey has been cancelled.';

      default:
        return 'Trip progress information is shown here.';
    }
  }

  Future<void> _editTrip() async {
    final result = await Navigator.push<bool>(
      context,
      MaterialPageRoute(
        builder: (_) => EditTripScreen(
          tripId: widget.tripId,
        ),
      ),
    );

    if (!mounted) return;

    if (result == true) {
      await _loadTrip();

      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Trip updated successfully'),
          behavior: SnackBarBehavior.floating,
        ),
      );
    }
  }

  Future<void> _deleteTrip() async {
    final tripName = _text(
      _trip?['tripName'],
      'this trip',
    );

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) {
        final colorScheme =
            Theme.of(dialogContext).colorScheme;

        return AlertDialog(
          icon: Icon(
            Icons.delete_outline_rounded,
            color: colorScheme.error,
          ),
          title: const Text('Delete trip?'),
          content: Text(
            'Are you sure you want to delete "$tripName"? '
                'This action cannot be undone.',
          ),
          actions: [
            TextButton(
              onPressed: () {
                Navigator.pop(dialogContext, false);
              },
              child: const Text('Cancel'),
            ),
            FilledButton(
              onPressed: () {
                Navigator.pop(dialogContext, true);
              },
              style: FilledButton.styleFrom(
                backgroundColor: colorScheme.error,
                foregroundColor: colorScheme.onError,
              ),
              child: const Text('Delete'),
            ),
          ],
        );
      },
    );

    if (confirmed != true) {
      return;
    }

    try {
      await _tripService.deleteTrip(widget.tripId);

      if (!mounted) return;

      Navigator.pop(context, true);
    } catch (error) {
      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Unable to delete trip: $error'),
          backgroundColor: Theme.of(context).colorScheme.error,
          behavior: SnackBarBehavior.floating,
        ),
      );
    }
  }

  Widget _buildHeroCard() {
    final colorScheme = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;

    final tripName = _text(
      _trip?['tripName'],
      'Unnamed Trip',
    );

    final status = _text(
      _trip?['status'],
      'Upcoming',
    );

    final startLocation = _text(
      _trip?['startLocation'],
      'Start location',
    );

    final destination = _text(
      _trip?['destination'],
      'Destination',
    );

    return Container(
      width: double.infinity,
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
            color: colorScheme.primary.withValues(alpha: 0.24),
            blurRadius: 26,
            offset: const Offset(0, 13),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                width: 66,
                height: 66,
                decoration: BoxDecoration(
                  color: colorScheme.onPrimary.withValues(
                    alpha: 0.15,
                  ),
                  borderRadius: BorderRadius.circular(21),
                ),
                child: Icon(
                  Icons.travel_explore_rounded,
                  color: colorScheme.onPrimary,
                  size: 37,
                ),
              ),
              const SizedBox(width: 15),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      tripName,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: textTheme.headlineSmall?.copyWith(
                        color: colorScheme.onPrimary,
                        fontWeight: FontWeight.w900,
                      ),
                    ),
                    const SizedBox(height: 10),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 11,
                        vertical: 7,
                      ),
                      decoration: BoxDecoration(
                        color: colorScheme.onPrimary.withValues(
                          alpha: 0.16,
                        ),
                        borderRadius: BorderRadius.circular(20),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(
                            _statusIcon(status),
                            size: 16,
                            color: colorScheme.onPrimary,
                          ),
                          const SizedBox(width: 6),
                          Text(
                            status,
                            style: TextStyle(
                              color: colorScheme.onPrimary,
                              fontWeight: FontWeight.w800,
                              fontSize: 12,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 24),
          _routeRow(
            icon: Icons.trip_origin_rounded,
            location: startLocation,
            color: colorScheme.onPrimary,
          ),
          Padding(
            padding: const EdgeInsets.only(left: 8),
            child: Container(
              width: 2,
              height: 24,
              color: colorScheme.onPrimary.withValues(
                alpha: 0.38,
              ),
            ),
          ),
          _routeRow(
            icon: Icons.location_on_rounded,
            location: destination,
            color: colorScheme.onPrimary,
          ),
          const SizedBox(height: 22),
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: colorScheme.onPrimary.withValues(
                alpha: 0.12,
              ),
              borderRadius: BorderRadius.circular(18),
            ),
            child: Text(
              _statusMessage(status),
              style: textTheme.bodyMedium?.copyWith(
                color: colorScheme.onPrimary.withValues(
                  alpha: 0.88,
                ),
                height: 1.4,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _routeRow({
    required IconData icon,
    required String location,
    required Color color,
  }) {
    return Row(
      children: [
        Icon(
          icon,
          color: color,
          size: 19,
        ),
        const SizedBox(width: 10),
        Expanded(
          child: Text(
            location,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              color: color,
              fontWeight: FontWeight.w700,
            ),
          ),
        ),
      ],
    );
  }

  Widget _sectionTitle({
    required IconData icon,
    required String title,
    required String subtitle,
  }) {
    final colorScheme = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;

    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Container(
          width: 44,
          height: 44,
          decoration: BoxDecoration(
            color: colorScheme.primaryContainer,
            borderRadius: BorderRadius.circular(14),
          ),
          child: Icon(
            icon,
            color: colorScheme.onPrimaryContainer,
          ),
        ),
        const SizedBox(width: 13),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                title,
                style: textTheme.titleMedium?.copyWith(
                  fontWeight: FontWeight.w900,
                ),
              ),
              const SizedBox(height: 3),
              Text(
                subtitle,
                style: textTheme.bodySmall?.copyWith(
                  color: colorScheme.onSurfaceVariant,
                  height: 1.4,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildScheduleCard() {
    final colorScheme = Theme.of(context).colorScheme;

    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: colorScheme.surfaceContainer,
        borderRadius: BorderRadius.circular(24),
        border: Border.all(
          color: colorScheme.outlineVariant,
        ),
      ),
      child: Row(
        children: [
          Expanded(
            child: _dateItem(
              icon: Icons.calendar_today_rounded,
              label: 'Start date',
              value: _formatDate(_trip?['startDate']),
            ),
          ),
          Container(
            width: 1,
            height: 58,
            color: colorScheme.outlineVariant,
          ),
          Expanded(
            child: _dateItem(
              icon: Icons.event_available_rounded,
              label: 'End date',
              value: _formatDate(_trip?['endDate']),
            ),
          ),
        ],
      ),
    );
  }

  Widget _dateItem({
    required IconData icon,
    required String label,
    required String value,
  }) {
    final colorScheme = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 8),
      child: Column(
        children: [
          Icon(
            icon,
            color: colorScheme.primary,
            size: 25,
          ),
          const SizedBox(height: 8),
          FittedBox(
            fit: BoxFit.scaleDown,
            child: Text(
              value,
              style: textTheme.titleSmall?.copyWith(
                fontWeight: FontWeight.w900,
              ),
            ),
          ),
          const SizedBox(height: 4),
          Text(
            label,
            style: textTheme.bodySmall?.copyWith(
              color: colorScheme.onSurfaceVariant,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildVehicleCard() {
    final colorScheme = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;

    final vehicleName = _text(
      _trip?['vehicleName'],
      'Vehicle not provided',
    );

    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: colorScheme.surfaceContainer,
        borderRadius: BorderRadius.circular(24),
        border: Border.all(
          color: colorScheme.outlineVariant,
        ),
      ),
      child: Row(
        children: [
          Container(
            width: 66,
            height: 66,
            decoration: BoxDecoration(
              color: colorScheme.primaryContainer,
              borderRadius: BorderRadius.circular(20),
            ),
            child: Icon(
              Icons.directions_car_filled_rounded,
              size: 36,
              color: colorScheme.onPrimaryContainer,
            ),
          ),
          const SizedBox(width: 15),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  vehicleName,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.w900,
                  ),
                ),
                const SizedBox(height: 5),
                Text(
                  'Selected vehicle for this journey',
                  style: textTheme.bodyMedium?.copyWith(
                    color: colorScheme.onSurfaceVariant,
                  ),
                ),
              ],
            ),
          ),
          Icon(
            Icons.verified_rounded,
            color: colorScheme.primary,
          ),
        ],
      ),
    );
  }

  Widget _metricCard({
    required IconData icon,
    required String label,
    required String value,
    required Color accent,
  }) {
    final colorScheme = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;

    return Container(
      constraints: const BoxConstraints(
        minHeight: 112,
      ),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: colorScheme.surfaceContainer,
        borderRadius: BorderRadius.circular(22),
        border: Border.all(
          color: colorScheme.outlineVariant,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 42,
            height: 42,
            decoration: BoxDecoration(
              color: accent.withValues(alpha: 0.14),
              borderRadius: BorderRadius.circular(14),
            ),
            child: Icon(
              icon,
              color: accent,
              size: 23,
            ),
          ),
          const SizedBox(height: 12),
          FittedBox(
            fit: BoxFit.scaleDown,
            alignment: Alignment.centerLeft,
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
            style: textTheme.bodySmall?.copyWith(
              color: colorScheme.onSurfaceVariant,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildCostGrid() {
    final distance = _number(_trip?['totalDistance']);
    final fuelCost = _trip?['estimatedFuelCost'];
    final totalExpense = _trip?['estimatedExpense'];

    return LayoutBuilder(
      builder: (context, constraints) {
        final width = (constraints.maxWidth - 12) / 2;

        return Wrap(
          spacing: 12,
          runSpacing: 12,
          children: [
            SizedBox(
              width: width,
              child: _metricCard(
                icon: Icons.route_rounded,
                label: 'Distance',
                value: '${_formatNumber(distance)} km',
                accent: Colors.orange,
              ),
            ),
            SizedBox(
              width: width,
              child: _metricCard(
                icon: Icons.local_gas_station_rounded,
                label: 'Fuel cost',
                value: _formatCurrency(fuelCost),
                accent: Colors.green,
              ),
            ),
            SizedBox(
              width: width,
              child: _metricCard(
                icon: Icons.account_balance_wallet_rounded,
                label: 'Total expense',
                value: _formatCurrency(totalExpense),
                accent: Colors.purple,
              ),
            ),
            SizedBox(
              width: width,
              child: _metricCard(
                icon: Icons.calculate_rounded,
                label: 'Cost per km',
                value: distance > 0
                    ? '₹${(_number(totalExpense) / distance).toStringAsFixed(2)}'
                    : '₹0.00',
                accent: Colors.blue,
              ),
            ),
          ],
        );
      },
    );
  }


  Widget _buildActualAnalytics() {
    final colorScheme = Theme.of(context).colorScheme;

    final actualDistance =
    _formatActualDistance(_trip?['actualDistanceMeters']);
    final actualDuration =
    _formatDurationSeconds(_trip?['actualDurationSeconds']);
    final averageSpeed =
    _number(_trip?['averageSpeedKmh']);
    final maximumSpeed =
    _number(_trip?['maximumSpeedKmh']);

    return Column(
      children: [
        LayoutBuilder(
          builder: (context, constraints) {
            final width = (constraints.maxWidth - 12) / 2;

            return Wrap(
              spacing: 12,
              runSpacing: 12,
              children: [
                SizedBox(
                  width: width,
                  child: _metricCard(
                    icon: Icons.route_rounded,
                    label: 'Actual distance',
                    value: actualDistance,
                    accent: Colors.blue,
                  ),
                ),
                SizedBox(
                  width: width,
                  child: _metricCard(
                    icon: Icons.timer_outlined,
                    label: 'Actual duration',
                    value: actualDuration,
                    accent: Colors.teal,
                  ),
                ),
                SizedBox(
                  width: width,
                  child: _metricCard(
                    icon: Icons.speed_rounded,
                    label: 'Average speed',
                    value:
                    '${averageSpeed.toStringAsFixed(0)} km/h',
                    accent: Colors.orange,
                  ),
                ),
                SizedBox(
                  width: width,
                  child: _metricCard(
                    icon: Icons.rocket_launch_outlined,
                    label: 'Maximum speed',
                    value:
                    '${maximumSpeed.toStringAsFixed(0)} km/h',
                    accent: Colors.red,
                  ),
                ),
              ],
            );
          },
        ),
        const SizedBox(height: 14),
        Container(
          width: double.infinity,
          padding: const EdgeInsets.all(17),
          decoration: BoxDecoration(
            color: colorScheme.primaryContainer,
            borderRadius: BorderRadius.circular(22),
          ),
          child: Row(
            children: [
              Icon(
                Icons.flag_circle_rounded,
                color: colorScheme.onPrimaryContainer,
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment:
                  CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Completed on',
                      style: TextStyle(
                        color:
                        colorScheme.onPrimaryContainer,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      _formatDateTime(
                        _trip?['completedAt'],
                      ),
                      style: TextStyle(
                        color:
                        colorScheme.onPrimaryContainer,
                        fontWeight: FontWeight.w900,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildProgressCard() {
    final colorScheme = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;

    final status = _text(
      _trip?['status'],
      'Upcoming',
    );

    final progress = _statusProgress(status);
    final accent = _statusColor(status);

    return Container(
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
          Row(
            children: [
              Icon(
                _statusIcon(status),
                color: accent,
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  status,
                  style: textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.w900,
                  ),
                ),
              ),
              Text(
                '${(progress * 100).round()}%',
                style: TextStyle(
                  color: accent,
                  fontWeight: FontWeight.w900,
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          ClipRRect(
            borderRadius: BorderRadius.circular(20),
            child: LinearProgressIndicator(
              value: progress,
              minHeight: 10,
              backgroundColor:
              colorScheme.surfaceContainerHighest,
              valueColor: AlwaysStoppedAnimation<Color>(
                accent,
              ),
            ),
          ),
          const SizedBox(height: 12),
          Align(
            alignment: Alignment.centerLeft,
            child: Text(
              _statusMessage(status),
              style: textTheme.bodyMedium?.copyWith(
                color: colorScheme.onSurfaceVariant,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildActionButtons() {
    final colorScheme = Theme.of(context).colorScheme;

    return Row(
      children: [
        Expanded(
          child: SizedBox(
            height: 54,
            child: FilledButton.icon(
              onPressed: _editTrip,
              icon: const Icon(Icons.edit_outlined),
              label: const Text(
                'Edit Trip',
                style: TextStyle(
                  fontWeight: FontWeight.w800,
                ),
              ),
            ),
          ),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: SizedBox(
            height: 54,
            child: OutlinedButton.icon(
              onPressed: _deleteTrip,
              icon: const Icon(
                Icons.delete_outline_rounded,
              ),
              label: const Text(
                'Delete',
                style: TextStyle(
                  fontWeight: FontWeight.w800,
                ),
              ),
              style: OutlinedButton.styleFrom(
                foregroundColor: colorScheme.error,
                side: BorderSide(
                  color: colorScheme.error,
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    if (_isLoading) {
      return const Scaffold(
        body: Center(
          child: CircularProgressIndicator(),
        ),
      );
    }

    if (_trip == null) {
      return Scaffold(
        appBar: AppBar(
          title: const Text('Trip Details'),
        ),
        body: Center(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(
                Icons.route_outlined,
                size: 72,
              ),
              const SizedBox(height: 18),
              Text(
                'Trip not found',
                style: Theme.of(context)
                    .textTheme
                    .titleLarge
                    ?.copyWith(
                  fontWeight: FontWeight.w900,
                ),
              ),
              const SizedBox(height: 20),
              FilledButton(
                onPressed: () {
                  Navigator.pop(context);
                },
                child: const Text('Go Back'),
              ),
            ],
          ),
        ),
      );
    }

    return Scaffold(
      appBar: AppBar(
        title: const Text('Trip Details'),
        actions: [
          IconButton(
            tooltip: 'Refresh',
            onPressed: _loadTrip,
            icon: const Icon(
              Icons.refresh_rounded,
            ),
          ),
        ],
      ),
      body: RefreshIndicator(
        onRefresh: _loadTrip,
        child: ListView(
          physics: const AlwaysScrollableScrollPhysics(),
          padding: const EdgeInsets.fromLTRB(
            18,
            16,
            18,
            34,
          ),
          children: [
            _buildHeroCard(),
            const SizedBox(height: 28),

            _sectionTitle(
              icon: Icons.calendar_month_outlined,
              title: 'Trip schedule',
              subtitle: 'Start and end dates for this journey.',
            ),
            const SizedBox(height: 15),
            _buildScheduleCard(),

            const SizedBox(height: 28),

            _sectionTitle(
              icon: Icons.directions_car_outlined,
              title: 'Selected vehicle',
              subtitle: 'Vehicle assigned to this journey.',
            ),
            const SizedBox(height: 15),
            _buildVehicleCard(),

            const SizedBox(height: 28),

            _sectionTitle(
              icon: Icons.analytics_outlined,
              title: 'Trip summary',
              subtitle: 'Distance and estimated costs.',
            ),
            const SizedBox(height: 15),
            _buildCostGrid(),

            const SizedBox(height: 28),

            if (_text(_trip?['status'], '').toLowerCase() ==
                'completed') ...[
              _sectionTitle(
                icon: Icons.query_stats_rounded,
                title: 'Actual trip analytics',
                subtitle:
                'Recorded values from live navigation.',
              ),
              const SizedBox(height: 15),
              _buildActualAnalytics(),
              const SizedBox(height: 28),
            ],

            _sectionTitle(
              icon: Icons.timeline_rounded,
              title: 'Trip progress',
              subtitle: 'Progress based on the current status.',
            ),
            const SizedBox(height: 15),
            _buildProgressCard(),

            const SizedBox(height: 26),
            _buildActionButtons(),
          ],
        ),
      ),
    );
  }
}