import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';

import '../../services/vehicle_service.dart';
import 'add_vehicle_screen.dart';

class VehicleListScreen extends StatefulWidget {
  const VehicleListScreen({super.key});

  @override
  State<VehicleListScreen> createState() =>
      _VehicleListScreenState();
}

class _VehicleListScreenState extends State<VehicleListScreen> {
  final VehicleService _vehicleService = VehicleService();

  final TextEditingController _searchController =
  TextEditingController();

  String _searchText = '';
  String _selectedFilter = 'All';

  final List<String> _filters = const [
    'All',
    'Car',
    'Bike',
    'Electric',
    'Petrol',
    'Diesel',
    'CNG',
  ];

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  Future<void> _openAddVehicle() async {
    final result = await Navigator.push<bool>(
      context,
      MaterialPageRoute(
        builder: (_) => const AddVehicleScreen(),
      ),
    );

    if (!mounted) return;

    if (result == true) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Vehicle added successfully'),
          behavior: SnackBarBehavior.floating,
        ),
      );
    }
  }

  String _text(dynamic value, [String fallback = 'Not provided']) {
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

  IconData _vehicleIcon(
      String vehicleType,
      String fuelType,
      ) {
    final type = vehicleType.toLowerCase();
    final fuel = fuelType.toLowerCase();

    if (fuel == 'electric') {
      return Icons.electric_car_rounded;
    }

    if (type == 'bike' || type == 'motorcycle') {
      return Icons.two_wheeler_rounded;
    }

    return Icons.directions_car_filled_rounded;
  }

  Color _vehicleColour(
      String vehicleType,
      String fuelType,
      ) {
    final type = vehicleType.toLowerCase();
    final fuel = fuelType.toLowerCase();

    if (fuel == 'electric') {
      return Colors.teal;
    }

    if (fuel == 'cng') {
      return Colors.green;
    }

    if (fuel == 'diesel') {
      return Colors.orange;
    }

    if (type == 'bike' || type == 'motorcycle') {
      return Colors.purple;
    }

    return Colors.blue;
  }

  String _performanceLabel(
      String fuelType,
      double mileage,
      ) {
    final fuel = fuelType.toLowerCase();
    final value = _formatNumber(mileage);

    if (fuel == 'electric') {
      return '$value km range';
    }

    if (fuel == 'cng') {
      return '$value km/kg';
    }

    return '$value km/L';
  }

  String _capacityLabel(
      String fuelType,
      double capacity,
      ) {
    final fuel = fuelType.toLowerCase();
    final value = _formatNumber(capacity);

    if (fuel == 'electric') {
      return '$value kWh battery';
    }

    if (fuel == 'cng') {
      return '$value kg cylinder';
    }

    return '$value L tank';
  }

  bool _matchesFilter(
      Map<String, dynamic> vehicle,
      ) {
    if (_selectedFilter == 'All') {
      return true;
    }

    final vehicleType =
    _text(vehicle['vehicleType'], '').toLowerCase();

    final fuelType =
    _text(vehicle['fuelType'], '').toLowerCase();

    final selected = _selectedFilter.toLowerCase();

    return vehicleType == selected || fuelType == selected;
  }

  bool _matchesSearch(
      Map<String, dynamic> vehicle,
      ) {
    if (_searchText.trim().isEmpty) {
      return true;
    }

    final search = _searchText.toLowerCase();

    final combinedText = [
      vehicle['vehicleName'],
      vehicle['brand'],
      vehicle['vehicleType'],
      vehicle['fuelType'],
    ].map((value) => value?.toString().toLowerCase() ?? '').join(' ');

    return combinedText.contains(search);
  }

  Future<void> _deleteVehicle({
    required String vehicleId,
    required String vehicleName,
  }) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) {
        return AlertDialog(
          title: const Text('Delete vehicle?'),
          content: Text(
            'Are you sure you want to delete $vehicleName? '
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
                backgroundColor:
                Theme.of(context).colorScheme.error,
                foregroundColor:
                Theme.of(context).colorScheme.onError,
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
      await _vehicleService.deleteVehicle(vehicleId);

      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('$vehicleName deleted'),
          behavior: SnackBarBehavior.floating,
        ),
      );
    } catch (error) {
      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Unable to delete vehicle: $error'),
          backgroundColor:
          Theme.of(context).colorScheme.error,
          behavior: SnackBarBehavior.floating,
        ),
      );
    }
  }

  Widget _buildHeaderCard(int vehicleCount) {
    final colorScheme = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;

    return Container(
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
            color: colorScheme.primary.withValues(alpha: 0.22),
            blurRadius: 24,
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
                  'Your Garage',
                  style: textTheme.headlineSmall?.copyWith(
                    color: colorScheme.onPrimary,
                    fontWeight: FontWeight.w900,
                  ),
                ),
                const SizedBox(height: 7),
                Text(
                  vehicleCount == 1
                      ? '1 vehicle registered'
                      : '$vehicleCount vehicles registered',
                  style: textTheme.bodyMedium?.copyWith(
                    color: colorScheme.onPrimary.withValues(
                      alpha: 0.85,
                    ),
                  ),
                ),
                const SizedBox(height: 17),
                FilledButton.icon(
                  onPressed: _openAddVehicle,
                  style: FilledButton.styleFrom(
                    backgroundColor: colorScheme.onPrimary,
                    foregroundColor: colorScheme.primary,
                  ),
                  icon: const Icon(Icons.add_rounded),
                  label: const Text(
                    'Add Vehicle',
                    style: TextStyle(
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 14),
          Container(
            width: 82,
            height: 82,
            decoration: BoxDecoration(
              color: colorScheme.onPrimary.withValues(
                alpha: 0.15,
              ),
              shape: BoxShape.circle,
            ),
            child: Icon(
              Icons.garage_rounded,
              size: 45,
              color: colorScheme.onPrimary,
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
        hintText: 'Search vehicle or brand',
        prefixIcon: const Icon(Icons.search_rounded),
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
          icon: const Icon(Icons.close_rounded),
        ),
      ),
      onChanged: (value) {
        setState(() {
          _searchText = value;
        });
      },
    );
  }

  Widget _buildFilterChips() {
    return SizedBox(
      height: 42,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        itemCount: _filters.length,
        separatorBuilder: (_, _) =>
        const SizedBox(width: 9),
        itemBuilder: (context, index) {
          final filter = _filters[index];

          return FilterChip(
            selected: _selectedFilter == filter,
            label: Text(filter),
            onSelected: (_) {
              setState(() {
                _selectedFilter = filter;
              });
            },
          );
        },
      ),
    );
  }

  Widget _buildVehicleCard(
      Map<String, dynamic> vehicle,
      ) {
    final colorScheme = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;

    final vehicleId = _text(
      vehicle['id'],
      '',
    );

    final vehicleName = _text(
      vehicle['vehicleName'],
      'Unnamed Vehicle',
    );

    final brand = _text(
      vehicle['brand'],
      'Brand not provided',
    );

    final vehicleType = _text(
      vehicle['vehicleType'],
      'Car',
    );

    final fuelType = _text(
      vehicle['fuelType'],
      'Not provided',
    );

    final mileage = _number(vehicle['mileage']);
    final capacity = _number(vehicle['tankCapacity']);

    final accent = _vehicleColour(
      vehicleType,
      fuelType,
    );

    return Container(
      margin: const EdgeInsets.only(bottom: 15),
      decoration: BoxDecoration(
        color: colorScheme.surfaceContainer,
        borderRadius: BorderRadius.circular(26),
        border: Border.all(
          color: colorScheme.outlineVariant,
        ),
      ),
      child: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(
              18,
              18,
              10,
              10,
            ),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Container(
                  width: 68,
                  height: 68,
                  decoration: BoxDecoration(
                    color: accent.withValues(alpha: 0.15),
                    borderRadius: BorderRadius.circular(21),
                  ),
                  child: Icon(
                    _vehicleIcon(
                      vehicleType,
                      fuelType,
                    ),
                    size: 37,
                    color: accent,
                  ),
                ),
                const SizedBox(width: 15),
                Expanded(
                  child: Column(
                    crossAxisAlignment:
                    CrossAxisAlignment.start,
                    children: [
                      Text(
                        vehicleName,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: textTheme.titleLarge?.copyWith(
                          fontWeight: FontWeight.w900,
                        ),
                      ),
                      const SizedBox(height: 5),
                      Text(
                        brand,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: textTheme.bodyMedium?.copyWith(
                          color:
                          colorScheme.onSurfaceVariant,
                        ),
                      ),
                      const SizedBox(height: 10),
                      Wrap(
                        spacing: 8,
                        runSpacing: 7,
                        children: [
                          _informationBadge(
                            label: vehicleType,
                            accent: accent,
                          ),
                          _informationBadge(
                            label: fuelType,
                            accent: accent,
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
                PopupMenuButton<String>(
                  tooltip: 'Vehicle options',
                  onSelected: (value) {
                    if (value == 'delete') {
                      _deleteVehicle(
                        vehicleId: vehicleId,
                        vehicleName: vehicleName,
                      );
                    }
                  },
                  itemBuilder: (_) => const [
                    PopupMenuItem(
                      value: 'delete',
                      child: Row(
                        children: [
                          Icon(Icons.delete_outline_rounded),
                          SizedBox(width: 10),
                          Text('Delete vehicle'),
                        ],
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
          Divider(
            height: 1,
            color: colorScheme.outlineVariant,
          ),
          Padding(
            padding: const EdgeInsets.all(17),
            child: Row(
              children: [
                Expanded(
                  child: _vehicleStat(
                    icon: fuelType.toLowerCase() == 'electric'
                        ? Icons.battery_charging_full_rounded
                        : Icons.speed_rounded,
                    title: fuelType.toLowerCase() == 'electric'
                        ? 'Range'
                        : 'Mileage',
                    value: _performanceLabel(
                      fuelType,
                      mileage,
                    ),
                    accent: accent,
                  ),
                ),
                Container(
                  width: 1,
                  height: 48,
                  color: colorScheme.outlineVariant,
                ),
                Expanded(
                  child: _vehicleStat(
                    icon: fuelType.toLowerCase() == 'electric'
                        ? Icons.battery_6_bar_rounded
                        : Icons.local_gas_station_rounded,
                    title: fuelType.toLowerCase() == 'electric'
                        ? 'Battery'
                        : fuelType.toLowerCase() == 'cng'
                        ? 'Cylinder'
                        : 'Tank',
                    value: _capacityLabel(
                      fuelType,
                      capacity,
                    ),
                    accent: accent,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _informationBadge({
    required String label,
    required Color accent,
  }) {
    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: 10,
        vertical: 6,
      ),
      decoration: BoxDecoration(
        color: accent.withValues(alpha: 0.13),
        borderRadius: BorderRadius.circular(20),
      ),
      child: Text(
        label,
        style: TextStyle(
          color: accent,
          fontSize: 12,
          fontWeight: FontWeight.w800,
        ),
      ),
    );
  }

  Widget _vehicleStat({
    required IconData icon,
    required String title,
    required String value,
    required Color accent,
  }) {
    final colorScheme = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 10),
      child: Column(
        children: [
          Icon(
            icon,
            color: accent,
            size: 23,
          ),
          const SizedBox(height: 7),
          Text(
            value,
            textAlign: TextAlign.center,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: textTheme.titleSmall?.copyWith(
              fontWeight: FontWeight.w900,
            ),
          ),
          const SizedBox(height: 3),
          Text(
            title,
            style: textTheme.bodySmall?.copyWith(
              color: colorScheme.onSurfaceVariant,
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
        horizontal: 25,
        vertical: 38,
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
            width: 88,
            height: 88,
            decoration: BoxDecoration(
              color: colorScheme.primaryContainer,
              shape: BoxShape.circle,
            ),
            child: Icon(
              Icons.directions_car_outlined,
              size: 46,
              color: colorScheme.onPrimaryContainer,
            ),
          ),
          const SizedBox(height: 20),
          Text(
            'No vehicles added',
            style: textTheme.titleLarge?.copyWith(
              fontWeight: FontWeight.w900,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            'Add your car, bike, CNG vehicle or electric vehicle '
                'to start planning trips and tracking mileage.',
            textAlign: TextAlign.center,
            style: textTheme.bodyMedium?.copyWith(
              color: colorScheme.onSurfaceVariant,
              height: 1.45,
            ),
          ),
          const SizedBox(height: 20),
          FilledButton.icon(
            onPressed: _openAddVehicle,
            icon: const Icon(Icons.add_rounded),
            label: const Text('Add First Vehicle'),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('My Vehicles'),
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: _openAddVehicle,
        icon: const Icon(Icons.add_rounded),
        label: const Text('Add Vehicle'),
      ),
      body: StreamBuilder<QuerySnapshot>(
        stream: _vehicleService.getVehicles(),
        builder: (context, snapshot) {
          if (snapshot.hasError) {
            return Center(
              child: Padding(
                padding: const EdgeInsets.all(24),
                child: Text(
                  'Unable to load vehicles.\n${snapshot.error}',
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

          final allVehicles =
              snapshot.data?.docs.map((document) {
                final data =
                document.data() as Map<String, dynamic>;

                return <String, dynamic>{
                  ...data,
                  'id': data['id'] ?? document.id,
                };
              }).toList() ??
                  <Map<String, dynamic>>[];

          final filteredVehicles = allVehicles.where((vehicle) {
            return _matchesSearch(vehicle) &&
                _matchesFilter(vehicle);
          }).toList();

          return RefreshIndicator(
            onRefresh: () async {
              await Future<void>.delayed(
                const Duration(milliseconds: 400),
              );
            },
            child: ListView(
              physics: const AlwaysScrollableScrollPhysics(),
              padding: const EdgeInsets.fromLTRB(
                17,
                17,
                17,
                100,
              ),
              children: [
                _buildHeaderCard(allVehicles.length),
                const SizedBox(height: 24),
                _buildSearchField(),
                const SizedBox(height: 14),
                _buildFilterChips(),
                const SizedBox(height: 24),
                if (allVehicles.isEmpty)
                  _buildEmptyState()
                else if (filteredVehicles.isEmpty)
                  Padding(
                    padding: const EdgeInsets.symmetric(
                      vertical: 50,
                    ),
                    child: Column(
                      children: [
                        const Icon(
                          Icons.search_off_rounded,
                          size: 64,
                        ),
                        const SizedBox(height: 13),
                        Text(
                          'No matching vehicles found',
                          style: Theme.of(context)
                              .textTheme
                              .titleMedium
                              ?.copyWith(
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                      ],
                    ),
                  )
                else
                  ...filteredVehicles.map(
                    _buildVehicleCard,
                  ),
              ],
            ),
          );
        },
      ),
    );
  }
}