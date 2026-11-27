import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';

import '../../services/trip_service.dart';
import 'create_trip_screen.dart';
import 'trip_details_screen.dart';

class TripListScreen extends StatefulWidget {
  const TripListScreen({super.key});

  @override
  State<TripListScreen> createState() => _TripListScreenState();
}

class _TripListScreenState extends State<TripListScreen> {
  final TripService _tripService = TripService();
  final TextEditingController _searchController =
  TextEditingController();

  String _searchText = '';
  String _selectedStatus = 'All';

  final List<String> _statusFilters = const [
    'All',
    'Upcoming',
    'Active',
    'Completed',
    'Cancelled',
  ];

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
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
    final amount = _number(value);

    return '₹${amount.toStringAsFixed(0)}';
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

  String _formatDurationSeconds(dynamic value) {
    final seconds = _number(value).round();

    if (seconds <= 0) {
      return '0 min';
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

  double _displayDistanceKm(
      Map<String, dynamic> trip,
      ) {
    final status =
    _text(trip['status'], '').toLowerCase();

    if (status == 'completed') {
      final actualMetres =
      _number(trip['actualDistanceMeters']);

      if (actualMetres > 0) {
        return actualMetres / 1000;
      }
    }

    return _number(trip['totalDistance']);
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

  bool _matchesSearch(Map<String, dynamic> trip) {
    final search = _searchText.trim().toLowerCase();

    if (search.isEmpty) {
      return true;
    }

    final combinedText = [
      trip['tripName'],
      trip['startLocation'],
      trip['destination'],
      trip['vehicleName'],
      trip['status'],
    ].map((value) {
      return value?.toString().toLowerCase() ?? '';
    }).join(' ');

    return combinedText.contains(search);
  }

  bool _matchesStatus(Map<String, dynamic> trip) {
    if (_selectedStatus == 'All') {
      return true;
    }

    final status = _text(
      trip['status'],
      '',
    ).toLowerCase();

    return status == _selectedStatus.toLowerCase();
  }

  Future<void> _openCreateTrip() async {
    final result = await Navigator.push<bool>(
      context,
      MaterialPageRoute(
        builder: (_) => const CreateTripScreen(),
      ),
    );

    if (!mounted) return;

    if (result == true) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Trip created successfully'),
          behavior: SnackBarBehavior.floating,
        ),
      );
    }
  }

  Future<void> _openTripDetails(String tripId) async {
    if (tripId.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Unable to open this trip'),
          behavior: SnackBarBehavior.floating,
        ),
      );

      return;
    }

    await Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => TripDetailsScreen(
          tripId: tripId,
        ),
      ),
    );
  }

  Future<void> _deleteTrip({
    required String tripId,
    required String tripName,
  }) async {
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
      await _tripService.deleteTrip(tripId);

      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('$tripName deleted'),
          behavior: SnackBarBehavior.floating,
        ),
      );
    } catch (error) {
      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            'Unable to delete trip: $error',
          ),
          backgroundColor:
          Theme.of(context).colorScheme.error,
          behavior: SnackBarBehavior.floating,
        ),
      );
    }
  }

  Widget _buildHeroCard({
    required int tripCount,
    required double totalDistance,
    required double totalExpense,
  }) {
    final colorScheme = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;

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
            color: colorScheme.primary.withValues(
              alpha: 0.24,
            ),
            blurRadius: 26,
            offset: const Offset(0, 13),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment:
                  CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Your Journeys',
                      style:
                      textTheme.headlineSmall?.copyWith(
                        color: colorScheme.onPrimary,
                        fontWeight: FontWeight.w900,
                      ),
                    ),
                    const SizedBox(height: 7),
                    Text(
                      'Plan, manage and track every road trip.',
                      style: textTheme.bodyMedium?.copyWith(
                        color: colorScheme.onPrimary
                            .withValues(alpha: 0.84),
                      ),
                    ),
                  ],
                ),
              ),
              Container(
                width: 76,
                height: 76,
                decoration: BoxDecoration(
                  color: colorScheme.onPrimary.withValues(
                    alpha: 0.15,
                  ),
                  shape: BoxShape.circle,
                ),
                child: Icon(
                  Icons.route_rounded,
                  color: colorScheme.onPrimary,
                  size: 41,
                ),
              ),
            ],
          ),
          const SizedBox(height: 22),
          Row(
            children: [
              Expanded(
                child: _heroStat(
                  icon: Icons.luggage_rounded,
                  value: tripCount.toString(),
                  label: 'Trips',
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: _heroStat(
                  icon: Icons.map_outlined,
                  value:
                  '${_formatNumber(totalDistance)} km',
                  label: 'Distance',
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: _heroStat(
                  icon:
                  Icons.account_balance_wallet_outlined,
                  value:
                  '₹${totalExpense.toStringAsFixed(0)}',
                  label: 'Expense',
                ),
              ),
            ],
          ),
          const SizedBox(height: 20),
          SizedBox(
            width: double.infinity,
            child: FilledButton.icon(
              onPressed: _openCreateTrip,
              style: FilledButton.styleFrom(
                backgroundColor: colorScheme.onPrimary,
                foregroundColor: colorScheme.primary,
                padding: const EdgeInsets.symmetric(
                  vertical: 13,
                ),
              ),
              icon: const Icon(
                Icons.add_road_rounded,
              ),
              label: const Text(
                'Plan New Trip',
                style: TextStyle(
                  fontWeight: FontWeight.w800,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _heroStat({
    required IconData icon,
    required String value,
    required String label,
  }) {
    final colorScheme = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;

    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: 10,
        vertical: 12,
      ),
      decoration: BoxDecoration(
        color: colorScheme.onPrimary.withValues(
          alpha: 0.13,
        ),
        borderRadius: BorderRadius.circular(18),
      ),
      child: Column(
        children: [
          Icon(
            icon,
            color: colorScheme.onPrimary,
            size: 21,
          ),
          const SizedBox(height: 7),
          FittedBox(
            fit: BoxFit.scaleDown,
            child: Text(
              value,
              style: textTheme.titleSmall?.copyWith(
                color: colorScheme.onPrimary,
                fontWeight: FontWeight.w900,
              ),
            ),
          ),
          const SizedBox(height: 2),
          Text(
            label,
            style: textTheme.bodySmall?.copyWith(
              color: colorScheme.onPrimary.withValues(
                alpha: 0.74,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSearchField() {
    return TextField(
      controller: _searchController,
      textInputAction: TextInputAction.search,
      decoration: InputDecoration(
        hintText:
        'Search trip, destination or vehicle',
        prefixIcon: const Icon(
          Icons.search_rounded,
        ),
        suffixIcon: _searchText.isEmpty
            ? null
            : IconButton(
          tooltip: 'Clear search',
          onPressed: () {
            _searchController.clear();

            setState(() {
              _searchText = '';
            });
          },
          icon: const Icon(
            Icons.close_rounded,
          ),
        ),
      ),
      onChanged: (value) {
        setState(() {
          _searchText = value;
        });
      },
    );
  }

  Widget _buildStatusFilters() {
    return SizedBox(
      height: 42,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        itemCount: _statusFilters.length,
        separatorBuilder: (_, _) {
          return const SizedBox(width: 9);
        },
        itemBuilder: (context, index) {
          final status = _statusFilters[index];

          return FilterChip(
            selected: _selectedStatus == status,
            label: Text(status),
            avatar: status == 'All'
                ? null
                : Icon(
              _statusIcon(status),
              size: 17,
            ),
            onSelected: (_) {
              setState(() {
                _selectedStatus = status;
              });
            },
          );
        },
      ),
    );
  }

  Widget _buildTripCard(
      Map<String, dynamic> trip,
      ) {
    final colorScheme = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;

    final tripId = _text(
      trip['id'],
      '',
    );

    final tripName = _text(
      trip['tripName'],
      'Unnamed Trip',
    );

    final startLocation = _text(
      trip['startLocation'],
      'Start location',
    );

    final destination = _text(
      trip['destination'],
      'Destination',
    );

    final vehicleName = _text(
      trip['vehicleName'],
      'Vehicle not selected',
    );

    final status = _text(
      trip['status'],
      'Upcoming',
    );

    final distance = _displayDistanceKm(trip);

    final isCompleted =
        status.toLowerCase() == 'completed';

    final actualDuration = _formatDurationSeconds(
      trip['actualDurationSeconds'],
    );

    final averageSpeed =
    _number(trip['averageSpeedKmh']);

    final maximumSpeed =
    _number(trip['maximumSpeedKmh']);

    final fuelCost = _formatCurrency(
      trip['estimatedFuelCost'],
    );

    final totalExpense = _formatCurrency(
      trip['estimatedExpense'],
    );

    final accent = _statusColor(status);

    return Container(
      margin: const EdgeInsets.only(bottom: 16),
      decoration: BoxDecoration(
        color: colorScheme.surfaceContainer,
        borderRadius: BorderRadius.circular(27),
        border: Border.all(
          color: colorScheme.outlineVariant,
        ),
      ),
      child: InkWell(
        onTap: () {
          _openTripDetails(tripId);
        },
        borderRadius: BorderRadius.circular(27),
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(
                18,
                18,
                10,
                16,
              ),
              child: Row(
                crossAxisAlignment:
                CrossAxisAlignment.start,
                children: [
                  Container(
                    width: 60,
                    height: 60,
                    decoration: BoxDecoration(
                      color: accent.withValues(
                        alpha: 0.14,
                      ),
                      borderRadius:
                      BorderRadius.circular(19),
                    ),
                    child: Icon(
                      Icons.travel_explore_rounded,
                      color: accent,
                      size: 33,
                    ),
                  ),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Column(
                      crossAxisAlignment:
                      CrossAxisAlignment.start,
                      children: [
                        Text(
                          tripName,
                          maxLines: 1,
                          overflow:
                          TextOverflow.ellipsis,
                          style:
                          textTheme.titleLarge?.copyWith(
                            fontWeight:
                            FontWeight.w900,
                          ),
                        ),
                        const SizedBox(height: 8),
                        _statusBadge(
                          status: status,
                          accent: accent,
                        ),
                      ],
                    ),
                  ),
                  PopupMenuButton<String>(
                    tooltip: 'Trip options',
                    onSelected: (value) {
                      if (value == 'view') {
                        _openTripDetails(tripId);
                      }

                      if (value == 'delete') {
                        _deleteTrip(
                          tripId: tripId,
                          tripName: tripName,
                        );
                      }
                    },
                    itemBuilder: (_) {
                      return const [
                        PopupMenuItem(
                          value: 'view',
                          child: Row(
                            children: [
                              Icon(
                                Icons
                                    .visibility_outlined,
                              ),
                              SizedBox(width: 10),
                              Text('View details'),
                            ],
                          ),
                        ),
                        PopupMenuItem(
                          value: 'delete',
                          child: Row(
                            children: [
                              Icon(
                                Icons
                                    .delete_outline_rounded,
                              ),
                              SizedBox(width: 10),
                              Text('Delete trip'),
                            ],
                          ),
                        ),
                      ];
                    },
                  ),
                ],
              ),
            ),
            Padding(
              padding: const EdgeInsets.symmetric(
                horizontal: 18,
              ),
              child: Container(
                width: double.infinity,
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: colorScheme
                      .surfaceContainerHighest,
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Column(
                  children: [
                    _routeLocation(
                      icon: Icons.trip_origin_rounded,
                      location: startLocation,
                      colour: colorScheme.primary,
                    ),
                    Padding(
                      padding:
                      const EdgeInsets.only(left: 8),
                      child: Align(
                        alignment: Alignment.centerLeft,
                        child: Container(
                          width: 2,
                          height: 22,
                          color: colorScheme.outline,
                        ),
                      ),
                    ),
                    _routeLocation(
                      icon: Icons.location_on_rounded,
                      location: destination,
                      colour: accent,
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 16),
            Padding(
              padding: const EdgeInsets.symmetric(
                horizontal: 18,
              ),
              child: Row(
                children: [
                  Expanded(
                    child: _informationTile(
                      icon:
                      Icons.directions_car_rounded,
                      label: 'Vehicle',
                      value: vehicleName,
                      accent: Colors.blue,
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: _informationTile(
                      icon: Icons.route_rounded,
                      label: 'Distance',
                      value:
                      '${_formatNumber(distance)} km',
                      accent: Colors.orange,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 10),
            Padding(
              padding: const EdgeInsets.symmetric(
                horizontal: 18,
              ),
              child: Row(
                children: [
                  Expanded(
                    child: _informationTile(
                      icon: isCompleted
                          ? Icons.timer_outlined
                          : Icons.local_gas_station_rounded,
                      label: isCompleted
                          ? 'Duration'
                          : 'Fuel Cost',
                      value: isCompleted
                          ? actualDuration
                          : fuelCost,
                      accent: isCompleted
                          ? Colors.teal
                          : Colors.green,
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: _informationTile(
                      icon: isCompleted
                          ? Icons.speed_rounded
                          : Icons
                          .account_balance_wallet_outlined,
                      label: isCompleted
                          ? 'Avg / Max'
                          : 'Expense',
                      value: isCompleted
                          ? '${averageSpeed.toStringAsFixed(0)} / '
                          '${maximumSpeed.toStringAsFixed(0)} km/h'
                          : totalExpense,
                      accent: isCompleted
                          ? Colors.orange
                          : Colors.purple,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 16),
            Divider(
              height: 1,
              color: colorScheme.outlineVariant,
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(
                18,
                13,
                12,
                13,
              ),
              child: Row(
                children: [
                  Icon(
                    Icons.calendar_month_outlined,
                    size: 18,
                    color:
                    colorScheme.onSurfaceVariant,
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      '${_formatDate(trip['startDate'])}'
                          ' – '
                          '${_formatDate(trip['endDate'])}',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: textTheme.bodySmall?.copyWith(
                        color:
                        colorScheme.onSurfaceVariant,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                  TextButton.icon(
                    onPressed: () {
                      _openTripDetails(tripId);
                    },
                    icon: const Icon(
                      Icons.arrow_forward_rounded,
                      size: 18,
                    ),
                    label: const Text(
                      'Details',
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _statusBadge({
    required String status,
    required Color accent,
  }) {
    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: 10,
        vertical: 6,
      ),
      decoration: BoxDecoration(
        color: accent.withValues(alpha: 0.14),
        borderRadius: BorderRadius.circular(20),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(
            _statusIcon(status),
            size: 15,
            color: accent,
          ),
          const SizedBox(width: 5),
          Text(
            status,
            style: TextStyle(
              color: accent,
              fontSize: 12,
              fontWeight: FontWeight.w800,
            ),
          ),
        ],
      ),
    );
  }

  Widget _routeLocation({
    required IconData icon,
    required String location,
    required Color colour,
  }) {
    final textTheme = Theme.of(context).textTheme;

    return Row(
      children: [
        Icon(
          icon,
          size: 18,
          color: colour,
        ),
        const SizedBox(width: 10),
        Expanded(
          child: Text(
            location,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: textTheme.bodyMedium?.copyWith(
              fontWeight: FontWeight.w700,
            ),
          ),
        ),
      ],
    );
  }

  Widget _informationTile({
    required IconData icon,
    required String label,
    required String value,
    required Color accent,
  }) {
    final colorScheme = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;

    return Container(
      constraints: const BoxConstraints(
        minHeight: 82,
      ),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: colorScheme.surfaceContainerHighest,
        borderRadius: BorderRadius.circular(18),
      ),
      child: Row(
        children: [
          Container(
            width: 37,
            height: 37,
            decoration: BoxDecoration(
              color: accent.withValues(alpha: 0.14),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Icon(
              icon,
              size: 20,
              color: accent,
            ),
          ),
          const SizedBox(width: 9),
          Expanded(
            child: Column(
              mainAxisAlignment:
              MainAxisAlignment.center,
              crossAxisAlignment:
              CrossAxisAlignment.start,
              children: [
                Text(
                  value,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style:
                  textTheme.titleSmall?.copyWith(
                    fontWeight: FontWeight.w900,
                  ),
                ),
                const SizedBox(height: 3),
                Text(
                  label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: textTheme.bodySmall?.copyWith(
                    color:
                    colorScheme.onSurfaceVariant,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildEmptyState() {
    final colorScheme = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(
        horizontal: 26,
        vertical: 40,
      ),
      decoration: BoxDecoration(
        color: colorScheme.surfaceContainer,
        borderRadius: BorderRadius.circular(28),
        border: Border.all(
          color: colorScheme.outlineVariant,
        ),
      ),
      child: Column(
        children: [
          Container(
            width: 90,
            height: 90,
            decoration: BoxDecoration(
              color: colorScheme.primaryContainer,
              shape: BoxShape.circle,
            ),
            child: Icon(
              Icons.route_rounded,
              size: 48,
              color: colorScheme.onPrimaryContainer,
            ),
          ),
          const SizedBox(height: 20),
          Text(
            'No trips created',
            style: textTheme.titleLarge?.copyWith(
              fontWeight: FontWeight.w900,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            'Plan your first trip, select a vehicle and '
                'calculate the estimated journey expense.',
            textAlign: TextAlign.center,
            style: textTheme.bodyMedium?.copyWith(
              color: colorScheme.onSurfaceVariant,
              height: 1.45,
            ),
          ),
          const SizedBox(height: 20),
          FilledButton.icon(
            onPressed: _openCreateTrip,
            icon: const Icon(
              Icons.add_road_rounded,
            ),
            label: const Text(
              'Plan First Trip',
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildNoResults() {
    final textTheme = Theme.of(context).textTheme;
    final colorScheme = Theme.of(context).colorScheme;

    return Padding(
      padding: const EdgeInsets.symmetric(
        vertical: 55,
      ),
      child: Column(
        children: [
          Icon(
            Icons.search_off_rounded,
            size: 68,
            color: colorScheme.onSurfaceVariant,
          ),
          const SizedBox(height: 14),
          Text(
            'No matching trips found',
            style: textTheme.titleMedium?.copyWith(
              fontWeight: FontWeight.w800,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            'Try changing the search or status filter.',
            style: textTheme.bodyMedium?.copyWith(
              color: colorScheme.onSurfaceVariant,
            ),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('My Trips'),
      ),
      floatingActionButton:
      FloatingActionButton.extended(
        onPressed: _openCreateTrip,
        icon: const Icon(
          Icons.add_road_rounded,
        ),
        label: const Text(
          'New Trip',
        ),
      ),
      body: StreamBuilder<
          QuerySnapshot<Map<String, dynamic>>>(
        stream: _tripService.getTrips(),
        builder: (context, snapshot) {
          if (snapshot.hasError) {
            return Center(
              child: Padding(
                padding: const EdgeInsets.all(24),
                child: Text(
                  'Unable to load trips.\n'
                      '${snapshot.error}',
                  textAlign: TextAlign.center,
                ),
              ),
            );
          }

          if (snapshot.connectionState ==
              ConnectionState.waiting) {
            return const Center(
              child: CircularProgressIndicator(),
            );
          }

          final allTrips =
              snapshot.data?.docs.map((document) {
                final data = document.data();

                return <String, dynamic>{
                  ...data,
                  'id': data['id'] ?? document.id,
                };
              }).toList() ??
                  <Map<String, dynamic>>[];

          final filteredTrips = allTrips.where((trip) {
            return _matchesSearch(trip) &&
                _matchesStatus(trip);
          }).toList();

          final totalDistance = allTrips.fold<double>(
            0,
                (total, trip) {
              return total +
                  _displayDistanceKm(trip);
            },
          );

          final totalExpense = allTrips.fold<double>(
            0,
                (total, trip) {
              return total +
                  _number(trip['estimatedExpense']);
            },
          );

          return RefreshIndicator(
            onRefresh: () async {
              await Future<void>.delayed(
                const Duration(milliseconds: 350),
              );
            },
            child: ListView(
              physics:
              const AlwaysScrollableScrollPhysics(),
              padding: const EdgeInsets.fromLTRB(
                17,
                17,
                17,
                100,
              ),
              children: [
                _buildHeroCard(
                  tripCount: allTrips.length,
                  totalDistance: totalDistance,
                  totalExpense: totalExpense,
                ),
                const SizedBox(height: 24),
                _buildSearchField(),
                const SizedBox(height: 14),
                _buildStatusFilters(),
                const SizedBox(height: 24),
                if (allTrips.isEmpty)
                  _buildEmptyState()
                else if (filteredTrips.isEmpty)
                  _buildNoResults()
                else
                  ...filteredTrips.map(
                    _buildTripCard,
                  ),
              ],
            ),
          );
        },
      ),
    );
  }
}