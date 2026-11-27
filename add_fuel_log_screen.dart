import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:uuid/uuid.dart';

import '../models/fuel_log_model.dart';
import '../services/fuel_log_service.dart';

class AddFuelLogScreen extends StatefulWidget {
  const AddFuelLogScreen({super.key});

  @override
  State<AddFuelLogScreen> createState() =>
      _AddFuelLogScreenState();
}

class _AddFuelLogScreenState extends State<AddFuelLogScreen> {
  final GlobalKey<FormState> _formKey = GlobalKey<FormState>();

  final FuelLogService _fuelService = FuelLogService();
  final Uuid _uuid = const Uuid();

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

  String? _vehicleId;
  String? _vehicleName;

  String? _tripId;
  String? _tripName;

  String _fuelType = 'Petrol';
  String _paymentMethod = 'UPI';

  DateTime _fuelDate = DateTime.now();

  bool _isLoadingData = true;
  bool _isSaving = false;
  bool _isLoadingPreviousLog = false;
  bool _isFullTank = true;

  FuelLogModel? _previousFuelLog;
  double _previousRunningAverageMileage = 0;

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

    _loadInitialData();

    _quantityController.addListener(_calculateTotal);
    _priceController.addListener(_calculateTotal);
    _odometerController.addListener(
      _refreshFuelIntelligence,
    );
  }

  @override
  void dispose() {
    _quantityController.removeListener(_calculateTotal);
    _priceController.removeListener(_calculateTotal);
    _odometerController.removeListener(
      _refreshFuelIntelligence,
    );

    _stationController.dispose();
    _quantityController.dispose();
    _priceController.dispose();
    _totalController.dispose();
    _odometerController.dispose();
    _notesController.dispose();

    super.dispose();
  }

  Future<void> _loadInitialData() async {
    final user = FirebaseAuth.instance.currentUser;

    if (user == null) {
      if (mounted) {
        setState(() {
          _isLoadingData = false;
        });
      }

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
      ]);

      final vehicleSnapshot =
      results[0] as QuerySnapshot<Map<String, dynamic>>;

      final tripSnapshot =
      results[1] as QuerySnapshot<Map<String, dynamic>>;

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

      if (!mounted) return;

      setState(() {
        _vehicles = loadedVehicles;
        _trips = loadedTrips;
        _isLoadingData = false;
      });
    } catch (error) {
      if (!mounted) return;

      setState(() {
        _isLoadingData = false;
      });

      _showMessage(
        'Unable to load vehicles and trips: $error',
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

    return double.tryParse(value?.toString() ?? '') ?? 0;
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


  double get _previousOdometer {
    return _previousFuelLog?.odometerReading ?? 0;
  }

  double get _distanceSinceLastRefill {
    if (_previousOdometer <= 0 ||
        _odometer <= _previousOdometer) {
      return 0;
    }

    return _odometer - _previousOdometer;
  }

  double get _calculatedMileage {
    if (!_isFullTank ||
        _quantity <= 0 ||
        _distanceSinceLastRefill <= 0) {
      return 0;
    }

    return _distanceSinceLastRefill / _quantity;
  }

  double get _calculatedCostPerKm {
    if (_totalCost <= 0 ||
        _distanceSinceLastRefill <= 0) {
      return 0;
    }

    return _totalCost / _distanceSinceLastRefill;
  }

  double get _newRunningAverageMileage {
    if (_calculatedMileage <= 0) {
      return _previousRunningAverageMileage;
    }

    if (_previousRunningAverageMileage <= 0) {
      return _calculatedMileage;
    }

    return (
        _previousRunningAverageMileage +
            _calculatedMileage
    ) / 2;
  }

  void _refreshFuelIntelligence() {
    if (mounted) {
      setState(() {});
    }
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
    if (_fuelType == 'EV Charging') {
      return 'Charging Station';
    }

    return 'Fuel Station';
  }

  String get _stationHint {
    if (_fuelType == 'EV Charging') {
      return 'Example: Tata Power Charging Station';
    }

    return 'Example: IndianOil, HP or Shell';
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

  IconData _paymentIcon(String method) {
    switch (method) {
      case 'Cash':
        return Icons.payments_outlined;

      case 'UPI':
        return Icons.qr_code_rounded;

      case 'Credit Card':
        return Icons.credit_card_rounded;

      case 'Debit Card':
        return Icons.payment_rounded;

      case 'Wallet':
        return Icons.account_balance_wallet_outlined;

      default:
        return Icons.payment_rounded;
    }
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

    if (quantity <= 0 || price <= 0) {
      if (_totalController.text.isNotEmpty) {
        _totalController.clear();
      }

      if (mounted) {
        setState(() {});
      }

      return;
    }

    final total = quantity * price;
    final formatted = total.toStringAsFixed(2);

    if (_totalController.text != formatted) {
      _totalController.text = formatted;
    }

    if (mounted) {
      setState(() {});
    }
  }

  Future<void> _pickFuelDate() async {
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

  Future<void> _selectVehicle(
      String? vehicleId,
      ) async {
    if (vehicleId == null) {
      return;
    }

    final selectedVehicle = _vehicles.firstWhere(
          (vehicle) =>
      vehicle['id']?.toString() == vehicleId,
    );

    setState(() {
      _vehicleId = vehicleId;
      _vehicleName = _text(
        selectedVehicle['vehicleName'],
        'Vehicle',
      );

      final savedFuelType = _text(
        selectedVehicle['fuelType'],
      );

      if (savedFuelType == 'Electric') {
        _fuelType = 'EV Charging';
      } else if (_fuelTypes.contains(savedFuelType)) {
        _fuelType = savedFuelType;
      }

      _previousFuelLog = null;
      _previousRunningAverageMileage = 0;
      _isLoadingPreviousLog = true;
    });

    try {
      final results = await Future.wait([
        _fuelService.getLatestFuelLogForVehicle(
          vehicleId,
        ),
        _fuelService.getRunningAverageMileage(
          vehicleId,
        ),
      ]);

      if (!mounted || _vehicleId != vehicleId) {
        return;
      }

      setState(() {
        _previousFuelLog =
        results[0] as FuelLogModel?;
        _previousRunningAverageMileage =
        results[1] as double;
        _isLoadingPreviousLog = false;
      });
    } catch (error) {
      if (!mounted || _vehicleId != vehicleId) {
        return;
      }

      setState(() {
        _isLoadingPreviousLog = false;
      });

      _showMessage(
        'Previous refill data could not be loaded: $error',
      );
    }
  }

  void _selectTrip(String? tripId) {
    if (tripId == null || tripId.isEmpty) {
      setState(() {
        _tripId = null;
        _tripName = null;
      });

      return;
    }

    final selectedTrip = _trips.firstWhere(
          (trip) => trip['id']?.toString() == tripId,
    );

    setState(() {
      _tripId = tripId;
      _tripName = _text(
        selectedTrip['tripName'],
        'Trip',
      );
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

    if (_vehicleId == null || _vehicleName == null) {
      _showMessage('Select a vehicle');

      return;
    }

    final user = FirebaseAuth.instance.currentUser;

    if (user == null) {
      _showMessage('Please log in again.');

      return;
    }

    if (_totalCost <= 0) {
      _showMessage(
        'Enter a valid quantity and price.',
      );

      return;
    }

    if (_previousOdometer > 0 &&
        _odometer <= _previousOdometer) {
      _showMessage(
        'Odometer must be greater than the previous '
            'reading of ${_formatNumber(_previousOdometer)} km.',
      );

      return;
    }

    setState(() {
      _isSaving = true;
    });

    try {
      final fuelLog = FuelLogModel(
        id: _uuid.v4(),
        userId: user.uid,
        vehicleId: _vehicleId!,
        vehicleName: _vehicleName!,
        tripId: _tripId ?? '',
        tripName: _tripName ?? '',
        fuelType: _fuelType,
        fuelStation: _stationController.text.trim(),
        quantity: _quantity,
        pricePerUnit: _pricePerUnit,
        totalCost: _totalCost,
        odometerReading: _odometer,
        previousOdometerReading: _previousOdometer,
        distanceSinceLastRefill:
        _distanceSinceLastRefill,
        mileage: _calculatedMileage,
        costPerKm: _calculatedCostPerKm,
        runningAverageMileage:
        _newRunningAverageMileage,
        isFullTank: _isFullTank,
        paymentMethod: _paymentMethod,
        notes: _notesController.text.trim(),
        fuelDate: Timestamp.fromDate(_fuelDate),
        createdAt: Timestamp.now(),
      );

      await _fuelService.addFuelLog(fuelLog);

      if (!mounted) return;

      Navigator.pop(context, true);
    } catch (error) {
      _showMessage(
        'Unable to save fuel log: $error',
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
                  'Record a fuel refill',
                  style:
                  textTheme.headlineSmall?.copyWith(
                    color: colorScheme.onPrimary,
                    fontWeight: FontWeight.w900,
                  ),
                ),
                const SizedBox(height: 8),
                Text(
                  'Add accurate refill information to track '
                      'fuel expenses, efficiency and mileage.',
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
              _fuelIcon,
              color: colorScheme.onPrimary,
              size: 44,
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
    if (_vehicleId == null) {
      return const SizedBox.shrink();
    }

    final colorScheme = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;

    return Container(
      width: double.infinity,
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
                  _vehicleName ?? 'Selected Vehicle',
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
                  'Fuel type: $_fuelType',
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
        final isSelected = fuelType == _fuelType;

        return ChoiceChip(
          selected: isSelected,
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

  Widget _buildDateCard() {
    final colorScheme = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;

    return InkWell(
      onTap: _pickFuelDate,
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

  Widget _buildPaymentSelector() {
    return Wrap(
      spacing: 9,
      runSpacing: 9,
      children: _paymentMethods.map((method) {
        return ChoiceChip(
          selected: method == _paymentMethod,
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


  Widget _buildFuelIntelligenceCard() {
    final colorScheme = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;

    if (_vehicleId == null) {
      return const SizedBox.shrink();
    }

    if (_isLoadingPreviousLog) {
      return Container(
        width: double.infinity,
        padding: const EdgeInsets.all(20),
        decoration: BoxDecoration(
          color: colorScheme.surfaceContainer,
          borderRadius: BorderRadius.circular(23),
          border: Border.all(
            color: colorScheme.outlineVariant,
          ),
        ),
        child: const Row(
          children: [
            SizedBox(
              width: 22,
              height: 22,
              child: CircularProgressIndicator(
                strokeWidth: 2.3,
              ),
            ),
            SizedBox(width: 13),
            Expanded(
              child: Text(
                'Loading previous refill information...',
              ),
            ),
          ],
        ),
      );
    }

    final hasPreviousLog = _previousFuelLog != null;

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: colorScheme.primaryContainer,
        borderRadius: BorderRadius.circular(24),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(
                Icons.auto_graph_rounded,
                color: colorScheme.onPrimaryContainer,
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  'Fuel Intelligence',
                  style: textTheme.titleMedium?.copyWith(
                    color:
                    colorScheme.onPrimaryContainer,
                    fontWeight: FontWeight.w900,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 15),
          if (!hasPreviousLog)
            Text(
              'This is the first saved refill for this '
                  'vehicle. Mileage will be calculated from '
                  'the next odometer reading.',
              style: textTheme.bodyMedium?.copyWith(
                color: colorScheme.onPrimaryContainer,
                height: 1.4,
              ),
            )
          else ...[
            _intelligenceRow(
              icon: Icons.speed_rounded,
              label: 'Previous odometer',
              value:
              '${_formatNumber(_previousOdometer)} km',
            ),
            _intelligenceRow(
              icon: Icons.route_rounded,
              label: 'Distance since refill',
              value:
              '${_formatNumber(_distanceSinceLastRefill)} km',
            ),
            _intelligenceRow(
              icon: Icons.eco_outlined,
              label: _isFullTank
                  ? 'Calculated mileage'
                  : 'Mileage',
              value: _isFullTank
                  ? '${_calculatedMileage.toStringAsFixed(2)} '
                  'km/$_quantityUnit'
                  : 'Full tank required',
            ),
            _intelligenceRow(
              icon: Icons.calculate_outlined,
              label: 'Cost per kilometre',
              value:
              '₹${_calculatedCostPerKm.toStringAsFixed(2)}',
            ),
            _intelligenceRow(
              icon: Icons.trending_up_rounded,
              label: 'Running average',
              value:
              '${_newRunningAverageMileage.toStringAsFixed(2)} '
                  'km/$_quantityUnit',
            ),
          ],
        ],
      ),
    );
  }

  Widget _intelligenceRow({
    required IconData icon,
    required String label,
    required String value,
  }) {
    final colorScheme = Theme.of(context).colorScheme;

    return Padding(
      padding: const EdgeInsets.symmetric(
        vertical: 7,
      ),
      child: Row(
        children: [
          Icon(
            icon,
            size: 20,
            color: colorScheme.onPrimaryContainer,
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              label,
              style: TextStyle(
                color:
                colorScheme.onPrimaryContainer,
              ),
            ),
          ),
          Flexible(
            child: Text(
              value,
              textAlign: TextAlign.end,
              style: TextStyle(
                color:
                colorScheme.onPrimaryContainer,
                fontWeight: FontWeight.w900,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildFullTankCard() {
    final colorScheme = Theme.of(context).colorScheme;

    return SwitchListTile.adaptive(
      value: _isFullTank,
      onChanged: (value) {
        setState(() {
          _isFullTank = value;
        });
      },
      contentPadding: const EdgeInsets.symmetric(
        horizontal: 16,
        vertical: 4,
      ),
      tileColor: colorScheme.surfaceContainer,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(20),
        side: BorderSide(
          color: colorScheme.outlineVariant,
        ),
      ),
      secondary: Icon(
        Icons.local_gas_station_rounded,
        color: _fuelAccent,
      ),
      title: const Text(
        'Full tank refill',
        style: TextStyle(
          fontWeight: FontWeight.w800,
        ),
      ),
      subtitle: const Text(
        'Enable this for accurate mileage calculation.',
      ),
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
            Icons.auto_awesome_rounded,
            color: colorScheme.onTertiaryContainer,
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Text(
              'Enter the exact quantity, price and odometer reading. '
                  'These values help TravMateX calculate fuel expenses '
                  'and vehicle efficiency accurately.',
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

  @override
  Widget build(BuildContext context) {
    if (_isLoadingData) {
      return const Scaffold(
        body: Center(
          child: CircularProgressIndicator(),
        ),
      );
    }

    return Scaffold(
      appBar: AppBar(
        title: const Text('Add Fuel Log'),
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
                  'Choose the vehicle and optionally connect this refill to a trip.',
                ),

                const SizedBox(height: 16),

                DropdownButtonFormField<String>(
                  initialValue: _vehicleId,
                  isExpanded: true,
                  decoration: _inputDecoration(
                    label: 'Select vehicle',
                    hint: _vehicles.isEmpty
                        ? 'No vehicles available'
                        : 'Choose a vehicle',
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
                  initialValue: _tripId,
                  isExpanded: true,
                  decoration: _inputDecoration(
                    label: 'Trip (optional)',
                    hint: _trips.isEmpty
                        ? 'No trips available'
                        : 'Connect this refill to a trip',
                    icon: Icons.route_rounded,
                    suffixIcon: _tripId == null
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
                  title: 'Refill information',
                  subtitle:
                  'Enter the station and fuel or charging details.',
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
                    hint: _fuelType == 'EV Charging'
                        ? 'Example: 38.5'
                        : _fuelType == 'CNG'
                        ? 'Example: 8.2'
                        : 'Example: 25.5',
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
                    hint: 'Example: 102.50',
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
                  title: 'Vehicle reading',
                  subtitle:
                  'Record the odometer value at the time of refill.',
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
                    helperText:
                    'Enter the current vehicle kilometre reading.',
                  ),
                  validator: (value) {
                    return _positiveNumberValidator(
                      value,
                      'odometer reading',
                    );
                  },
                ),

                const SizedBox(height: 16),

                _buildFullTankCard(),

                const SizedBox(height: 16),

                _buildFuelIntelligenceCard(),

                const SizedBox(height: 27),

                _sectionTitle(
                  icon: Icons.payment_rounded,
                  title: 'Payment and date',
                  subtitle:
                  'Choose how and when this refill was paid.',
                ),

                const SizedBox(height: 16),

                _buildPaymentSelector(),

                const SizedBox(height: 17),

                _buildDateCard(),

                const SizedBox(height: 27),

                _sectionTitle(
                  icon: Icons.notes_rounded,
                  title: 'Additional notes',
                  subtitle:
                  'Add optional information about this refill.',
                ),

                const SizedBox(height: 16),

                TextFormField(
                  controller: _notesController,
                  maxLines: 4,
                  maxLength: 250,
                  textCapitalization:
                  TextCapitalization.sentences,
                  textInputAction:
                  TextInputAction.newline,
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
                          ? 'Saving Fuel Log...'
                          : 'Save Fuel Log',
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