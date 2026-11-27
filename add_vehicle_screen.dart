import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:uuid/uuid.dart';

import '../../models/vehicle_model.dart';
import '../../services/vehicle_service.dart';

class AddVehicleScreen extends StatefulWidget {
  const AddVehicleScreen({super.key});

  @override
  State<AddVehicleScreen> createState() =>
      _AddVehicleScreenState();
}

class _AddVehicleScreenState extends State<AddVehicleScreen> {
  final GlobalKey<FormState> _formKey = GlobalKey<FormState>();

  final VehicleService _vehicleService = VehicleService();
  final Uuid _uuid = const Uuid();

  final TextEditingController _vehicleNameController =
  TextEditingController();

  final TextEditingController _brandController =
  TextEditingController();

  final TextEditingController _mileageController =
  TextEditingController();

  final TextEditingController _capacityController =
  TextEditingController();

  String _vehicleType = 'Car';
  String _fuelType = 'Petrol';

  bool _isSaving = false;

  final List<String> _vehicleTypes = const [
    'Car',
    'Bike',
    'SUV',
    'Van',
  ];

  final List<String> _fuelTypes = const [
    'Petrol',
    'Diesel',
    'CNG',
    'Electric',
    'Hybrid',
  ];

  @override
  void dispose() {
    _vehicleNameController.dispose();
    _brandController.dispose();
    _mileageController.dispose();
    _capacityController.dispose();
    super.dispose();
  }

  IconData get _vehicleIcon {
    if (_fuelType == 'Electric') {
      return Icons.electric_car_rounded;
    }

    if (_vehicleType == 'Bike') {
      return Icons.two_wheeler_rounded;
    }

    if (_vehicleType == 'Van') {
      return Icons.airport_shuttle_rounded;
    }

    if (_vehicleType == 'SUV') {
      return Icons.directions_car_filled_rounded;
    }

    return Icons.directions_car_rounded;
  }

  String get _mileageLabel {
    switch (_fuelType) {
      case 'Electric':
        return 'Driving Range (km/full charge)';
      case 'CNG':
        return 'Expected Mileage (km/kg)';
      case 'Hybrid':
        return 'Expected Mileage (km/L)';
      default:
        return 'Expected Mileage (km/L)';
    }
  }

  String get _mileageHint {
    switch (_fuelType) {
      case 'Electric':
        return 'Example: 450';
      case 'CNG':
        return 'Example: 26';
      case 'Diesel':
        return 'Example: 22';
      case 'Hybrid':
        return 'Example: 24';
      default:
        return 'Example: 18';
    }
  }

  String get _capacityLabel {
    switch (_fuelType) {
      case 'Electric':
        return 'Battery Capacity (kWh)';
      case 'CNG':
        return 'Cylinder Capacity (kg)';
      default:
        return 'Fuel Tank Capacity (L)';
    }
  }

  String get _capacityHint {
    switch (_fuelType) {
      case 'Electric':
        return 'Example: 60';
      case 'CNG':
        return 'Example: 12';
      default:
        return 'Example: 45';
    }
  }

  IconData get _capacityIcon {
    if (_fuelType == 'Electric') {
      return Icons.battery_charging_full_rounded;
    }

    return Icons.local_gas_station_rounded;
  }

  String get _previewMileage {
    final value = _mileageController.text.trim();

    if (value.isEmpty) {
      return _fuelType == 'Electric'
          ? '0 km range'
          : _fuelType == 'CNG'
          ? '0 km/kg'
          : '0 km/L';
    }

    if (_fuelType == 'Electric') {
      return '$value km range';
    }

    if (_fuelType == 'CNG') {
      return '$value km/kg';
    }

    return '$value km/L';
  }

  String get _previewCapacity {
    final value = _capacityController.text.trim();

    if (value.isEmpty) {
      return _fuelType == 'Electric'
          ? '0 kWh'
          : _fuelType == 'CNG'
          ? '0 kg'
          : '0 L';
    }

    if (_fuelType == 'Electric') {
      return '$value kWh';
    }

    if (_fuelType == 'CNG') {
      return '$value kg';
    }

    return '$value L';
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
        backgroundColor:
        isError ? colourScheme.error : const Color(0xFF168A48),
        behavior: SnackBarBehavior.floating,
      ),
    );
  }

  String? _requiredTextValidator(
      String? value,
      String fieldName,
      ) {
    final text = value?.trim() ?? '';

    if (text.isEmpty) {
      return 'Enter $fieldName';
    }

    if (text.length < 2) {
      return '$fieldName must contain at least 2 characters';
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

  Future<void> _saveVehicle() async {
    FocusScope.of(context).unfocus();

    if (!_formKey.currentState!.validate()) {
      return;
    }

    setState(() {
      _isSaving = true;
    });

    try {
      final vehicle = VehicleModel(
        id: _uuid.v4(),
        vehicleName: _vehicleNameController.text.trim(),
        brand: _brandController.text.trim(),
        vehicleType: _vehicleType,
        fuelType: _fuelType,
        mileage: double.parse(
          _mileageController.text.trim(),
        ),
        tankCapacity: double.parse(
          _capacityController.text.trim(),
        ),
      );

      await _vehicleService.addVehicle(vehicle);

      if (!mounted) return;

      Navigator.pop(context, true);
    } catch (error) {
      _showMessage(
        'Unable to save vehicle. Please try again.\n$error',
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
            size: 23,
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
                  height: 1.35,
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
        borderRadius: BorderRadius.circular(28),
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            colourScheme.primary,
            colourScheme.secondary,
          ],
        ),
        boxShadow: [
          BoxShadow(
            color: colourScheme.primary.withValues(alpha: 0.24),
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
                  'Add your vehicle',
                  style: textTheme.headlineSmall?.copyWith(
                    color: colourScheme.onPrimary,
                    fontWeight: FontWeight.w900,
                  ),
                ),
                const SizedBox(height: 8),
                Text(
                  'Enter accurate details so TravMateX can estimate '
                      'fuel cost, mileage and trip expenses.',
                  style: textTheme.bodyMedium?.copyWith(
                    color: colourScheme.onPrimary.withValues(
                      alpha: 0.86,
                    ),
                    height: 1.45,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 15),
          Container(
            width: 84,
            height: 84,
            decoration: BoxDecoration(
              color: colourScheme.onPrimary.withValues(
                alpha: 0.15,
              ),
              shape: BoxShape.circle,
            ),
            child: Icon(
              _vehicleIcon,
              size: 45,
              color: colourScheme.onPrimary,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildVehiclePreview() {
    final colourScheme = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;

    final name = _vehicleNameController.text.trim().isEmpty
        ? 'Your Vehicle'
        : _vehicleNameController.text.trim();

    final brand = _brandController.text.trim().isEmpty
        ? 'Vehicle brand'
        : _brandController.text.trim();

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: colourScheme.surfaceContainer,
        borderRadius: BorderRadius.circular(24),
        border: Border.all(
          color: colourScheme.outlineVariant,
        ),
      ),
      child: Row(
        children: [
          Container(
            width: 66,
            height: 66,
            decoration: BoxDecoration(
              color: colourScheme.primaryContainer,
              borderRadius: BorderRadius.circular(20),
            ),
            child: Icon(
              _vehicleIcon,
              size: 36,
              color: colourScheme.onPrimaryContainer,
            ),
          ),
          const SizedBox(width: 15),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  name,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.w900,
                  ),
                ),
                const SizedBox(height: 3),
                Text(
                  brand,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: textTheme.bodyMedium?.copyWith(
                    color: colourScheme.onSurfaceVariant,
                  ),
                ),
                const SizedBox(height: 10),
                Wrap(
                  spacing: 8,
                  runSpacing: 7,
                  children: [
                    _previewChip(_vehicleType),
                    _previewChip(_fuelType),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _previewChip(String label) {
    final colourScheme = Theme.of(context).colorScheme;

    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: 10,
        vertical: 6,
      ),
      decoration: BoxDecoration(
        color: colourScheme.primaryContainer,
        borderRadius: BorderRadius.circular(18),
      ),
      child: Text(
        label,
        style: TextStyle(
          color: colourScheme.onPrimaryContainer,
          fontSize: 12,
          fontWeight: FontWeight.w800,
        ),
      ),
    );
  }

  Widget _buildPerformanceSummary() {
    final colourScheme = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;

    return Row(
      children: [
        Expanded(
          child: _smallSummaryCard(
            icon: _fuelType == 'Electric'
                ? Icons.route_rounded
                : Icons.speed_rounded,
            title:
            _fuelType == 'Electric' ? 'Range' : 'Mileage',
            value: _previewMileage,
          ),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: _smallSummaryCard(
            icon: _capacityIcon,
            title: _fuelType == 'Electric'
                ? 'Battery'
                : _fuelType == 'CNG'
                ? 'Cylinder'
                : 'Capacity',
            value: _previewCapacity,
          ),
        ),
      ],
    );
  }

  Widget _smallSummaryCard({
    required IconData icon,
    required String title,
    required String value,
  }) {
    final colourScheme = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;

    return Container(
      padding: const EdgeInsets.all(15),
      decoration: BoxDecoration(
        color: colourScheme.surfaceContainerHighest,
        borderRadius: BorderRadius.circular(20),
      ),
      child: Column(
        children: [
          Icon(
            icon,
            color: colourScheme.primary,
            size: 25,
          ),
          const SizedBox(height: 9),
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
            style: textTheme.bodySmall?.copyWith(
              color: colourScheme.onSurfaceVariant,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildTipCard() {
    final colourScheme = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;

    return Container(
      padding: const EdgeInsets.all(17),
      decoration: BoxDecoration(
        color: colourScheme.tertiaryContainer,
        borderRadius: BorderRadius.circular(22),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(
            Icons.lightbulb_outline_rounded,
            color: colourScheme.onTertiaryContainer,
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Text(
              _fuelType == 'Electric'
                  ? 'Enter the practical driving range you normally '
                  'receive from a full charge, not only the claimed range.'
                  : 'Enter the mileage you normally receive in real driving. '
                  'TravMateX will use it for trip and fuel calculations.',
              style: textTheme.bodyMedium?.copyWith(
                color: colourScheme.onTertiaryContainer,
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
    final colourScheme = Theme.of(context).colorScheme;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Add Vehicle'),
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          keyboardDismissBehavior:
          ScrollViewKeyboardDismissBehavior.onDrag,
          padding: const EdgeInsets.fromLTRB(
            18,
            16,
            18,
            34,
          ),
          child: Form(
            key: _formKey,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                _buildHeroCard(),
                const SizedBox(height: 26),

                _sectionTitle(
                  icon: Icons.badge_outlined,
                  title: 'Vehicle identity',
                  subtitle:
                  'Give your vehicle a recognisable name and brand.',
                ),
                const SizedBox(height: 16),

                TextFormField(
                  controller: _vehicleNameController,
                  textCapitalization: TextCapitalization.words,
                  textInputAction: TextInputAction.next,
                  decoration: _inputDecoration(
                    label: 'Vehicle name',
                    hint: 'Example: My Ertiga',
                    icon: Icons.directions_car_outlined,
                    helperText:
                    'Use a name that helps you identify this vehicle.',
                  ),
                  validator: (value) {
                    return _requiredTextValidator(
                      value,
                      'vehicle name',
                    );
                  },
                  onChanged: (_) {
                    setState(() {});
                  },
                ),

                const SizedBox(height: 17),

                TextFormField(
                  controller: _brandController,
                  textCapitalization: TextCapitalization.words,
                  textInputAction: TextInputAction.next,
                  decoration: _inputDecoration(
                    label: 'Manufacturer / brand',
                    hint: 'Example: Maruti Suzuki',
                    icon: Icons.business_outlined,
                  ),
                  validator: (value) {
                    return _requiredTextValidator(
                      value,
                      'vehicle brand',
                    );
                  },
                  onChanged: (_) {
                    setState(() {});
                  },
                ),

                const SizedBox(height: 26),

                _sectionTitle(
                  icon: Icons.tune_rounded,
                  title: 'Vehicle configuration',
                  subtitle:
                  'Select the category and energy source.',
                ),
                const SizedBox(height: 16),

                DropdownButtonFormField<String>(
                  initialValue: _vehicleType,
                  decoration: _inputDecoration(
                    label: 'Vehicle type',
                    hint: 'Select vehicle type',
                    icon: _vehicleIcon,
                  ),
                  items: _vehicleTypes.map((type) {
                    return DropdownMenuItem<String>(
                      value: type,
                      child: Text(type),
                    );
                  }).toList(),
                  onChanged: (value) {
                    if (value == null) return;

                    setState(() {
                      _vehicleType = value;
                    });
                  },
                ),

                const SizedBox(height: 17),

                DropdownButtonFormField<String>(
                  initialValue: _fuelType,
                  decoration: _inputDecoration(
                    label: 'Fuel / power type',
                    hint: 'Select fuel type',
                    icon: _capacityIcon,
                  ),
                  items: _fuelTypes.map((type) {
                    return DropdownMenuItem<String>(
                      value: type,
                      child: Text(type),
                    );
                  }).toList(),
                  onChanged: (value) {
                    if (value == null) return;

                    setState(() {
                      _fuelType = value;
                      _mileageController.clear();
                      _capacityController.clear();
                    });
                  },
                ),

                const SizedBox(height: 26),

                _sectionTitle(
                  icon: Icons.analytics_outlined,
                  title: 'Performance information',
                  subtitle:
                  'Use realistic values for accurate calculations.',
                ),
                const SizedBox(height: 16),

                TextFormField(
                  controller: _mileageController,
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
                    label: _mileageLabel,
                    hint: _mileageHint,
                    icon: _fuelType == 'Electric'
                        ? Icons.route_rounded
                        : Icons.speed_rounded,
                  ),
                  validator: (value) {
                    return _positiveNumberValidator(
                      value,
                      _fuelType == 'Electric'
                          ? 'driving range'
                          : 'mileage',
                    );
                  },
                  onChanged: (_) {
                    setState(() {});
                  },
                ),

                const SizedBox(height: 17),

                TextFormField(
                  controller: _capacityController,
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
                    label: _capacityLabel,
                    hint: _capacityHint,
                    icon: _capacityIcon,
                  ),
                  validator: (value) {
                    return _positiveNumberValidator(
                      value,
                      'capacity',
                    );
                  },
                  onChanged: (_) {
                    setState(() {});
                  },
                  onFieldSubmitted: (_) {
                    if (!_isSaving) {
                      _saveVehicle();
                    }
                  },
                ),

                const SizedBox(height: 24),

                _buildVehiclePreview(),
                const SizedBox(height: 14),

                _buildPerformanceSummary(),
                const SizedBox(height: 18),

                _buildTipCard(),
                const SizedBox(height: 26),

                SizedBox(
                  width: double.infinity,
                  height: 58,
                  child: FilledButton.icon(
                    onPressed:
                    _isSaving ? null : _saveVehicle,
                    icon: _isSaving
                        ? const SizedBox(
                      width: 23,
                      height: 23,
                      child: CircularProgressIndicator(
                        strokeWidth: 2.5,
                      ),
                    )
                        : const Icon(
                      Icons.add_circle_outline_rounded,
                    ),
                    label: Text(
                      _isSaving
                          ? 'Saving Vehicle...'
                          : 'Add Vehicle',
                      style: const TextStyle(
                        fontSize: 17,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    style: FilledButton.styleFrom(
                      backgroundColor: colourScheme.primary,
                      foregroundColor: colourScheme.onPrimary,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(18),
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