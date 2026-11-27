import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../models/fuel_log_model.dart';
import '../services/fuel_log_service.dart';

class EditFuelLogScreen extends StatefulWidget {
  final String fuelLogId;

  const EditFuelLogScreen({
    super.key,
    required this.fuelLogId,
  });

  @override
  State<EditFuelLogScreen> createState() =>
      _EditFuelLogScreenState();
}

class _EditFuelLogScreenState extends State<EditFuelLogScreen> {
  final GlobalKey<FormState> _formKey = GlobalKey<FormState>();

  final FuelLogService _fuelService = FuelLogService();

  final TextEditingController _stationController =
  TextEditingController();

  final TextEditingController _quantityController =
  TextEditingController();

  final TextEditingController _priceController =
  TextEditingController();

  final TextEditingController _totalController =
  TextEditingController();

  final TextEditingController _odometerController =
  TextEditingController();

  final TextEditingController _notesController =
  TextEditingController();

  bool _isLoading = true;
  bool _isSaving = false;
  bool _fuelLogFound = true;

  DateTime _fuelDate = DateTime.now();
  Timestamp _createdAt = Timestamp.now();

  String? _selectedVehicleId;
  String? _selectedVehicleName;

  String? _selectedTripId;
  String? _selectedTripName;

  String _fuelType = 'Petrol';
  String _paymentMethod = 'UPI';

  List<Map<String, dynamic>> _vehicles = [];
  List<Map<String, dynamic>> _trips = [];

  final List<String> _fuelTypes = const [
    'Petrol',
    'Diesel',
    'CNG',
    'EV Charging',
  ];

  final List<String> _paymentMethods = const [
    'Cash',
    'UPI',
    'Credit Card',
    'Debit Card',
    'Wallet',
  ];

  @override
  void initState() {
    super.initState();

    _quantityController.addListener(_calculateTotal);
    _priceController.addListener(_calculateTotal);

    _loadData();
  }

  @override
  void dispose() {
    _quantityController.removeListener(_calculateTotal);
    _priceController.removeListener(_calculateTotal);

    _stationController.dispose();
    _quantityController.dispose();
    _priceController.dispose();
    _totalController.dispose();
    _odometerController.dispose();
    _notesController.dispose();

    super.dispose();
  }

  Future<void> _loadData() async {
    final user = FirebaseAuth.instance.currentUser;

    if (user == null) {
      if (!mounted) return;

      setState(() {
        _isLoading = false;
      });

      _showMessage('Please log in again.');
      return;
    }

    try {
      final results = await Future.wait([
        FirebaseFirestore.instance
            .collection('users')
            .doc(user.uid)
            .collection('vehicles')
            .orderBy('vehicleName')
            .get(),
        FirebaseFirestore.instance
            .collection('users')
            .doc(user.uid)
            .collection('trips')
            .orderBy('createdAt', descending: true)
            .get(),
        _fuelService.getFuelLog(widget.fuelLogId),
      ]);

      final vehicleSnapshot =
      results[0] as QuerySnapshot<Map<String, dynamic>>;

      final tripSnapshot =
      results[1] as QuerySnapshot<Map<String, dynamic>>;

      final fuelLogSnapshot =
      results[2] as DocumentSnapshot<Map<String, dynamic>>;

      final loadedVehicles = vehicleSnapshot.docs.map((document) {
        final data = document.data();

        return <String, dynamic>{
          ...data,
          'id': data['id'] ?? document.id,
        };
      }).toList();

      final loadedTrips = tripSnapshot.docs.map((document) {
        final data = document.data();

        return <String, dynamic>{
          ...data,
          'id': data['id'] ?? document.id,
        };
      }).toList();

      if (!fuelLogSnapshot.exists) {
        if (!mounted) return;

        setState(() {
          _vehicles = loadedVehicles;
          _trips = loadedTrips;
          _fuelLogFound = false;
          _isLoading = false;
        });

        return;
      }

      final data = fuelLogSnapshot.data()!;

      _stationController.text = _text(data['fuelStation']);
      _quantityController.text =
          _number(data['quantity']).toString();
      _priceController.text =
          _number(data['pricePerUnit']).toString();
      _totalController.text =
          _number(data['totalCost']).toStringAsFixed(2);
      _odometerController.text =
          _number(data['odometerReading']).toString();
      _notesController.text = _text(data['notes']);

      _selectedVehicleId = _text(
        data['vehicleId'],
      );

      _selectedVehicleName = _text(
        data['vehicleName'],
      );

      final storedTripId = _text(
        data['tripId'],
      );

      _selectedTripId =
      storedTripId.isEmpty ? null : storedTripId;

      final storedTripName = _text(
        data['tripName'],
      );

      _selectedTripName =
      storedTripName.isEmpty ? null : storedTripName;

      final storedFuelType = _text(
        data['fuelType'],
        'Petrol',
      );

      _fuelType = storedFuelType == 'Electric'
          ? 'EV Charging'
          : storedFuelType;

      _paymentMethod = _text(
        data['paymentMethod'],
        'UPI',
      );

      final fuelDateValue = data['fuelDate'];

      if (fuelDateValue is Timestamp) {
        _fuelDate = fuelDateValue.toDate();
      }

      final createdAtValue = data['createdAt'];

      if (createdAtValue is Timestamp) {
        _createdAt = createdAtValue;
      }

      if (!mounted) return;

      setState(() {
        _vehicles = loadedVehicles;
        _trips = loadedTrips;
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
        String fallback = '',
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

  double get _quantity {
    return double.tryParse(
      _quantityController.text.trim(),
    ) ??
        0;
  }

  double get _pricePerUnit {
    return double.tryParse(
      _priceController.text.trim(),
    ) ??
        0;
  }

  double get _totalCost {
    return double.tryParse(
      _totalController.text.trim(),
    ) ??
        0;
  }

  double get _odometer {
    return double.tryParse(
      _odometerController.text.trim(),
    ) ??
        0;
  }

  String get _quantityUnit {
    switch (_fuelType.toLowerCase()) {
      case 'cng':
        return 'kg';

      case 'ev charging':
        return 'kWh';

      default:
        return 'L';
    }
  }

  String get _quantityLabel {
    switch (_fuelType.toLowerCase()) {
      case 'cng':
        return 'CNG Quantity (kg)';

      case 'ev charging':
        return 'Energy Added (kWh)';

      default:
        return 'Fuel Quantity (L)';
    }
  }

  String get _priceLabel {
    switch (_fuelType.toLowerCase()) {
      case 'cng':
        return 'Price per kg';

      case 'ev charging':
        return 'Price per kWh';

      default:
        return 'Price per litre';
    }
  }

  String get _stationLabel {
    return _fuelType == 'EV Charging'
        ? 'Charging Station'
        : 'Fuel Station';
  }

  String get _stationHint {
    return _fuelType == 'EV Charging'
        ? 'Example: Tata Power Charging Station'
        : 'Example: IndianOil, HP or Shell';
  }

  IconData get _fuelIcon {
    switch (_fuelType.toLowerCase()) {
      case 'cng':
        return Icons.gas_meter_rounded;

      case 'ev charging':
        return Icons.ev_station_rounded;

      default:
        return Icons.local_gas_station_rounded;
    }
  }

  Color get _fuelAccent {
    switch (_fuelType.toLowerCase()) {
      case 'petrol':
        return Colors.orange;

      case 'diesel':
        return Colors.blueGrey;

      case 'cng':
        return Colors.green;

      case 'ev charging':
        return Colors.teal;

      default:
        return Colors.blue;
    }
  }

  IconData _paymentIcon(String paymentMethod) {
    switch (paymentMethod.toLowerCase()) {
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

  String _formatDate(DateTime date) {
    final day = date.day.toString().padLeft(2, '0');
    final month = date.month.toString().padLeft(2, '0');

    return '$day/$month/${date.year}';
  }

  String _formatNumber(double value) {
    if (value == value.roundToDouble()) {
      return value.toStringAsFixed(0);
    }

    return value.toStringAsFixed(2);
  }

  void _calculateTotal() {
    final quantity = double.tryParse(
      _quantityController.text.trim(),
    ) ??
        0;

    final price = double.tryParse(
      _priceController.text.trim(),
    ) ??
        0;

    final total = quantity * price;

    final updatedValue =
    total > 0 ? total.toStringAsFixed(2) : '';

    if (_totalController.text != updatedValue) {
      _totalController.text = updatedValue;
    }

    if (mounted) {
      setState(() {});
    }
  }

  void _selectVehicle(String? vehicleId) {
    if (vehicleId == null) {
      return;
    }

    final selectedVehicle = _vehicles.firstWhere(
          (vehicle) =>
      vehicle['id']?.toString() == vehicleId,
    );

    final savedFuelType = _text(
      selectedVehicle['fuelType'],
    );

    setState(() {
      _selectedVehicleId = vehicleId;

      _selectedVehicleName = _text(
        selectedVehicle['vehicleName'],
        'Vehicle',
      );

      if (savedFuelType == 'Electric') {
        _fuelType = 'EV Charging';
      } else if (_fuelTypes.contains(savedFuelType)) {
        _fuelType = savedFuelType;
      }
    });
  }

  void _selectTrip(String? tripId) {
    if (tripId == null || tripId.isEmpty) {
      setState(() {
        _selectedTripId = null;
        _selectedTripName = null;
      });

      return;
    }

    final selectedTrip = _trips.firstWhere(
          (trip) => trip['id']?.toString() == tripId,
    );

    setState(() {
      _selectedTripId = tripId;

      _selectedTripName = _text(
        selectedTrip['tripName'],
        'Trip',
      );
    });
  }

  Future<void> _pickDate() async {
    final pickedDate = await showDatePicker(
      context: context,
      initialDate: _fuelDate,
      firstDate: DateTime(2020),
      lastDate: DateTime(2035),
    );

    if (pickedDate == null || !mounted) {
      return;
    }

    setState(() {
      _fuelDate = pickedDate;
    });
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

  String? _requiredValidator(
      String? value,
      String fieldName,
      ) {
    final text = value?.trim() ?? '';

    if (text.isEmpty) {
      return 'Enter $fieldName';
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

  Future<void> _saveFuelLog() async {
    FocusScope.of(context).unfocus();

    if (!_formKey.currentState!.validate()) {
      return;
    }

    if (_selectedVehicleId == null ||
        _selectedVehicleName == null) {
      _showMessage('Select a vehicle');
      return;
    }

    if (_totalCost <= 0) {
      _showMessage(
        'Enter a valid quantity and price.',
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
      final updatedFuelLog = FuelLogModel(
        id: widget.fuelLogId,
        userId: user.uid,
        vehicleId: _selectedVehicleId!,
        vehicleName: _selectedVehicleName!,
        tripId: _selectedTripId ?? '',
        tripName: _selectedTripName ?? '',
        fuelType: _fuelType,
        fuelStation: _stationController.text.trim(),
        quantity: _quantity,
        pricePerUnit: _pricePerUnit,
        totalCost: _totalCost,
        odometerReading: _odometer,
        paymentMethod: _paymentMethod,
        notes: _notesController.text.trim(),
        fuelDate: Timestamp.fromDate(_fuelDate),
        createdAt: _createdAt,
      );

      await _fuelService.updateFuelLog(
        updatedFuelLog,
      );

      if (!mounted) return;

      Navigator.pop(context, true);
    } catch (error) {
      _showMessage(
        'Unable to update fuel log: $error',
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
    Widget? suffixIcon,
  }) {
    return InputDecoration(
      labelText: label,
      hintText: hint,
      helperText: helperText,
      prefixIcon: Icon(icon),
      suffixIcon: suffixIcon,
      contentPadding: const EdgeInsets.symmetric(
        horizontal: 18,
        vertical: 18,
      ),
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
            color: colorScheme.primary.withValues(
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
              crossAxisAlignment:
              CrossAxisAlignment.start,
              children: [
                Text(
                  'Update fuel entry',
                  style:
                  textTheme.headlineSmall?.copyWith(
                    color: colorScheme.onPrimary,
                    fontWeight: FontWeight.w900,
                  ),
                ),
                const SizedBox(height: 8),
                Text(
                  'Keep your refill, odometer and payment '
                      'information accurate for better reports.',
                  style: textTheme.bodyMedium?.copyWith(
                    color: colorScheme.onPrimary
                        .withValues(alpha: 0.85),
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
              color: colorScheme.onPrimary.withValues(
                alpha: 0.15,
              ),
              shape: BoxShape.circle,
            ),
            child: Icon(
              Icons.edit_rounded,
              color: colorScheme.onPrimary,
              size: 43,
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
            crossAxisAlignment:
            CrossAxisAlignment.start,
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
                  color:
                  colorScheme.onSurfaceVariant,
                  height: 1.4,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildVehiclePreview() {
    final colorScheme = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;

    return Container(
      padding: const EdgeInsets.all(17),
      decoration: BoxDecoration(
        color: colorScheme.primaryContainer,
        borderRadius: BorderRadius.circular(22),
      ),
      child: Row(
        children: [
          Icon(
            _fuelType == 'EV Charging'
                ? Icons.electric_car_rounded
                : Icons.directions_car_filled_rounded,
            size: 35,
            color: colorScheme.onPrimaryContainer,
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment:
              CrossAxisAlignment.start,
              children: [
                Text(
                  _selectedVehicleName ??
                      'Select a vehicle',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: textTheme.titleMedium?.copyWith(
                    color:
                    colorScheme.onPrimaryContainer,
                    fontWeight: FontWeight.w900,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  'Current fuel type: $_fuelType',
                  style: textTheme.bodySmall?.copyWith(
                    color: colorScheme
                        .onPrimaryContainer
                        .withValues(alpha: 0.75),
                  ),
                ),
              ],
            ),
          ),
          Icon(
            Icons.verified_rounded,
            color: colorScheme.onPrimaryContainer,
          ),
        ],
      ),
    );
  }

  Widget _buildFuelTypeSelector() {
    return Wrap(
      spacing: 9,
      runSpacing: 9,
      children: _fuelTypes.map((fuelType) {
        return ChoiceChip(
          selected: _fuelType == fuelType,
          avatar: Icon(
            fuelType == 'EV Charging'
                ? Icons.ev_station_rounded
                : fuelType == 'CNG'
                ? Icons.gas_meter_rounded
                : Icons.local_gas_station_rounded,
            size: 17,
          ),
          label: Text(fuelType),
          onSelected: (_) {
            setState(() {
              _fuelType = fuelType;

              _quantityController.clear();
              _priceController.clear();
              _totalController.clear();
            });
          },
        );
      }).toList(),
    );
  }

  Widget _buildPaymentSelector() {
    return Wrap(
      spacing: 9,
      runSpacing: 9,
      children: _paymentMethods.map((method) {
        return ChoiceChip(
          selected: _paymentMethod == method,
          avatar: Icon(
            _paymentIcon(method),
            size: 17,
          ),
          label: Text(method),
          onSelected: (_) {
            setState(() {
              _paymentMethod = method;
            });
          },
        );
      }).toList(),
    );
  }

  Widget _buildDateCard() {
    final colorScheme = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;

    return InkWell(
      onTap: _pickDate,
      borderRadius: BorderRadius.circular(21),
      child: Ink(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: colorScheme.surfaceContainer,
          borderRadius: BorderRadius.circular(21),
          border: Border.all(
            color: colorScheme.outlineVariant,
          ),
        ),
        child: Row(
          children: [
            Container(
              width: 48,
              height: 48,
              decoration: BoxDecoration(
                color: colorScheme.primaryContainer,
                borderRadius: BorderRadius.circular(15),
              ),
              child: Icon(
                Icons.calendar_month_rounded,
                color: colorScheme.onPrimaryContainer,
              ),
            ),
            const SizedBox(width: 13),
            Expanded(
              child: Column(
                crossAxisAlignment:
                CrossAxisAlignment.start,
                children: [
                  Text(
                    'Fuel date',
                    style: textTheme.bodySmall?.copyWith(
                      color:
                      colorScheme.onSurfaceVariant,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    _formatDate(_fuelDate),
                    style: textTheme.titleMedium?.copyWith(
                      fontWeight: FontWeight.w900,
                    ),
                  ),
                ],
              ),
            ),
            const Icon(
              Icons.edit_calendar_rounded,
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
    final colorScheme = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;

    return Container(
      constraints: const BoxConstraints(
        minHeight: 108,
      ),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: colorScheme.surfaceContainer,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(
          color: colorScheme.outlineVariant,
        ),
      ),
      child: Column(
        children: [
          Icon(
            icon,
            color: accent,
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
          const SizedBox(height: 3),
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

  Widget _buildLiveSummary() {
    return Row(
      children: [
        Expanded(
          child: _summaryCard(
            icon: Icons.water_drop_outlined,
            title: 'Quantity',
            value:
            '${_formatNumber(_quantity)} $_quantityUnit',
            accent: _fuelAccent,
          ),
        ),
        const SizedBox(width: 10),
        Expanded(
          child: _summaryCard(
            icon: Icons.currency_rupee_rounded,
            title: 'Price / $_quantityUnit',
            value:
            '₹${_pricePerUnit.toStringAsFixed(2)}',
            accent: Colors.orange,
          ),
        ),
        const SizedBox(width: 10),
        Expanded(
          child: _summaryCard(
            icon:
            Icons.account_balance_wallet_rounded,
            title: 'Total cost',
            value: '₹${_totalCost.toStringAsFixed(2)}',
            accent: Colors.purple,
          ),
        ),
      ],
    );
  }

  Widget _buildTipCard() {
    final colorScheme = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;

    return Container(
      padding: const EdgeInsets.all(17),
      decoration: BoxDecoration(
        color: colorScheme.tertiaryContainer,
        borderRadius: BorderRadius.circular(22),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(
            Icons.insights_rounded,
            color: colorScheme.onTertiaryContainer,
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Text(
              'Changing the odometer, quantity or price will '
                  'update future mileage, expense and analytics reports.',
              style: textTheme.bodyMedium?.copyWith(
                color: colorScheme.onTertiaryContainer,
                height: 1.45,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildNotFoundScreen() {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Edit Fuel Log'),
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
                'This fuel entry may have been deleted.',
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

    if (!_fuelLogFound) {
      return _buildNotFoundScreen();
    }

    return Scaffold(
      appBar: AppBar(
        title: const Text('Edit Fuel Log'),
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
              crossAxisAlignment:
              CrossAxisAlignment.start,
              children: [
                _buildHeroCard(),

                const SizedBox(height: 27),

                _sectionTitle(
                  icon:
                  Icons.directions_car_outlined,
                  title: 'Vehicle and trip',
                  subtitle:
                  'Change the vehicle or optional connected journey.',
                ),

                const SizedBox(height: 16),

                DropdownButtonFormField<String>(
                  initialValue: _selectedVehicleId,
                  isExpanded: true,
                  decoration: _inputDecoration(
                    label: 'Vehicle',
                    hint: 'Select a vehicle',
                    icon:
                    Icons.directions_car_rounded,
                  ),
                  items: _vehicles.map((vehicle) {
                    return DropdownMenuItem<String>(
                      value:
                      vehicle['id']?.toString(),
                      child: Text(
                        _text(
                          vehicle['vehicleName'],
                          'Vehicle',
                        ),
                        overflow: TextOverflow.ellipsis,
                      ),
                    );
                  }).toList(),
                  onChanged: _vehicles.isEmpty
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

                _buildVehiclePreview(),

                const SizedBox(height: 17),

                DropdownButtonFormField<String>(
                  initialValue: _selectedTripId,
                  isExpanded: true,
                  decoration: _inputDecoration(
                    label: 'Trip (optional)',
                    hint: _trips.isEmpty
                        ? 'No trips available'
                        : 'Connect this refill to a trip',
                    icon: Icons.route_rounded,
                    suffixIcon: _selectedTripId == null
                        ? null
                        : IconButton(
                      tooltip: 'Remove trip',
                      onPressed: () {
                        _selectTrip(null);
                      },
                      icon: const Icon(
                        Icons.close_rounded,
                      ),
                    ),
                  ),
                  items: _trips.map((trip) {
                    return DropdownMenuItem<String>(
                      value: trip['id']?.toString(),
                      child: Text(
                        _text(
                          trip['tripName'],
                          'Trip',
                        ),
                        overflow: TextOverflow.ellipsis,
                      ),
                    );
                  }).toList(),
                  onChanged:
                  _trips.isEmpty ? null : _selectTrip,
                ),

                const SizedBox(height: 27),

                _sectionTitle(
                  icon:
                  Icons.local_gas_station_outlined,
                  title: 'Fuel information',
                  subtitle:
                  'Update the station, type, quantity and price.',
                ),

                const SizedBox(height: 16),

                _buildFuelTypeSelector(),

                const SizedBox(height: 17),

                TextFormField(
                  controller: _stationController,
                  textCapitalization:
                  TextCapitalization.words,
                  textInputAction:
                  TextInputAction.next,
                  decoration: _inputDecoration(
                    label: _stationLabel,
                    hint: _stationHint,
                    icon: _fuelIcon,
                  ),
                  validator: (value) {
                    return _requiredValidator(
                      value,
                      _stationLabel.toLowerCase(),
                    );
                  },
                ),

                const SizedBox(height: 17),

                TextFormField(
                  controller: _quantityController,
                  keyboardType:
                  const TextInputType.numberWithOptions(
                    decimal: true,
                  ),
                  textInputAction:
                  TextInputAction.next,
                  inputFormatters: [
                    FilteringTextInputFormatter.allow(
                      RegExp(r'^\d*\.?\d{0,2}'),
                    ),
                  ],
                  decoration: _inputDecoration(
                    label: _quantityLabel,
                    hint: 'Enter quantity',
                    icon: Icons.scale_rounded,
                  ),
                  validator: (value) {
                    return _positiveNumberValidator(
                      value,
                      'quantity',
                    );
                  },
                ),

                const SizedBox(height: 17),

                TextFormField(
                  controller: _priceController,
                  keyboardType:
                  const TextInputType.numberWithOptions(
                    decimal: true,
                  ),
                  textInputAction:
                  TextInputAction.next,
                  inputFormatters: [
                    FilteringTextInputFormatter.allow(
                      RegExp(r'^\d*\.?\d{0,2}'),
                    ),
                  ],
                  decoration: _inputDecoration(
                    label: _priceLabel,
                    hint: 'Enter unit price',
                    icon:
                    Icons.currency_rupee_rounded,
                  ),
                  validator: (value) {
                    return _positiveNumberValidator(
                      value,
                      'price',
                    );
                  },
                ),

                const SizedBox(height: 17),

                TextFormField(
                  controller: _totalController,
                  readOnly: true,
                  decoration: _inputDecoration(
                    label: 'Total cost',
                    hint: 'Calculated automatically',
                    icon: Icons
                        .account_balance_wallet_outlined,
                    helperText:
                    'Quantity × price per unit',
                  ),
                ),

                const SizedBox(height: 22),

                _buildLiveSummary(),

                const SizedBox(height: 27),

                _sectionTitle(
                  icon: Icons.speed_rounded,
                  title: 'Odometer',
                  subtitle:
                  'Update the vehicle reading recorded during this refill.',
                ),

                const SizedBox(height: 16),

                TextFormField(
                  controller: _odometerController,
                  keyboardType:
                  const TextInputType.numberWithOptions(
                    decimal: true,
                  ),
                  textInputAction:
                  TextInputAction.next,
                  inputFormatters: [
                    FilteringTextInputFormatter.allow(
                      RegExp(r'^\d*\.?\d{0,1}'),
                    ),
                  ],
                  decoration: _inputDecoration(
                    label: 'Odometer reading (km)',
                    hint: 'Example: 58347',
                    icon: Icons.speed_rounded,
                  ),
                  validator: (value) {
                    return _positiveNumberValidator(
                      value,
                      'odometer reading',
                    );
                  },
                ),

                const SizedBox(height: 27),

                _sectionTitle(
                  icon: Icons.payment_outlined,
                  title: 'Payment and date',
                  subtitle:
                  'Update the payment method and refill date.',
                ),

                const SizedBox(height: 16),

                _buildPaymentSelector(),

                const SizedBox(height: 17),

                _buildDateCard(),

                const SizedBox(height: 27),

                _sectionTitle(
                  icon: Icons.notes_rounded,
                  title: 'Notes',
                  subtitle:
                  'Update optional information about this refill.',
                ),

                const SizedBox(height: 16),

                TextFormField(
                  controller: _notesController,
                  maxLines: 4,
                  maxLength: 250,
                  textCapitalization:
                  TextCapitalization.sentences,
                  decoration: _inputDecoration(
                    label: 'Notes (optional)',
                    hint:
                    'Example: Full tank, tyre pressure checked',
                    icon: Icons.note_alt_outlined,
                  ),
                ),

                const SizedBox(height: 18),

                _buildTipCard(),

                const SizedBox(height: 27),

                SizedBox(
                  width: double.infinity,
                  height: 58,
                  child: FilledButton.icon(
                    onPressed:
                    _isSaving ? null : _saveFuelLog,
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
                      Icons.save_outlined,
                    ),
                    label: Text(
                      _isSaving
                          ? 'Saving Changes...'
                          : 'Save Changes',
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