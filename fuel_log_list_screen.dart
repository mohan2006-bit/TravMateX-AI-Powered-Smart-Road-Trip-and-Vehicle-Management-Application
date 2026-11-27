import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';

import '../services/fuel_log_service.dart';
import 'add_fuel_log_screen.dart';
import 'fuel_log_details_screen.dart';

class FuelLogListScreen extends StatefulWidget {
  const FuelLogListScreen({super.key});

  @override
  State<FuelLogListScreen> createState() =>
      _FuelLogListScreenState();
}

class _FuelLogListScreenState extends State<FuelLogListScreen> {
  final FuelLogService _fuelService = FuelLogService();

  final TextEditingController _searchController =
  TextEditingController();

  String _searchText = '';
  String _selectedFilter = 'All';

  final List<String> _filters = const [
    'All',
    'Petrol',
    'Diesel',
    'CNG',
    'EV Charging',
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

    return double.tryParse(
      value?.toString() ?? '',
    ) ??
        0;
  }

  String _formatNumber(double value) {
    if (value == value.roundToDouble()) {
      return value.toStringAsFixed(0);
    }

    return value.toStringAsFixed(2);
  }

  String _formatCurrency(dynamic value) {
    return '₹${_number(value).toStringAsFixed(2)}';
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

  String _quantityUnit(String fuelType) {
    switch (fuelType.toLowerCase()) {
      case 'cng':
        return 'kg';

      case 'electric':
      case 'ev charging':
        return 'kWh';

      default:
        return 'L';
    }
  }

  IconData _fuelIcon(String fuelType) {
    switch (fuelType.toLowerCase()) {
      case 'electric':
      case 'ev charging':
        return Icons.ev_station_rounded;

      case 'cng':
        return Icons.gas_meter_rounded;

      default:
        return Icons.local_gas_station_rounded;
    }
  }

  Color _fuelColour(String fuelType) {
    switch (fuelType.toLowerCase()) {
      case 'petrol':
        return Colors.orange;

      case 'diesel':
        return Colors.blueGrey;

      case 'cng':
        return Colors.green;

      case 'electric':
        return Colors.teal;

      default:
        return Colors.blue;
    }
  }

  bool _matchesSearch(Map<String, dynamic> log) {
    final search = _searchText.trim().toLowerCase();

    if (search.isEmpty) {
      return true;
    }

    final combinedText = [
      log['fuelStation'],
      log['vehicleName'],
      log['tripName'],
      log['fuelType'],
    ].map((value) {
      return value?.toString().toLowerCase() ?? '';
    }).join(' ');

    return combinedText.contains(search);
  }

  bool _matchesFilter(Map<String, dynamic> log) {
    if (_selectedFilter == 'All') {
      return true;
    }

    final fuelType = _text(
      log['fuelType'],
      '',
    ).toLowerCase();

    return fuelType == _selectedFilter.toLowerCase();
  }

  Future<void> _openAddFuelLog() async {
    final result = await Navigator.push<bool>(
      context,
      MaterialPageRoute(
        builder: (_) => const AddFuelLogScreen(),
      ),
    );

    if (!mounted) return;

    if (result == true) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Fuel log added successfully'),
          behavior: SnackBarBehavior.floating,
        ),
      );
    }
  }

  Future<void> _openFuelDetails(String fuelLogId) async {
    if (fuelLogId.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Unable to open this fuel log'),
          behavior: SnackBarBehavior.floating,
        ),
      );

      return;
    }

    await Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => FuelLogDetailsScreen(
          fuelLogId: fuelLogId,
        ),
      ),
    );
  }

  Widget _buildHeroCard({
    required int totalLogs,
    required double totalQuantity,
    required double totalCost,
    required double averageMileage,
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
                      'Fuel Management',
                      style:
                      textTheme.headlineSmall?.copyWith(
                        color: colorScheme.onPrimary,
                        fontWeight: FontWeight.w900,
                      ),
                    ),
                    const SizedBox(height: 7),
                    Text(
                      'Track fuel usage, refill cost and vehicle expenses.',
                      style: textTheme.bodyMedium?.copyWith(
                        color: colorScheme.onPrimary
                            .withValues(alpha: 0.84),
                        height: 1.4,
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
                  Icons.local_gas_station_rounded,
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
                child: _heroStatistic(
                  icon: Icons.receipt_long_rounded,
                  value: totalLogs.toString(),
                  label: 'Fuel Logs',
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: _heroStatistic(
                  icon: Icons.water_drop_outlined,
                  value: _formatNumber(totalQuantity),
                  label: 'Quantity',
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: _heroStatistic(
                  icon:
                  Icons.account_balance_wallet_outlined,
                  value: '₹${totalCost.toStringAsFixed(0)}',
                  label: 'Total Cost',
                ),
              ),
            ],
          ),
          const SizedBox(height: 20),
          SizedBox(
            width: double.infinity,
            child: FilledButton.icon(
              onPressed: _openAddFuelLog,
              style: FilledButton.styleFrom(
                backgroundColor: colorScheme.onPrimary,
                foregroundColor: colorScheme.primary,
                padding: const EdgeInsets.symmetric(
                  vertical: 13,
                ),
              ),
              icon: const Icon(
                Icons.add_rounded,
              ),
              label: const Text(
                'Add Fuel Log',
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

  Widget _heroStatistic({
    required IconData icon,
    required String value,
    required String label,
  }) {
    final colorScheme = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;

    return Container(
      constraints: const BoxConstraints(
        minHeight: 91,
      ),
      padding: const EdgeInsets.symmetric(
        horizontal: 8,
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
              maxLines: 1,
              style: textTheme.titleSmall?.copyWith(
                color: colorScheme.onPrimary,
                fontWeight: FontWeight.w900,
              ),
            ),
          ),
          const SizedBox(height: 3),
          Text(
            label,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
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


  Widget _buildAutomationOverview({
    required double totalDistance,
    required double averageMileage,
    required double averageCostPerKm,
  }) {
    final colorScheme = Theme.of(context).colorScheme;

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(17),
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
            child: _compactMetric(
              icon: Icons.route_rounded,
              label: 'Tracked distance',
              value:
              '${_formatNumber(totalDistance)} km',
              accent: Colors.blue,
            ),
          ),
          const SizedBox(width: 8),
          Expanded(
            child: _compactMetric(
              icon: Icons.eco_outlined,
              label: 'Avg mileage',
              value:
              '${averageMileage.toStringAsFixed(1)} km/unit',
              accent: Colors.green,
            ),
          ),
          const SizedBox(width: 8),
          Expanded(
            child: _compactMetric(
              icon: Icons.calculate_outlined,
              label: 'Cost / km',
              value:
              '₹${averageCostPerKm.toStringAsFixed(2)}',
              accent: Colors.orange,
            ),
          ),
        ],
      ),
    );
  }

  Widget _compactMetric({
    required IconData icon,
    required String label,
    required String value,
    required Color accent,
  }) {
    final colorScheme = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;

    return Column(
      children: [
        Icon(
          icon,
          color: accent,
          size: 23,
        ),
        const SizedBox(height: 7),
        FittedBox(
          fit: BoxFit.scaleDown,
          child: Text(
            value,
            style: textTheme.titleSmall?.copyWith(
              fontWeight: FontWeight.w900,
            ),
          ),
        ),
        const SizedBox(height: 3),
        Text(
          label,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          textAlign: TextAlign.center,
          style: textTheme.bodySmall?.copyWith(
            color: colorScheme.onSurfaceVariant,
          ),
        ),
      ],
    );
  }

  Widget _buildSearchField() {
    return TextField(
      controller: _searchController,
      textInputAction: TextInputAction.search,
      decoration: InputDecoration(
        hintText: 'Search station, vehicle or trip',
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

  Widget _buildFilterChips() {
    return SizedBox(
      height: 42,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        itemCount: _filters.length,
        separatorBuilder: (_, _) {
          return const SizedBox(width: 9);
        },
        itemBuilder: (context, index) {
          final filter = _filters[index];

          return FilterChip(
            selected: _selectedFilter == filter,
            avatar: filter == 'All'
                ? null
                : Icon(
              _fuelIcon(filter),
              size: 17,
            ),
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

  Widget _buildFuelLogCard(
      Map<String, dynamic> log,
      ) {
    final colorScheme = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;

    final fuelLogId = _text(
      log['id'],
      '',
    );

    final station = _text(
      log['fuelStation'],
      'Fuel Station',
    );

    final vehicleName = _text(
      log['vehicleName'],
      'Vehicle not provided',
    );

    final tripName = _text(
      log['tripName'],
      '',
    );

    final fuelType = _text(
      log['fuelType'],
      'Fuel',
    );

    final quantity = _number(
      log['quantity'],
    );

    final totalCost = _number(
      log['totalCost'],
    );

    final pricePerUnit =
    quantity > 0 ? totalCost / quantity : 0;

    final distanceSinceLastRefill = _number(
      log['distanceSinceLastRefill'],
    );

    final mileage = _number(
      log['mileage'],
    );

    final costPerKm = _number(
      log['costPerKm'],
    );

    final isFullTank =
        log['isFullTank'] == true;

    final accent = _fuelColour(fuelType);
    final unit = _quantityUnit(fuelType);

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
          _openFuelDetails(fuelLogId);
        },
        borderRadius: BorderRadius.circular(27),
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(
                18,
                18,
                10,
                15,
              ),
              child: Row(
                crossAxisAlignment:
                CrossAxisAlignment.start,
                children: [
                  Container(
                    width: 62,
                    height: 62,
                    decoration: BoxDecoration(
                      color: accent.withValues(
                        alpha: 0.14,
                      ),
                      borderRadius:
                      BorderRadius.circular(20),
                    ),
                    child: Icon(
                      _fuelIcon(fuelType),
                      color: accent,
                      size: 34,
                    ),
                  ),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Column(
                      crossAxisAlignment:
                      CrossAxisAlignment.start,
                      children: [
                        Text(
                          station,
                          maxLines: 1,
                          overflow:
                          TextOverflow.ellipsis,
                          style:
                          textTheme.titleLarge?.copyWith(
                            fontWeight:
                            FontWeight.w900,
                          ),
                        ),
                        const SizedBox(height: 5),
                        Text(
                          vehicleName,
                          maxLines: 1,
                          overflow:
                          TextOverflow.ellipsis,
                          style:
                          textTheme.bodyMedium?.copyWith(
                            color: colorScheme
                                .onSurfaceVariant,
                          ),
                        ),
                        const SizedBox(height: 9),
                        Wrap(
                          spacing: 8,
                          runSpacing: 7,
                          children: [
                            _badge(
                              label: fuelType,
                              accent: accent,
                              icon: _fuelIcon(fuelType),
                            ),
                            if (tripName.isNotEmpty)
                              _badge(
                                label: tripName,
                                accent: colorScheme.primary,
                                icon: Icons.route_rounded,
                              ),
                          ],
                        ),
                      ],
                    ),
                  ),
                  IconButton(
                    tooltip: 'View details',
                    onPressed: () {
                      _openFuelDetails(fuelLogId);
                    },
                    icon: const Icon(
                      Icons.arrow_forward_ios_rounded,
                      size: 18,
                    ),
                  ),
                ],
              ),
            ),
            Padding(
              padding: const EdgeInsets.symmetric(
                horizontal: 18,
              ),
              child: Row(
                children: [
                  Expanded(
                    child: _informationCard(
                      icon: Icons.route_rounded,
                      title: 'Distance',
                      value: distanceSinceLastRefill > 0
                          ? '${_formatNumber(distanceSinceLastRefill)} km'
                          : 'First log',
                      accent: Colors.blue,
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: _informationCard(
                      icon: Icons.eco_outlined,
                      title: 'Mileage',
                      value: mileage > 0
                          ? '${mileage.toStringAsFixed(1)} km/$unit'
                          : isFullTank
                          ? 'Pending'
                          : 'Partial',
                      accent: Colors.green,
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: _informationCard(
                      icon: Icons.calculate_outlined,
                      title: 'Cost / km',
                      value: costPerKm > 0
                          ? '₹${costPerKm.toStringAsFixed(2)}'
                          : _formatCurrency(totalCost),
                      accent: Colors.orange,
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
                      _formatDate(log['fuelDate']),
                      style:
                      textTheme.bodySmall?.copyWith(
                        color:
                        colorScheme.onSurfaceVariant,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                  TextButton.icon(
                    onPressed: () {
                      _openFuelDetails(fuelLogId);
                    },
                    icon: const Icon(
                      Icons.visibility_outlined,
                      size: 18,
                    ),
                    label: const Text('Details'),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _badge({
    required String label,
    required Color accent,
    required IconData icon,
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
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(
            icon,
            size: 14,
            color: accent,
          ),
          const SizedBox(width: 5),
          Text(
            label,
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

  Widget _informationCard({
    required IconData icon,
    required String title,
    required String value,
    required Color accent,
  }) {
    final colorScheme = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;

    return Container(
      constraints: const BoxConstraints(
        minHeight: 100,
      ),
      padding: const EdgeInsets.symmetric(
        horizontal: 8,
        vertical: 12,
      ),
      decoration: BoxDecoration(
        color: colorScheme.surfaceContainerHighest,
        borderRadius: BorderRadius.circular(18),
      ),
      child: Column(
        children: [
          Icon(
            icon,
            color: accent,
            size: 22,
          ),
          const SizedBox(height: 8),
          FittedBox(
            fit: BoxFit.scaleDown,
            child: Text(
              value,
              maxLines: 1,
              style: textTheme.titleSmall?.copyWith(
                fontWeight: FontWeight.w900,
              ),
            ),
          ),
          const SizedBox(height: 4),
          Text(
            title,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            textAlign: TextAlign.center,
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
              Icons.local_gas_station_outlined,
              size: 48,
              color: colorScheme.onPrimaryContainer,
            ),
          ),
          const SizedBox(height: 20),
          Text(
            'No fuel logs found',
            style: textTheme.titleLarge?.copyWith(
              fontWeight: FontWeight.w900,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            'Add your first refill to track fuel quantity, '
                'cost and vehicle expenses.',
            textAlign: TextAlign.center,
            style: textTheme.bodyMedium?.copyWith(
              color: colorScheme.onSurfaceVariant,
              height: 1.45,
            ),
          ),
          const SizedBox(height: 20),
          FilledButton.icon(
            onPressed: _openAddFuelLog,
            icon: const Icon(Icons.add_rounded),
            label: const Text('Add First Fuel Log'),
          ),
        ],
      ),
    );
  }

  Widget _buildNoResults() {
    final colorScheme = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;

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
            'No matching fuel logs',
            style: textTheme.titleMedium?.copyWith(
              fontWeight: FontWeight.w800,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            'Try changing your search or fuel filter.',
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
        title: const Text('Fuel Logs'),
      ),
      floatingActionButton:
      FloatingActionButton.extended(
        onPressed: _openAddFuelLog,
        icon: const Icon(Icons.add_rounded),
        label: const Text('Add Fuel'),
      ),
      body: StreamBuilder<
          QuerySnapshot<Map<String, dynamic>>>(
        stream: _fuelService.getFuelLogs(),
        builder: (context, snapshot) {
          if (snapshot.hasError) {
            return Center(
              child: Padding(
                padding: const EdgeInsets.all(24),
                child: Text(
                  'Unable to load fuel logs.\n'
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

          final allLogs =
              snapshot.data?.docs.map((document) {
                final data = document.data();

                return <String, dynamic>{
                  ...data,
                  'id': data['id'] ?? document.id,
                };
              }).toList() ??
                  <Map<String, dynamic>>[];

          final filteredLogs = allLogs.where((log) {
            return _matchesSearch(log) &&
                _matchesFilter(log);
          }).toList();

          final totalQuantity = allLogs.fold<double>(
            0,
                (total, log) {
              return total + _number(log['quantity']);
            },
          );

          final totalCost = allLogs.fold<double>(
            0,
                (total, log) {
              return total + _number(log['totalCost']);
            },
          );

          final totalTrackedDistance =
          allLogs.fold<double>(
            0,
                (total, log) {
              return total +
                  _number(
                    log['distanceSinceLastRefill'],
                  );
            },
          );

          final validMileageLogs = allLogs.where(
                (log) => _number(log['mileage']) > 0,
          );

          final averageMileage =
          validMileageLogs.isEmpty
              ? 0.0
              : validMileageLogs.fold<double>(
            0,
                (total, log) =>
            total +
                _number(log['mileage']),
          ) /
              validMileageLogs.length;

          final validCostLogs = allLogs.where(
                (log) => _number(log['costPerKm']) > 0,
          );

          final averageCostPerKm =
          validCostLogs.isEmpty
              ? 0.0
              : validCostLogs.fold<double>(
            0,
                (total, log) =>
            total +
                _number(log['costPerKm']),
          ) /
              validCostLogs.length;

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
                  totalLogs: allLogs.length,
                  totalQuantity: totalQuantity,
                  totalCost: totalCost,
                  averageMileage: averageMileage,
                ),
                const SizedBox(height: 16),
                _buildAutomationOverview(
                  totalDistance: totalTrackedDistance,
                  averageMileage: averageMileage,
                  averageCostPerKm: averageCostPerKm,
                ),
                const SizedBox(height: 24),
                _buildSearchField(),
                const SizedBox(height: 14),
                _buildFilterChips(),
                const SizedBox(height: 24),
                if (allLogs.isEmpty)
                  _buildEmptyState()
                else if (filteredLogs.isEmpty)
                  _buildNoResults()
                else
                  ...filteredLogs.map(
                    _buildFuelLogCard,
                  ),
              ],
            ),
          );
        },
      ),
    );
  }
}