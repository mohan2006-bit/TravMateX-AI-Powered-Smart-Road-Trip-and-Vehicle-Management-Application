import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';

import '../../analytics/analytics_dashboard_screen.dart';
import '../../analytics/analytics_model.dart';
import '../../analytics/analytics_service.dart';
import '../../fuel/add_fuel_log_screen.dart';
import '../../fuel/fuel_log_list_screen.dart';
import '../../maps/map_screen.dart';
import '../../maintenance/maintenance_list_screen.dart';
import '../../profile/profile_screen.dart';
import '../../settings/settings_screen.dart';
import '../../trip/create_trip_screen.dart';
import '../../trip/trip_list_screen.dart';
import '../vehicle/add_vehicle_screen.dart';
import '../vehicle/vehicle_list_screen.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  final FirebaseAuth _auth = FirebaseAuth.instance;
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  final AnalyticsService _analyticsService = AnalyticsService();

  late Future<AnalyticsModel> _analyticsFuture;
  late Future<Map<String, dynamic>?> _latestTripFuture;

  @override
  void initState() {
    super.initState();
    _loadDashboard();
  }

  void _loadDashboard() {
    _analyticsFuture = _analyticsService.getAnalytics();
    _latestTripFuture = _getLatestTrip();
  }

  Future<Map<String, dynamic>?> _getLatestTrip() async {
    final user = _auth.currentUser;

    if (user == null) {
      return null;
    }

    try {
      final snapshot = await _firestore
          .collection('users')
          .doc(user.uid)
          .collection('trips')
          .orderBy('createdAt', descending: true)
          .limit(1)
          .get();

      if (snapshot.docs.isEmpty) {
        return null;
      }

      final data = snapshot.docs.first.data();

      data['documentId'] = snapshot.docs.first.id;

      return data;
    } catch (_) {
      return null;
    }
  }

  Future<void> _refreshDashboard() async {
    setState(() {
      _loadDashboard();
    });

    await Future.wait([
      _analyticsFuture,
      _latestTripFuture,
    ]);
  }

  Future<void> _openScreen(Widget screen) async {
    await Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => screen,
      ),
    );

    if (!mounted) return;

    await _refreshDashboard();
  }

  String _greeting() {
    final hour = DateTime.now().hour;

    if (hour < 12) {
      return 'Good morning';
    }

    if (hour < 17) {
      return 'Good afternoon';
    }

    return 'Good evening';
  }

  String _userName() {
    final user = _auth.currentUser;

    final displayName = user?.displayName?.trim() ?? '';

    if (displayName.isNotEmpty) {
      return displayName.split(RegExp(r'\s+')).first;
    }

    final email = user?.email ?? '';

    if (email.contains('@')) {
      return email.split('@').first;
    }

    return 'Traveller';
  }

  String _profileLetter() {
    final name = _userName();

    if (name.isEmpty) {
      return 'T';
    }

    return name.substring(0, 1).toUpperCase();
  }

  double _toDouble(dynamic value) {
    if (value is num) {
      return value.toDouble();
    }

    return double.tryParse(value?.toString() ?? '') ?? 0;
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

  Widget _buildHeader() {
    final colorScheme = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;

    return Row(
      crossAxisAlignment: CrossAxisAlignment.center,
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                _greeting(),
                style: textTheme.bodyLarge?.copyWith(
                  color: colorScheme.onSurfaceVariant,
                  fontWeight: FontWeight.w600,
                ),
              ),
              const SizedBox(height: 3),
              Text(
                '${_userName()} 👋',
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: textTheme.headlineMedium?.copyWith(
                  fontWeight: FontWeight.w900,
                  color: colorScheme.onSurface,
                ),
              ),
              const SizedBox(height: 5),
              Text(
                'Ready for your next adventure?',
                style: textTheme.bodyMedium?.copyWith(
                  color: colorScheme.onSurfaceVariant,
                ),
              ),
            ],
          ),
        ),
        const SizedBox(width: 10),
        IconButton.filledTonal(
          tooltip: 'Settings',
          onPressed: () {
            _openScreen(const SettingsScreen());
          },
          icon: const Icon(
            Icons.settings_outlined,
          ),
        ),
        const SizedBox(width: 7),
        InkWell(
          borderRadius: BorderRadius.circular(50),
          onTap: () {
            _openScreen(const ProfileScreen());
          },
          child: CircleAvatar(
            radius: 24,
            backgroundColor: colorScheme.primaryContainer,
            foregroundColor: colorScheme.onPrimaryContainer,
            child: Text(
              _profileLetter(),
              style: const TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.w900,
              ),
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildHeroCard() {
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
            color: colorScheme.primary.withValues(alpha: 0.25),
            blurRadius: 25,
            offset: const Offset(0, 12),
          ),
        ],
      ),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Plan your next journey',
                  style: textTheme.titleLarge?.copyWith(
                    color: colorScheme.onPrimary,
                    fontWeight: FontWeight.w900,
                  ),
                ),
                const SizedBox(height: 8),
                Text(
                  'Create a trip, choose your vehicle and estimate your travel cost.',
                  style: textTheme.bodyMedium?.copyWith(
                    color: colorScheme.onPrimary.withValues(
                      alpha: 0.85,
                    ),
                    height: 1.4,
                  ),
                ),
                const SizedBox(height: 18),
                FilledButton.icon(
                  onPressed: () {
                    _openScreen(CreateTripScreen());
                  },
                  style: FilledButton.styleFrom(
                    backgroundColor: colorScheme.onPrimary,
                    foregroundColor: colorScheme.primary,
                    padding: const EdgeInsets.symmetric(
                      horizontal: 18,
                      vertical: 12,
                    ),
                  ),
                  icon: const Icon(
                    Icons.add_road_rounded,
                  ),
                  label: const Text(
                    'Plan Trip',
                    style: TextStyle(
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 12),
          Container(
            width: 78,
            height: 78,
            decoration: BoxDecoration(
              color: colorScheme.onPrimary.withValues(
                alpha: 0.15,
              ),
              shape: BoxShape.circle,
            ),
            child: Icon(
              Icons.travel_explore_rounded,
              size: 42,
              color: colorScheme.onPrimary,
            ),
          ),
        ],
      ),
    );
  }

  Widget _sectionHeading({
    required String title,
    String? actionText,
    VoidCallback? onAction,
  }) {
    final textTheme = Theme.of(context).textTheme;

    return Row(
      children: [
        Expanded(
          child: Text(
            title,
            style: textTheme.titleLarge?.copyWith(
              fontWeight: FontWeight.w900,
            ),
          ),
        ),
        if (onAction != null)
          TextButton(
            onPressed: onAction,
            child: Text(
              actionText ?? 'View all',
            ),
          ),
      ],
    );
  }

  Widget _overviewCard({
    required IconData icon,
    required String title,
    required String value,
    required Color accentColor,
  }) {
    final colorScheme = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;

    return Container(
      constraints: const BoxConstraints(
        minHeight: 105,
      ),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: colorScheme.surfaceContainer,
        borderRadius: BorderRadius.circular(22),
        border: Border.all(
          color: colorScheme.outlineVariant,
        ),
      ),
      child: Row(
        children: [
          Container(
            width: 46,
            height: 46,
            decoration: BoxDecoration(
              color: accentColor.withValues(alpha: 0.15),
              borderRadius: BorderRadius.circular(15),
            ),
            child: Icon(
              icon,
              color: accentColor,
              size: 25,
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                FittedBox(
                  fit: BoxFit.scaleDown,
                  alignment: Alignment.centerLeft,
                  child: Text(
                    value,
                    maxLines: 1,
                    style: textTheme.titleLarge?.copyWith(
                      fontWeight: FontWeight.w900,
                    ),
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  title,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: textTheme.bodySmall?.copyWith(
                    color: colorScheme.onSurfaceVariant,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildOverviewSection() {
    return FutureBuilder<AnalyticsModel>(
      future: _analyticsFuture,
      builder: (context, snapshot) {
        final analytics =
            snapshot.data ?? AnalyticsModel.empty();

        return LayoutBuilder(
          builder: (context, constraints) {
            final itemWidth =
                (constraints.maxWidth - 12) / 2;

            return Wrap(
              spacing: 12,
              runSpacing: 12,
              children: [
                SizedBox(
                  width: itemWidth,
                  child: _overviewCard(
                    icon: Icons.route_rounded,
                    title: 'Total trips',
                    value: analytics.totalTrips.toString(),
                    accentColor: Colors.blue,
                  ),
                ),
                SizedBox(
                  width: itemWidth,
                  child: _overviewCard(
                    icon: Icons.map_outlined,
                    title: 'Total distance',
                    value:
                    '${analytics.totalDistance.toStringAsFixed(0)} km',
                    accentColor: Colors.orange,
                  ),
                ),
                SizedBox(
                  width: itemWidth,
                  child: _overviewCard(
                    icon: Icons.local_gas_station_rounded,
                    title: 'Fuel cost',
                    value:
                    '₹${analytics.totalFuelCost.toStringAsFixed(0)}',
                    accentColor: Colors.green,
                  ),
                ),
                SizedBox(
                  width: itemWidth,
                  child: _overviewCard(
                    icon: Icons.speed_rounded,
                    title: 'Average mileage',
                    value:
                    '${analytics.averageMileage.toStringAsFixed(1)} km/L',
                    accentColor: Colors.purple,
                  ),
                ),
              ],
            );
          },
        );
      },
    );
  }

  Widget _routeLocation({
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

  Widget _tripInformationChip({
    required IconData icon,
    required String label,
  }) {
    final colorScheme = Theme.of(context).colorScheme;

    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: 11,
        vertical: 8,
      ),
      decoration: BoxDecoration(
        color: colorScheme.surface.withValues(
          alpha: 0.55,
        ),
        borderRadius: BorderRadius.circular(14),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(
            icon,
            size: 17,
            color: colorScheme.onSurfaceVariant,
          ),
          const SizedBox(width: 6),
          Flexible(
            child: Text(
              label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                color: colorScheme.onSurfaceVariant,
                fontWeight: FontWeight.w700,
                fontSize: 12,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildLatestTripCard() {
    final colorScheme = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;

    return FutureBuilder<Map<String, dynamic>?>(
      future: _latestTripFuture,
      builder: (context, snapshot) {
        if (snapshot.connectionState ==
            ConnectionState.waiting) {
          return Container(
            height: 210,
            decoration: BoxDecoration(
              color: colorScheme.surfaceContainer,
              borderRadius: BorderRadius.circular(27),
            ),
            child: const Center(
              child: CircularProgressIndicator(),
            ),
          );
        }

        final trip = snapshot.data;

        if (trip == null) {
          return Container(
            width: double.infinity,
            padding: const EdgeInsets.all(24),
            decoration: BoxDecoration(
              color: colorScheme.surfaceContainer,
              borderRadius: BorderRadius.circular(27),
              border: Border.all(
                color: colorScheme.outlineVariant,
              ),
            ),
            child: Column(
              children: [
                Container(
                  width: 68,
                  height: 68,
                  decoration: BoxDecoration(
                    color: colorScheme.primaryContainer,
                    shape: BoxShape.circle,
                  ),
                  child: Icon(
                    Icons.route_rounded,
                    size: 35,
                    color: colorScheme.onPrimaryContainer,
                  ),
                ),
                const SizedBox(height: 15),
                Text(
                  'No trips created yet',
                  style: textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.w900,
                  ),
                ),
                const SizedBox(height: 7),
                Text(
                  'Create your first trip to see it here.',
                  textAlign: TextAlign.center,
                  style: textTheme.bodyMedium?.copyWith(
                    color: colorScheme.onSurfaceVariant,
                  ),
                ),
                const SizedBox(height: 17),
                FilledButton.icon(
                  onPressed: () {
                    _openScreen(CreateTripScreen());
                  },
                  icon: const Icon(Icons.add_rounded),
                  label: const Text('Create Trip'),
                ),
              ],
            ),
          );
        }

        final tripName =
            trip['tripName']?.toString() ?? 'My Trip';

        final startLocation =
            trip['startLocation']?.toString() ?? 'Start';

        final destination =
            trip['destination']?.toString() ??
                'Destination';

        final vehicleName =
            trip['vehicleName']?.toString() ?? 'Vehicle';

        final status =
            trip['status']?.toString() ?? 'Upcoming';

        final distance =
        _toDouble(trip['totalDistance']);

        return InkWell(
          borderRadius: BorderRadius.circular(28),
          onTap: () {
            _openScreen(TripListScreen());
          },
          child: Ink(
            padding: const EdgeInsets.all(22),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(28),
              gradient: LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: [
                  colorScheme.primaryContainer,
                  colorScheme.secondaryContainer,
                ],
              ),
              border: Border.all(
                color: colorScheme.outlineVariant,
              ),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        tripName,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: textTheme.titleLarge?.copyWith(
                          color:
                          colorScheme.onPrimaryContainer,
                          fontWeight: FontWeight.w900,
                        ),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 7,
                      ),
                      decoration: BoxDecoration(
                        color: colorScheme.surface.withValues(
                          alpha: 0.55,
                        ),
                        borderRadius: BorderRadius.circular(20),
                      ),
                      child: Text(
                        status,
                        style: textTheme.labelMedium?.copyWith(
                          color:
                          colorScheme.onPrimaryContainer,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 21),
                _routeLocation(
                  icon: Icons.trip_origin_rounded,
                  location: startLocation,
                  color: colorScheme.onPrimaryContainer,
                ),
                Padding(
                  padding: const EdgeInsets.only(left: 8),
                  child: Container(
                    width: 2,
                    height: 20,
                    color: colorScheme.onPrimaryContainer
                        .withValues(alpha: 0.35),
                  ),
                ),
                _routeLocation(
                  icon: Icons.location_on_rounded,
                  location: destination,
                  color: colorScheme.onPrimaryContainer,
                ),
                const SizedBox(height: 21),
                Wrap(
                  spacing: 9,
                  runSpacing: 9,
                  children: [
                    _tripInformationChip(
                      icon: Icons.directions_car_rounded,
                      label: vehicleName,
                    ),
                    _tripInformationChip(
                      icon: Icons.route_rounded,
                      label:
                      '${distance.toStringAsFixed(0)} km',
                    ),
                    _tripInformationChip(
                      icon:
                      Icons.calendar_month_outlined,
                      label: _formatDate(
                        trip['startDate'],
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  Widget _quickActionCard({
    required IconData icon,
    required String label,
    required String subtitle,
    required Color accentColor,
    required VoidCallback onTap,
  }) {
    final colorScheme = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;

    return SizedBox(
      width: 148,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(23),
        child: Ink(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: colorScheme.surfaceContainer,
            borderRadius: BorderRadius.circular(23),
            border: Border.all(
              color: colorScheme.outlineVariant,
            ),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                width: 50,
                height: 50,
                decoration: BoxDecoration(
                  color: accentColor.withValues(
                    alpha: 0.15,
                  ),
                  borderRadius: BorderRadius.circular(16),
                ),
                child: Icon(
                  icon,
                  color: accentColor,
                  size: 27,
                ),
              ),
              const Spacer(),
              Text(
                label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: textTheme.titleSmall?.copyWith(
                  fontWeight: FontWeight.w900,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                subtitle,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: textTheme.bodySmall?.copyWith(
                  color: colorScheme.onSurfaceVariant,
                  height: 1.25,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildQuickActions() {
    return SizedBox(
      height: 165,
      child: ListView(
        scrollDirection: Axis.horizontal,
        physics: const BouncingScrollPhysics(),
        children: [
          _quickActionCard(
            icon: Icons.add_road_rounded,
            label: 'New Trip',
            subtitle: 'Plan a new journey',
            accentColor: Colors.orange,
            onTap: () {
              _openScreen(CreateTripScreen());
            },
          ),
          const SizedBox(width: 12),
          _quickActionCard(
            icon: Icons.map_rounded,
            label: 'Explore Map',
            subtitle: 'Live location and map',
            accentColor: Colors.red,
            onTap: () {
              _openScreen(const MapScreen());
            },
          ),
          const SizedBox(width: 12),
          _quickActionCard(
            icon: Icons.local_gas_station_rounded,
            label: 'Add Fuel',
            subtitle: 'Record a fuel refill',
            accentColor: Colors.green,
            onTap: () {
              _openScreen(AddFuelLogScreen());
            },
          ),
          const SizedBox(width: 12),
          _quickActionCard(
            icon: Icons.add_circle_outline_rounded,
            label: 'Add Vehicle',
            subtitle: 'Register a vehicle',
            accentColor: Colors.blue,
            onTap: () {
              _openScreen(AddVehicleScreen());
            },
          ),
          const SizedBox(width: 12),
          _quickActionCard(
            icon: Icons.directions_car_rounded,
            label: 'Vehicles',
            subtitle: 'Manage your vehicles',
            accentColor: Colors.blue,
            onTap: () {
              _openScreen(VehicleListScreen());
            },
          ),
          const SizedBox(width: 12),
          _quickActionCard(
            icon: Icons.receipt_long_rounded,
            label: 'Fuel Logs',
            subtitle: 'View fuel history',
            accentColor: Colors.green,
            onTap: () {
              _openScreen(FuelLogListScreen());
            },
          ),
          const SizedBox(width: 12),
          _quickActionCard(
            icon: Icons.car_repair_rounded,
            label: 'Maintenance',
            subtitle: 'Service & due reminders',
            accentColor: Colors.teal,
            onTap: () {
              _openScreen(
                const MaintenanceListScreen(),
              );
            },
          ),
          const SizedBox(width: 12),
          _quickActionCard(
            icon: Icons.analytics_rounded,
            label: 'Analytics',
            subtitle: 'View trip insights',
            accentColor: Colors.purple,
            onTap: () {
              _openScreen(
                const AnalyticsDashboardScreen(),
              );
            },
          ),
        ],
      ),
    );
  }

  Widget _buildModuleShortcut({
    required IconData icon,
    required String title,
    required String subtitle,
    required VoidCallback onTap,
  }) {
    final colorScheme = Theme.of(context).colorScheme;

    return Card(
      margin: const EdgeInsets.only(bottom: 11),
      child: ListTile(
        contentPadding: const EdgeInsets.symmetric(
          horizontal: 16,
          vertical: 5,
        ),
        leading: CircleAvatar(
          backgroundColor: colorScheme.primaryContainer,
          foregroundColor: colorScheme.onPrimaryContainer,
          child: Icon(icon),
        ),
        title: Text(
          title,
          style: const TextStyle(
            fontWeight: FontWeight.w800,
          ),
        ),
        subtitle: Text(subtitle),
        trailing: const Icon(
          Icons.arrow_forward_ios_rounded,
          size: 16,
        ),
        onTap: onTap,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: RefreshIndicator(
          onRefresh: _refreshDashboard,
          child: ListView(
            physics: const AlwaysScrollableScrollPhysics(),
            padding: const EdgeInsets.fromLTRB(
              18,
              20,
              18,
              35,
            ),
            children: [
              _buildHeader(),
              const SizedBox(height: 24),

              _buildHeroCard(),
              const SizedBox(height: 30),

              _sectionHeading(
                title: 'Your Overview',
              ),
              const SizedBox(height: 13),

              _buildOverviewSection(),
              const SizedBox(height: 30),

              _sectionHeading(
                title: 'Upcoming / Recent Trip',
                actionText: 'View all',
                onAction: () {
                  _openScreen(TripListScreen());
                },
              ),
              const SizedBox(height: 13),

              _buildLatestTripCard(),
              const SizedBox(height: 30),

              _sectionHeading(
                title: 'Quick Actions',
              ),
              const SizedBox(height: 13),

              _buildQuickActions(),
              const SizedBox(height: 30),

              _sectionHeading(
                title: 'Explore TravMateX',
              ),
              const SizedBox(height: 13),

              _buildModuleShortcut(
                icon: Icons.directions_car_outlined,
                title: 'My Vehicles',
                subtitle: 'View and manage vehicle details',
                onTap: () {
                  _openScreen(VehicleListScreen());
                },
              ),

              _buildModuleShortcut(
                icon: Icons.route_outlined,
                title: 'Trip Planner',
                subtitle: 'Create and manage your journeys',
                onTap: () {
                  _openScreen(TripListScreen());
                },
              ),

              _buildModuleShortcut(
                icon: Icons.map_outlined,
                title: 'Explore Map',
                subtitle: 'View your live location and map controls',
                onTap: () {
                  _openScreen(const MapScreen());
                },
              ),

              _buildModuleShortcut(
                icon: Icons.local_gas_station_outlined,
                title: 'Fuel Management',
                subtitle: 'Track fuel cost and mileage',
                onTap: () {
                  _openScreen(FuelLogListScreen());
                },
              ),

              _buildModuleShortcut(
                icon: Icons.car_repair_outlined,
                title: 'Vehicle Maintenance',
                subtitle: 'Track service intervals, due dates and reminders',
                onTap: () {
                  _openScreen(
                    const MaintenanceListScreen(),
                  );
                },
              ),

              _buildModuleShortcut(
                icon: Icons.analytics_outlined,
                title: 'Trip Analytics',
                subtitle: 'Explore distance and expense insights',
                onTap: () {
                  _openScreen(
                    const AnalyticsDashboardScreen(),
                  );
                },
              ),
            ],
          ),
        ),
      ),
    );
  }
}