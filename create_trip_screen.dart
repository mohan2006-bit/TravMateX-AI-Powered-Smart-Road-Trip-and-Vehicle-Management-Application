import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:uuid/uuid.dart';

import '../../models/trip_model.dart';
import '../../services/trip_service.dart';

class CreateTripScreen extends StatefulWidget {
  final String? initialTripName;
  final String? initialStartLocation;
  final String? initialDestination;
  final double? initialDistance;
  final DateTime? initialStartDate;
  final DateTime? initialEndDate;
  final String initialStatus;

  const CreateTripScreen({
    super.key,
    this.initialTripName,
    this.initialStartLocation,
    this.initialDestination,
    this.initialDistance,
    this.initialStartDate,
    this.initialEndDate,
    this.initialStatus = 'Upcoming',
  });

  @override
  State<CreateTripScreen> createState() =>
      _CreateTripScreenState();
}

class _CreateTripScreenState extends State<CreateTripScreen> {
  final GlobalKey<FormState> _formKey = GlobalKey<FormState>();

  final TripService _tripService = TripService();
  final Uuid _uuid = const Uuid();

  final TextEditingController _tripNameController =
  TextEditingController();

  final TextEditingController _startLocationController =
  TextEditingController();

  final TextEditingController _destinationController =
  TextEditingController();

  final TextEditingController _distanceController =
  TextEditingController();

  final TextEditingController _fuelPriceController =
  TextEditingController();

  final TextEditingController _otherExpenseController =
  TextEditingController();

  bool _isLoadingVehicles = true;
  bool _isSaving = false;

  DateTime? _startDate;
  DateTime? _endDate;

  String? _selectedVehicleId;
  String? _selectedVehicleName;
  String _selectedStatus = 'Upcoming';

  double _selectedMileage = 0;
  double _selectedCapacity = 0;
  String _selectedFuelType = '';

  List<Map<String, dynamic>> _vehicles = [];

  final List<String> _tripStatuses = const [
    'Upcoming',
    'Active',
    'Completed',
  ];

  @override
  void initState() {
    super.initState();

    _tripNameController.text =
        widget.initialTripName?.trim() ?? '';
    _startLocationController.text =
        widget.initialStartLocation?.trim() ?? '';
    _destinationController.text =
        widget.initialDestination?.trim() ?? '';

    final initialDistance = widget.initialDistance;
    if (initialDistance != null && initialDistance > 0) {
      _distanceController.text =
          initialDistance.toStringAsFixed(1);
    }

    _startDate = widget.initialStartDate;
    _endDate = widget.initialEndDate;

    if (_tripStatuses.contains(widget.initialStatus)) {
      _selectedStatus = widget.initialStatus;
    }

    _loadVehicles();

    _distanceController.addListener(_refreshCalculation);
    _fuelPriceController.addListener(_refreshCalculation);
    _otherExpenseController.addListener(_refreshCalculation);
  }

  @override
  void dispose() {
    _tripNameController.dispose();
    _startLocationController.dispose();
    _destinationController.dispose();
    _distanceController.dispose();
    _fuelPriceController.dispose();
    _otherExpenseController.dispose();

    super.dispose();
  }

  void _refreshCalculation() {
    if (mounted) {
      setState(() {});
    }
  }

  Future<void> _loadVehicles() async {
    final user = FirebaseAuth.instance.currentUser;

    if (user == null) {
      if (mounted) {
        setState(() {
          _isLoadingVehicles = false;
        });
      }

      return;
    }

    try {
      final snapshot = await FirebaseFirestore.instance
          .collection('users')
          .doc(user.uid)
          .collection('vehicles')
          .orderBy('vehicleName')
          .get();

      final loadedVehicles = snapshot.docs.map((document) {
        final data = document.data();

        return <String, dynamic>{
          ...data,
          'id': data['id'] ?? document.id,
        };
      }).toList();

      if (!mounted) return;

      setState(() {
        _vehicles = loadedVehicles;
        _isLoadingVehicles = false;
      });
    } catch (error) {
      if (!mounted) return;

      setState(() {
        _isLoadingVehicles = false;
      });

      _showMessage(
        'Unable to load vehicles: $error',
      );
    }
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

  String _text(
      dynamic value, [
        String fallback = '',
      ]) {
    final text = value?.toString().trim() ?? '';

    return text.isEmpty ? fallback : text;
  }

  String _formatNumber(double value) {
    if (value == value.roundToDouble()) {
      return value.toStringAsFixed(0);
    }

    return value.toStringAsFixed(2);
  }

  double get _distance {
    return double.tryParse(
      _distanceController.text.trim(),
    ) ??
        0;
  }

  double get _fuelPrice {
    return double.tryParse(
      _fuelPriceController.text.trim(),
    ) ??
        0;
  }

  double get _otherExpense {
    return double.tryParse(
      _otherExpenseController.text.trim(),
    ) ??
        0;
  }

  double get _estimatedFuelQuantity {
    if (_distance <= 0 || _selectedMileage <= 0) {
      return 0;
    }

    if (_selectedFuelType.toLowerCase() == 'electric') {
      if (_selectedCapacity <= 0) {
        return 0;
      }

      return (_distance / _selectedMileage) *
          _selectedCapacity;
    }

    return _distance / _selectedMileage;
  }

  double get _estimatedFuelCost {
    return _estimatedFuelQuantity * _fuelPrice;
  }

  double get _estimatedTotalExpense {
    return _estimatedFuelCost + _otherExpense;
  }

  String get _fuelPriceLabel {
    switch (_selectedFuelType.toLowerCase()) {
      case 'electric':
        return 'Electricity Price (₹/kWh)';

      case 'cng':
        return 'CNG Price (₹/kg)';

      default:
        return 'Fuel Price (₹/L)';
    }
  }

  String get _fuelPriceHint {
    switch (_selectedFuelType.toLowerCase()) {
      case 'electric':
        return 'Example: 8';

      case 'cng':
        return 'Example: 90';

      case 'diesel':
        return 'Example: 94';

      default:
        return 'Example: 102';
    }
  }

  String get _quantityUnit {
    switch (_selectedFuelType.toLowerCase()) {
      case 'electric':
        return 'kWh';

      case 'cng':
        return 'kg';

      default:
        return 'L';
    }
  }

  Future<void> _pickStartDate() async {
    final now = DateTime.now();

    final pickedDate = await showDatePicker(
      context: context,
      initialDate: _startDate ?? now,
      firstDate: DateTime(
        now.year,
        now.month,
        now.day,
      ),
      lastDate: DateTime(2035),
    );

    if (pickedDate == null || !mounted) {
      return;
    }

    setState(() {
      _startDate = pickedDate;

      if (_endDate != null &&
          _endDate!.isBefore(pickedDate)) {
        _endDate = null;
      }
    });
  }

  Future<void> _pickEndDate() async {
    final firstDate = _startDate ?? DateTime.now();

    final pickedDate = await showDatePicker(
      context: context,
      initialDate: _endDate ?? firstDate,
      firstDate: firstDate,
      lastDate: DateTime(2035),
    );

    if (pickedDate == null || !mounted) {
      return;
    }

    setState(() {
      _endDate = pickedDate;
    });
  }

  String _formatDate(DateTime? date) {
    if (date == null) {
      return 'Not selected';
    }

    final day = date.day.toString().padLeft(2, '0');
    final month = date.month.toString().padLeft(2, '0');

    return '$day/$month/${date.year}';
  }

  void _selectVehicle(String? vehicleId) {
    if (vehicleId == null) {
      return;
    }

    final selectedVehicle = _vehicles.firstWhere(
          (vehicle) => vehicle['id'] == vehicleId,
    );

    setState(() {
      _selectedVehicleId = vehicleId;

      _selectedVehicleName = _text(
        selectedVehicle['vehicleName'],
        'Vehicle',
      );

      _selectedFuelType = _text(
        selectedVehicle['fuelType'],
      );

      _selectedMileage = _number(
        selectedVehicle['mileage'],
      );

      _selectedCapacity = _number(
        selectedVehicle['tankCapacity'],
      );

      _fuelPriceController.clear();
    });
  }

  void _showMessage(
      String message, {
        bool isError = true,
      }) {
    if (!mounted) return;

    final colourScheme = Theme.of(context).colorScheme;

    ScaffoldMessenger.of(context).hideCurrentSnackBar();

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        backgroundColor: isError
            ? colourScheme.error
            : const Color(0xFF168A48),
        behavior: SnackBarBehavior.floating,
      ),
    );
  }

  String? _requiredValidator(
      String? value,
      String fieldName,
      ) {
    final text = value?.trim() ?? '';

    if (text.isEmpty) {
      return 'Enter $fieldName';
    }

    if (text.length < 2) {
      return '$fieldName is too short';
    }

    return null;
  }

  String? _positiveNumberValidator(
      String? value,
      String fieldName,
      ) {
    final text = value?.trim() ?? '';

    if (text.isEmpty) {
      return 'Enter $fieldName';
    }

    final number = double.tryParse(text);

    if (number == null) {
      return 'Enter a valid number';
    }

    if (number <= 0) {
      return '$fieldName must be greater than zero';
    }

    return null;
  }

  Future<void> _saveTrip() async {
    FocusScope.of(context).unfocus();

    if (!_formKey.currentState!.validate()) {
      return;
    }

    if (_selectedVehicleId == null ||
        _selectedVehicleName == null) {
      _showMessage('Select a vehicle');

      return;
    }

    if (_startDate == null || _endDate == null) {
      _showMessage(
        'Select both the start and end dates.',
      );

      return;
    }

    final user = FirebaseAuth.instance.currentUser;

    if (user == null) {
      _showMessage('Please log in again.');

      return;
    }

    setState(() {
      _isSaving = true;
    });

    try {
      final trip = TripModel(
        id: _uuid.v4(),
        userId: user.uid,
        tripName: _tripNameController.text.trim(),
        startLocation:
        _startLocationController.text.trim(),
        destination:
        _destinationController.text.trim(),
        vehicleId: _selectedVehicleId!,
        vehicleName: _selectedVehicleName!,
        startDate: _startDate!,
        endDate: _endDate!,
        totalDistance: _distance,
        estimatedFuelCost: _estimatedFuelCost,
        estimatedExpense: _estimatedTotalExpense,
        status: _selectedStatus,
        createdAt: Timestamp.now(),
      );

      await _tripService.addTrip(trip);

      if (!mounted) return;

      Navigator.pop(context, trip.id);
    } catch (error) {
      _showMessage(
        'Unable to create trip: $error',
      );
    } finally {
      if (mounted) {
        setState(() {
          _isSaving = false;
        });
      }
    }
  }

  InputDecoration _inputDecoration({
    required String label,
    required String hint,
    required IconData icon,
    String? helperText,
  }) {
    return InputDecoration(
      labelText: label,
      hintText: hint,
      helperText: helperText,
      prefixIcon: Icon(icon),
      contentPadding: const EdgeInsets.symmetric(
        horizontal: 18,
        vertical: 18,
      ),
    );
  }

  Widget _sectionTitle({
    required IconData icon,
    required String title,
    required String subtitle,
  }) {
    final colourScheme = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;

    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Container(
          width: 44,
          height: 44,
          decoration: BoxDecoration(
            color: colourScheme.primaryContainer,
            borderRadius: BorderRadius.circular(14),
          ),
          child: Icon(
            icon,
            color: colourScheme.onPrimaryContainer,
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
                  color: colourScheme.onSurfaceVariant,
                  height: 1.4,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildHeroCard() {
    final colourScheme = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(22),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            colourScheme.primary,
            colourScheme.secondary,
          ],
        ),
        borderRadius: BorderRadius.circular(28),
        boxShadow: [
          BoxShadow(
            color: colourScheme.primary.withValues(
              alpha: 0.24,
            ),
            blurRadius: 26,
            offset: const Offset(0, 13),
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
                  'Plan a new journey',
                  style: textTheme.headlineSmall?.copyWith(
                    color: colourScheme.onPrimary,
                    fontWeight: FontWeight.w900,
                  ),
                ),
                const SizedBox(height: 8),
                Text(
                  'Enter the route and vehicle details. '
                      'TravMateX will estimate the fuel cost automatically.',
                  style: textTheme.bodyMedium?.copyWith(
                    color: colourScheme.onPrimary.withValues(
                      alpha: 0.85,
                    ),
                    height: 1.45,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 15),
          Container(
            width: 82,
            height: 82,
            decoration: BoxDecoration(
              color: colourScheme.onPrimary.withValues(
                alpha: 0.15,
              ),
              shape: BoxShape.circle,
            ),
            child: Icon(
              Icons.add_road_rounded,
              size: 44,
              color: colourScheme.onPrimary,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildVehicleInformation() {
    final colourScheme = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;

    if (_selectedVehicleId == null) {
      return const SizedBox.shrink();
    }

    return Container(
      padding: const EdgeInsets.all(17),
      decoration: BoxDecoration(
        color: colourScheme.primaryContainer,
        borderRadius: BorderRadius.circular(22),
      ),
      child: Row(
        children: [
          Icon(
            _selectedFuelType.toLowerCase() == 'electric'
                ? Icons.electric_car_rounded
                : Icons.directions_car_rounded,
            color: colourScheme.onPrimaryContainer,
            size: 33,
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  _selectedVehicleName ?? 'Vehicle',
                  style: textTheme.titleMedium?.copyWith(
                    color:
                    colourScheme.onPrimaryContainer,
                    fontWeight: FontWeight.w900,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  _selectedFuelType.toLowerCase() ==
                      'electric'
                      ? '$_selectedFuelType • '
                      '${_formatNumber(_selectedMileage)} km range'
                      : _selectedFuelType.toLowerCase() ==
                      'cng'
                      ? '$_selectedFuelType • '
                      '${_formatNumber(_selectedMileage)} km/kg'
                      : '$_selectedFuelType • '
                      '${_formatNumber(_selectedMileage)} km/L',
                  style: textTheme.bodySmall?.copyWith(
                    color: colourScheme
                        .onPrimaryContainer
                        .withValues(alpha: 0.75),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _dateCard({
    required String title,
    required DateTime? date,
    required IconData icon,
    required VoidCallback onTap,
  }) {
    final colourScheme = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;

    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(20),
      child: Ink(
        padding: const EdgeInsets.all(15),
        decoration: BoxDecoration(
          color: colourScheme.surfaceContainer,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(
            color: colourScheme.outlineVariant,
          ),
        ),
        child: Row(
          children: [
            Container(
              width: 43,
              height: 43,
              decoration: BoxDecoration(
                color: colourScheme.primaryContainer,
                borderRadius: BorderRadius.circular(13),
              ),
              child: Icon(
                icon,
                color: colourScheme.onPrimaryContainer,
              ),
            ),
            const SizedBox(width: 11),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: textTheme.bodySmall?.copyWith(
                      color:
                      colourScheme.onSurfaceVariant,
                    ),
                  ),
                  const SizedBox(height: 3),
                  Text(
                    _formatDate(date),
                    style: textTheme.titleSmall?.copyWith(
                      fontWeight: FontWeight.w800,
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

  Widget _summaryCard({
    required IconData icon,
    required String title,
    required String value,
    required Color accent,
  }) {
    final colourScheme = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;

    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: colourScheme.surfaceContainer,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(
          color: colourScheme.outlineVariant,
        ),
      ),
      child: Column(
        children: [
          Icon(
            icon,
            color: accent,
            size: 26,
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
          const SizedBox(height: 3),
          Text(
            title,
            textAlign: TextAlign.center,
            style: textTheme.bodySmall?.copyWith(
              color: colourScheme.onSurfaceVariant,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildCostSummary() {
    return Row(
      children: [
        Expanded(
          child: _summaryCard(
            icon: Icons.local_gas_station_rounded,
            title: 'Fuel required',
            value:
            '${_formatNumber(_estimatedFuelQuantity)} $_quantityUnit',
            accent: Colors.green,
          ),
        ),
        const SizedBox(width: 10),
        Expanded(
          child: _summaryCard(
            icon:
            Icons.currency_rupee_rounded,
            title: 'Fuel cost',
            value:
            '₹${_estimatedFuelCost.toStringAsFixed(0)}',
            accent: Colors.orange,
          ),
        ),
        const SizedBox(width: 10),
        Expanded(
          child: _summaryCard(
            icon:
            Icons.account_balance_wallet_rounded,
            title: 'Total cost',
            value:
            '₹${_estimatedTotalExpense.toStringAsFixed(0)}',
            accent: Colors.purple,
          ),
        ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Create Trip'),
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          keyboardDismissBehavior:
          ScrollViewKeyboardDismissBehavior.onDrag,
          padding: const EdgeInsets.fromLTRB(
            18,
            16,
            18,
            36,
          ),
          child: Form(
            key: _formKey,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                _buildHeroCard(),

                const SizedBox(height: 27),

                _sectionTitle(
                  icon: Icons.route_outlined,
                  title: 'Journey information',
                  subtitle:
                  'Enter a name and route for this trip.',
                ),

                const SizedBox(height: 16),

                TextFormField(
                  controller: _tripNameController,
                  textCapitalization:
                  TextCapitalization.words,
                  textInputAction: TextInputAction.next,
                  decoration: _inputDecoration(
                    label: 'Trip name',
                    hint: 'Example: Kerala Road Trip',
                    icon: Icons.luggage_outlined,
                  ),
                  validator: (value) {
                    return _requiredValidator(
                      value,
                      'trip name',
                    );
                  },
                ),

                const SizedBox(height: 17),

                TextFormField(
                  controller: _startLocationController,
                  textCapitalization:
                  TextCapitalization.words,
                  textInputAction: TextInputAction.next,
                  decoration: _inputDecoration(
                    label: 'Starting location',
                    hint: 'Example: Chennai',
                    icon: Icons.trip_origin_rounded,
                  ),
                  validator: (value) {
                    return _requiredValidator(
                      value,
                      'starting location',
                    );
                  },
                ),

                const SizedBox(height: 17),

                TextFormField(
                  controller: _destinationController,
                  textCapitalization:
                  TextCapitalization.words,
                  textInputAction: TextInputAction.next,
                  decoration: _inputDecoration(
                    label: 'Destination',
                    hint: 'Example: Munnar',
                    icon: Icons.location_on_outlined,
                  ),
                  validator: (value) {
                    return _requiredValidator(
                      value,
                      'destination',
                    );
                  },
                ),

                const SizedBox(height: 27),

                _sectionTitle(
                  icon: Icons.directions_car_outlined,
                  title: 'Vehicle selection',
                  subtitle:
                  'Choose the vehicle used for this journey.',
                ),

                const SizedBox(height: 16),

                DropdownButtonFormField<String>(
                  initialValue: _selectedVehicleId,
                  decoration: _inputDecoration(
                    label: 'Select vehicle',
                    hint: _isLoadingVehicles
                        ? 'Loading vehicles...'
                        : _vehicles.isEmpty
                        ? 'No vehicles available'
                        : 'Choose a vehicle',
                    icon: Icons.directions_car_rounded,
                  ),
                  items: _vehicles.map((vehicle) {
                    return DropdownMenuItem<String>(
                      value: vehicle['id']?.toString(),
                      child: Text(
                        _text(
                          vehicle['vehicleName'],
                          'Vehicle',
                        ),
                      ),
                    );
                  }).toList(),
                  onChanged: _isLoadingVehicles ||
                      _vehicles.isEmpty
                      ? null
                      : _selectVehicle,
                  validator: (value) {
                    if (value == null) {
                      return 'Select a vehicle';
                    }

                    return null;
                  },
                ),

                const SizedBox(height: 14),

                _buildVehicleInformation(),

                const SizedBox(height: 27),

                _sectionTitle(
                  icon: Icons.calendar_month_outlined,
                  title: 'Trip schedule',
                  subtitle:
                  'Choose when the journey starts and ends.',
                ),

                const SizedBox(height: 16),

                Row(
                  children: [
                    Expanded(
                      child: _dateCard(
                        title: 'Start date',
                        date: _startDate,
                        icon: Icons.calendar_today_rounded,
                        onTap: _pickStartDate,
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: _dateCard(
                        title: 'End date',
                        date: _endDate,
                        icon: Icons.event_available_rounded,
                        onTap: _pickEndDate,
                      ),
                    ),
                  ],
                ),

                const SizedBox(height: 17),

                DropdownButtonFormField<String>(
                  initialValue: _selectedStatus,
                  decoration: _inputDecoration(
                    label: 'Trip status',
                    hint: 'Select trip status',
                    icon: Icons.flag_outlined,
                  ),
                  items: _tripStatuses.map((status) {
                    return DropdownMenuItem<String>(
                      value: status,
                      child: Text(status),
                    );
                  }).toList(),
                  onChanged: (value) {
                    if (value == null) return;

                    setState(() {
                      _selectedStatus = value;
                    });
                  },
                ),

                const SizedBox(height: 27),

                _sectionTitle(
                  icon: Icons.calculate_outlined,
                  title: 'Distance and cost',
                  subtitle:
                  'Fuel cost is calculated from the selected vehicle.',
                ),

                const SizedBox(height: 16),

                TextFormField(
                  controller: _distanceController,
                  keyboardType:
                  const TextInputType.numberWithOptions(
                    decimal: true,
                  ),
                  textInputAction: TextInputAction.next,
                  inputFormatters: [
                    FilteringTextInputFormatter.allow(
                      RegExp(r'^\d*\.?\d{0,2}'),
                    ),
                  ],
                  decoration: _inputDecoration(
                    label: 'Estimated distance (km)',
                    hint: 'Example: 600',
                    icon: Icons.route_rounded,
                  ),
                  validator: (value) {
                    return _positiveNumberValidator(
                      value,
                      'distance',
                    );
                  },
                ),

                const SizedBox(height: 17),

                TextFormField(
                  controller: _fuelPriceController,
                  keyboardType:
                  const TextInputType.numberWithOptions(
                    decimal: true,
                  ),
                  textInputAction: TextInputAction.next,
                  enabled: _selectedVehicleId != null,
                  inputFormatters: [
                    FilteringTextInputFormatter.allow(
                      RegExp(r'^\d*\.?\d{0,2}'),
                    ),
                  ],
                  decoration: _inputDecoration(
                    label: _fuelPriceLabel,
                    hint: _selectedVehicleId == null
                        ? 'Select a vehicle first'
                        : _fuelPriceHint,
                    icon:
                    Icons.local_gas_station_outlined,
                  ),
                  validator: (value) {
                    return _positiveNumberValidator(
                      value,
                      'fuel price',
                    );
                  },
                ),

                const SizedBox(height: 17),

                TextFormField(
                  controller: _otherExpenseController,
                  keyboardType:
                  const TextInputType.numberWithOptions(
                    decimal: true,
                  ),
                  textInputAction: TextInputAction.done,
                  inputFormatters: [
                    FilteringTextInputFormatter.allow(
                      RegExp(r'^\d*\.?\d{0,2}'),
                    ),
                  ],
                  decoration: _inputDecoration(
                    label: 'Other estimated expenses',
                    hint:
                    'Hotel, tolls, food and parking',
                    icon:
                    Icons.account_balance_wallet_outlined,
                    helperText:
                    'Enter 0 when there are no other expenses.',
                  ),
                  validator: (value) {
                    final text = value?.trim() ?? '';

                    if (text.isEmpty) {
                      return 'Enter other expenses or 0';
                    }

                    final amount =
                    double.tryParse(text);

                    if (amount == null || amount < 0) {
                      return 'Enter a valid amount';
                    }

                    return null;
                  },
                  onFieldSubmitted: (_) {
                    if (!_isSaving) {
                      _saveTrip();
                    }
                  },
                ),

                const SizedBox(height: 22),

                _buildCostSummary(),

                const SizedBox(height: 27),

                SizedBox(
                  width: double.infinity,
                  height: 58,
                  child: FilledButton.icon(
                    onPressed:
                    _isSaving ? null : _saveTrip,
                    icon: _isSaving
                        ? const SizedBox(
                      width: 23,
                      height: 23,
                      child:
                      CircularProgressIndicator(
                        strokeWidth: 2.5,
                      ),
                    )
                        : const Icon(
                      Icons.check_circle_outline_rounded,
                    ),
                    label: Text(
                      _isSaving
                          ? 'Creating Trip...'
                          : 'Create Trip',
                      style: const TextStyle(
                        fontSize: 17,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}