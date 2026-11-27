import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';

import '../services/fuel_log_service.dart';
import 'edit_fuel_log_screen.dart';

class FuelLogDetailsScreen extends StatefulWidget {
  final String fuelLogId;

  const FuelLogDetailsScreen({
    super.key,
    required this.fuelLogId,
  });

  @override
  State<FuelLogDetailsScreen> createState() =>
      _FuelLogDetailsScreenState();
}

class _FuelLogDetailsScreenState
    extends State<FuelLogDetailsScreen> {
  final FuelLogService _fuelService = FuelLogService();

  bool _isLoading = true;
  Map<String, dynamic>? _fuelLog;

  @override
  void initState() {
    super.initState();
    _loadFuelLog();
  }

  Future<void> _loadFuelLog() async {
    if (mounted) {
      setState(() {
        _isLoading = true;
      });
    }

    try {
      final snapshot = await _fuelService.getFuelLog(
        widget.fuelLogId,
      );

      if (!mounted) return;

      setState(() {
        _fuelLog = snapshot.exists ? snapshot.data() : null;
        _isLoading = false;
      });
    } catch (error) {
      if (!mounted) return;

      setState(() {
        _isLoading = false;
      });

      _showMessage(
        'Unable to load fuel log: $error',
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

      case 'ev charging':
      case 'electric':
        return 'kWh';

      default:
        return 'L';
    }
  }

  String _priceUnit(String fuelType) {
    switch (fuelType.toLowerCase()) {
      case 'cng':
        return 'kg';

      case 'ev charging':
      case 'electric':
        return 'kWh';

      default:
        return 'L';
    }
  }

  IconData _fuelIcon(String fuelType) {
    switch (fuelType.toLowerCase()) {
      case 'cng':
        return Icons.gas_meter_rounded;

      case 'ev charging':
      case 'electric':
        return Icons.ev_station_rounded;

      case 'diesel':
        return Icons.local_shipping_outlined;

      default:
        return Icons.local_gas_station_rounded;
    }
  }

  Color _fuelAccent(String fuelType) {
    switch (fuelType.toLowerCase()) {
      case 'petrol':
        return Colors.orange;

      case 'diesel':
        return Colors.blueGrey;

      case 'cng':
        return Colors.green;

      case 'ev charging':
      case 'electric':
        return Colors.teal;

      default:
        return Colors.blue;
    }
  }

  IconData _paymentIcon(String method) {
    switch (method.toLowerCase()) {
      case 'cash':
        return Icons.payments_outlined;

      case 'upi':
        return Icons.qr_code_rounded;

      case 'credit card':
        return Icons.credit_card_rounded;

      case 'debit card':
        return Icons.payment_rounded;

      case 'wallet':
        return Icons.account_balance_wallet_outlined;

      default:
        return Icons.payment_rounded;
    }
  }

  double get _quantity {
    return _number(_fuelLog?['quantity']);
  }

  double get _pricePerUnit {
    final storedPrice = _number(
      _fuelLog?['pricePerUnit'],
    );

    if (storedPrice > 0) {
      return storedPrice;
    }

    if (_quantity <= 0) {
      return 0;
    }

    return _totalCost / _quantity;
  }

  double get _totalCost {
    return _number(_fuelLog?['totalCost']);
  }

  double get _odometer {
    return _number(_fuelLog?['odometerReading']);
  }

  String get _fuelType {
    return _text(
      _fuelLog?['fuelType'],
      'Fuel',
    );
  }

  String get _fuelStation {
    return _text(
      _fuelLog?['fuelStation'],
      'Fuel Station',
    );
  }

  String get _vehicleName {
    return _text(
      _fuelLog?['vehicleName'],
      'Vehicle not provided',
    );
  }

  String get _tripName {
    return _text(
      _fuelLog?['tripName'],
      '',
    );
  }

  String get _paymentMethod {
    return _text(
      _fuelLog?['paymentMethod'],
      'Not provided',
    );
  }

  String get _notes {
    return _text(
      _fuelLog?['notes'],
      '',
    );
  }

  void _showMessage(
      String message, {
        bool isError = true,
      }) {
    if (!mounted) return;

    final colorScheme = Theme.of(context).colorScheme;

    ScaffoldMessenger.of(context).hideCurrentSnackBar();

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        backgroundColor: isError
            ? colorScheme.error
            : const Color(0xFF168A48),
        behavior: SnackBarBehavior.floating,
      ),
    );
  }

  Future<void> _editFuelLog() async {
    final result = await Navigator.push<bool>(
      context,
      MaterialPageRoute(
        builder: (_) => EditFuelLogScreen(
          fuelLogId: widget.fuelLogId,
        ),
      ),
    );

    if (!mounted) return;

    if (result == true) {
      await _loadFuelLog();

      if (!mounted) return;

      _showMessage(
        'Fuel log updated successfully',
        isError: false,
      );
    }
  }

  Future<void> _deleteFuelLog() async {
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
          title: const Text('Delete fuel log?'),
          content: Text(
            'Are you sure you want to delete the fuel entry '
                'from "$_fuelStation"? This action cannot be undone.',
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
      await _fuelService.deleteFuelLog(
        widget.fuelLogId,
      );

      if (!mounted) return;

      Navigator.pop(context, true);
    } catch (error) {
      _showMessage(
        'Unable to delete fuel log: $error',
      );
    }
  }

  Widget _buildHeroCard() {
    final colorScheme = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;
    final accent = _fuelAccent(_fuelType);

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
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                width: 72,
                height: 72,
                decoration: BoxDecoration(
                  color: colorScheme.onPrimary.withValues(
                    alpha: 0.15,
                  ),
                  borderRadius: BorderRadius.circular(22),
                ),
                child: Icon(
                  _fuelIcon(_fuelType),
                  size: 39,
                  color: colorScheme.onPrimary,
                ),
              ),
              const SizedBox(width: 15),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      _fuelStation,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: textTheme.headlineSmall?.copyWith(
                        color: colorScheme.onPrimary,
                        fontWeight: FontWeight.w900,
                      ),
                    ),
                    const SizedBox(height: 9),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 11,
                        vertical: 7,
                      ),
                      decoration: BoxDecoration(
                        color: colorScheme.onPrimary.withValues(
                          alpha: 0.15,
                        ),
                        borderRadius: BorderRadius.circular(20),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(
                            _fuelIcon(_fuelType),
                            color: colorScheme.onPrimary,
                            size: 15,
                          ),
                          const SizedBox(width: 6),
                          Text(
                            _fuelType,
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
          const SizedBox(height: 22),
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(15),
            decoration: BoxDecoration(
              color: colorScheme.onPrimary.withValues(
                alpha: 0.12,
              ),
              borderRadius: BorderRadius.circular(19),
            ),
            child: Row(
              children: [
                Icon(
                  Icons.calendar_month_rounded,
                  color: colorScheme.onPrimary,
                  size: 21,
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(
                    _formatDate(_fuelLog?['fuelDate']),
                    style: textTheme.titleSmall?.copyWith(
                      color: colorScheme.onPrimary,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ),
                Container(
                  width: 9,
                  height: 9,
                  decoration: BoxDecoration(
                    color: accent,
                    shape: BoxShape.circle,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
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

  Widget _buildVehicleTripCard() {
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
      child: Column(
        children: [
          _detailRow(
            icon: Icons.directions_car_filled_rounded,
            title: 'Vehicle',
            value: _vehicleName,
            accent: Colors.blue,
          ),
          Padding(
            padding: const EdgeInsets.symmetric(
              vertical: 14,
            ),
            child: Divider(
              color: colorScheme.outlineVariant,
              height: 1,
            ),
          ),
          _detailRow(
            icon: Icons.route_rounded,
            title: 'Connected trip',
            value: _tripName.isEmpty
                ? 'No trip selected'
                : _tripName,
            accent: Colors.orange,
          ),
        ],
      ),
    );
  }

  Widget _detailRow({
    required IconData icon,
    required String title,
    required String value,
    required Color accent,
  }) {
    final colorScheme = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;

    return Row(
      children: [
        Container(
          width: 48,
          height: 48,
          decoration: BoxDecoration(
            color: accent.withValues(alpha: 0.14),
            borderRadius: BorderRadius.circular(15),
          ),
          child: Icon(
            icon,
            color: accent,
            size: 25,
          ),
        ),
        const SizedBox(width: 13),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                title,
                style: textTheme.bodySmall?.copyWith(
                  color: colorScheme.onSurfaceVariant,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                value,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: textTheme.titleSmall?.copyWith(
                  fontWeight: FontWeight.w900,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _metricCard({
    required IconData icon,
    required String title,
    required String value,
    required Color accent,
  }) {
    final colorScheme = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;

    return Container(
      constraints: const BoxConstraints(
        minHeight: 116,
      ),
      padding: const EdgeInsets.all(15),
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
            title,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: textTheme.bodySmall?.copyWith(
              color: colorScheme.onSurfaceVariant,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildFuelSummary() {
    final unit = _quantityUnit(_fuelType);

    return LayoutBuilder(
      builder: (context, constraints) {
        final cardWidth = (constraints.maxWidth - 12) / 2;

        return Wrap(
          spacing: 12,
          runSpacing: 12,
          children: [
            SizedBox(
              width: cardWidth,
              child: _metricCard(
                icon: Icons.water_drop_outlined,
                title: 'Quantity',
                value:
                '${_formatNumber(_quantity)} $unit',
                accent: _fuelAccent(_fuelType),
              ),
            ),
            SizedBox(
              width: cardWidth,
              child: _metricCard(
                icon: Icons.currency_rupee_rounded,
                title:
                'Price per ${_priceUnit(_fuelType)}',
                value:
                '₹${_pricePerUnit.toStringAsFixed(2)}',
                accent: Colors.orange,
              ),
            ),
            SizedBox(
              width: cardWidth,
              child: _metricCard(
                icon:
                Icons.account_balance_wallet_rounded,
                title: 'Total cost',
                value: _formatCurrency(_totalCost),
                accent: Colors.purple,
              ),
            ),
            SizedBox(
              width: cardWidth,
              child: _metricCard(
                icon: Icons.speed_rounded,
                title: 'Odometer',
                value:
                '${_formatNumber(_odometer)} km',
                accent: Colors.blue,
              ),
            ),
          ],
        );
      },
    );
  }

  Widget _buildPaymentDateCard() {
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
      child: Column(
        children: [
          _detailRow(
            icon: _paymentIcon(_paymentMethod),
            title: 'Payment method',
            value: _paymentMethod,
            accent: Colors.teal,
          ),
          Padding(
            padding: const EdgeInsets.symmetric(
              vertical: 14,
            ),
            child: Divider(
              color: colorScheme.outlineVariant,
              height: 1,
            ),
          ),
          _detailRow(
            icon: Icons.calendar_month_rounded,
            title: 'Fuel date',
            value: _formatDate(
              _fuelLog?['fuelDate'],
            ),
            accent: Colors.orange,
          ),
        ],
      ),
    );
  }

  Widget _buildNotesCard() {
    final colorScheme = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: colorScheme.surfaceContainer,
        borderRadius: BorderRadius.circular(24),
        border: Border.all(
          color: colorScheme.outlineVariant,
        ),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 45,
            height: 45,
            decoration: BoxDecoration(
              color: colorScheme.primaryContainer,
              borderRadius: BorderRadius.circular(14),
            ),
            child: Icon(
              Icons.note_alt_outlined,
              color: colorScheme.onPrimaryContainer,
            ),
          ),
          const SizedBox(width: 13),
          Expanded(
            child: Text(
              _notes.isEmpty
                  ? 'No notes were added for this fuel entry.'
                  : _notes,
              style: textTheme.bodyMedium?.copyWith(
                color: _notes.isEmpty
                    ? colorScheme.onSurfaceVariant
                    : colorScheme.onSurface,
                height: 1.5,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildCostInsight() {
    final colorScheme = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;

    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: colorScheme.tertiaryContainer,
        borderRadius: BorderRadius.circular(23),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(
            Icons.insights_rounded,
            color: colorScheme.onTertiaryContainer,
            size: 27,
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Text(
              'This refill added ${_formatNumber(_quantity)} '
                  '${_quantityUnit(_fuelType)} at '
                  '₹${_pricePerUnit.toStringAsFixed(2)} per '
                  '${_priceUnit(_fuelType)}, for a total of '
                  '${_formatCurrency(_totalCost)}.',
              style: textTheme.bodyMedium?.copyWith(
                color: colorScheme.onTertiaryContainer,
                height: 1.5,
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
            height: 55,
            child: FilledButton.icon(
              onPressed: _editFuelLog,
              icon: const Icon(
                Icons.edit_outlined,
              ),
              label: const Text(
                'Edit Log',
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
            height: 55,
            child: OutlinedButton.icon(
              onPressed: _deleteFuelLog,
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

  Widget _buildNotFoundScreen() {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Fuel Log Details'),
      ),
      body: Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(
                Icons.local_gas_station_outlined,
                size: 72,
              ),
              const SizedBox(height: 18),
              Text(
                'Fuel log not found',
                style: Theme.of(context)
                    .textTheme
                    .titleLarge
                    ?.copyWith(
                  fontWeight: FontWeight.w900,
                ),
              ),
              const SizedBox(height: 8),
              const Text(
                'This fuel entry may have been deleted or is unavailable.',
                textAlign: TextAlign.center,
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
      ),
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

    if (_fuelLog == null) {
      return _buildNotFoundScreen();
    }

    return Scaffold(
      appBar: AppBar(
        title: const Text('Fuel Log Details'),
        actions: [
          IconButton(
            tooltip: 'Refresh',
            onPressed: _loadFuelLog,
            icon: const Icon(
              Icons.refresh_rounded,
            ),
          ),
        ],
      ),
      body: RefreshIndicator(
        onRefresh: _loadFuelLog,
        child: ListView(
          physics: const AlwaysScrollableScrollPhysics(),
          padding: const EdgeInsets.fromLTRB(
            18,
            16,
            18,
            35,
          ),
          children: [
            _buildHeroCard(),

            const SizedBox(height: 28),

            _sectionTitle(
              icon: Icons.directions_car_outlined,
              title: 'Vehicle and trip',
              subtitle:
              'Vehicle and optional journey connected to this refill.',
            ),

            const SizedBox(height: 15),

            _buildVehicleTripCard(),

            const SizedBox(height: 28),

            _sectionTitle(
              icon: Icons.analytics_outlined,
              title: 'Fuel summary',
              subtitle:
              'Quantity, unit price, total cost and odometer.',
            ),

            const SizedBox(height: 15),

            _buildFuelSummary(),

            const SizedBox(height: 28),

            _sectionTitle(
              icon: Icons.payment_outlined,
              title: 'Payment information',
              subtitle:
              'Payment method and date of this fuel entry.',
            ),

            const SizedBox(height: 15),

            _buildPaymentDateCard(),

            const SizedBox(height: 28),

            _sectionTitle(
              icon: Icons.notes_rounded,
              title: 'Notes',
              subtitle:
              'Additional information saved with this refill.',
            ),

            const SizedBox(height: 15),

            _buildNotesCard(),

            const SizedBox(height: 20),

            _buildCostInsight(),

            const SizedBox(height: 27),

            _buildActionButtons(),
          ],
        ),
      ),
    );
  }
}