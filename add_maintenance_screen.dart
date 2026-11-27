import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:uuid/uuid.dart';

import '../models/maintenance_model.dart';
import '../services/maintenance_service.dart';

class AddMaintenanceScreen extends StatefulWidget {
  const AddMaintenanceScreen({super.key});

  @override
  State<AddMaintenanceScreen> createState() => _AddMaintenanceScreenState();
}

class _AddMaintenanceScreenState extends State<AddMaintenanceScreen> {
  final _formKey = GlobalKey<FormState>();
  final _service = MaintenanceService();
  final _uuid = const Uuid();

  final _currentOdo = TextEditingController();
  final _lastServiceOdo = TextEditingController();
  final _interval = TextEditingController();
  final _cost = TextEditingController();
  final _notes = TextEditingController();
  final _dateIntervalDays = TextEditingController();

  bool _loading = true;
  bool _saving = false;
  bool _trackByKm = true;
  bool _trackByDate = false;

  String? _vehicleId;
  String? _vehicleName;
  String _type = 'Engine Oil';

  DateTime? _lastServiceDate;
  DateTime? _nextDueDate;

  List<Map<String, dynamic>> _vehicles = [];

  final _types = const [
    'Engine Oil',
    'General Service',
    'Air Filter',
    'Brake Pads',
    'Tyres',
    'Coolant',
    'Battery',
    'Chain Service',
    'Spark Plug',
    'Insurance',
    'Pollution Certificate',
    'Other',
  ];

  final _defaults = const <String, double>{
    'Engine Oil': 3000,
    'General Service': 5000,
    'Air Filter': 10000,
    'Brake Pads': 15000,
    'Tyres': 30000,
    'Coolant': 20000,
    'Battery': 0,
    'Chain Service': 750,
    'Spark Plug': 15000,
    'Insurance': 0,
    'Pollution Certificate': 0,
    'Other': 0,
  };

  final _defaultDays = const <String, int>{
    'Engine Oil': 180,
    'General Service': 180,
    'Air Filter': 365,
    'Brake Pads': 365,
    'Tyres': 730,
    'Coolant': 730,
    'Battery': 1095,
    'Chain Service': 30,
    'Spark Plug': 365,
    'Insurance': 365,
    'Pollution Certificate': 180,
    'Other': 365,
  };

  @override
  void initState() {
    super.initState();
    _setDefaultInterval();
    _loadVehicles();
  }

  @override
  void dispose() {
    _currentOdo.dispose();
    _lastServiceOdo.dispose();
    _interval.dispose();
    _cost.dispose();
    _notes.dispose();
    _dateIntervalDays.dispose();
    super.dispose();
  }

  Future<void> _loadVehicles() async {
    final user = FirebaseAuth.instance.currentUser;
    if (user == null) {
      if (mounted) setState(() => _loading = false);
      return;
    }

    try {
      final snap = await FirebaseFirestore.instance
          .collection('users')
          .doc(user.uid)
          .collection('vehicles')
          .orderBy('vehicleName')
          .get();

      if (!mounted) return;
      setState(() {
        _vehicles = snap.docs.map((d) {
          final data = d.data();
          return <String, dynamic>{
            ...data,
            'id': data['id'] ?? d.id,
          };
        }).toList();
        _loading = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() => _loading = false);
      _message('Unable to load vehicles: $e');
    }
  }

  void _setDefaultInterval() {
    final value = _defaults[_type] ?? 0;
    final days = _defaultDays[_type] ?? 365;

    _interval.text = value > 0 ? value.toStringAsFixed(0) : '';
    _dateIntervalDays.text = days.toString();
  }

  double _num(TextEditingController c) =>
      double.tryParse(c.text.trim()) ?? 0;

  String _date(DateTime? d) {
    if (d == null) return 'Not selected';
    final day = d.day.toString().padLeft(2, '0');
    final month = d.month.toString().padLeft(2, '0');
    return '$day/$month/${d.year}';
  }

  Future<void> _pickLastDate() async {
    final picked = await showDatePicker(
      context: context,
      initialDate: _lastServiceDate ?? DateTime.now(),
      firstDate: DateTime(2010),
      lastDate: DateTime(2040),
    );
    if (picked != null && mounted) {
      setState(() => _lastServiceDate = picked);
    }
  }

  Future<void> _pickDueDate() async {
    final picked = await showDatePicker(
      context: context,
      initialDate: _nextDueDate ?? DateTime.now().add(const Duration(days: 365)),
      firstDate: DateTime.now().subtract(const Duration(days: 3650)),
      lastDate: DateTime(2040),
    );
    if (picked != null && mounted) {
      setState(() => _nextDueDate = picked);
    }
  }

  String? _kmValidator(String? value) {
    if (!_trackByKm) return null;
    final text = value?.trim() ?? '';
    if (text.isEmpty) return 'Enter a value';
    final n = double.tryParse(text);
    if (n == null || n < 0) return 'Enter a valid number';
    return null;
  }

  void _message(String text) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(text),
        behavior: SnackBarBehavior.floating,
        backgroundColor: Theme.of(context).colorScheme.error,
      ),
    );
  }

  Future<void> _save() async {
    FocusScope.of(context).unfocus();

    if (!_formKey.currentState!.validate()) return;

    if (_vehicleId == null || _vehicleName == null) {
      _message('Select a vehicle');
      return;
    }

    if (!_trackByKm && !_trackByDate) {
      _message('Enable kilometre or date tracking');
      return;
    }

    if (_trackByDate && _nextDueDate == null) {
      _message('Select the next due date');
      return;
    }

    final user = FirebaseAuth.instance.currentUser;
    if (user == null) {
      _message('Please log in again');
      return;
    }

    final current = _num(_currentOdo);
    final last = _num(_lastServiceOdo);

    if (_trackByKm && current < last) {
      _message('Current odometer cannot be lower than last service odometer');
      return;
    }

    setState(() => _saving = true);

    try {
      final now = Timestamp.now();
      final item = MaintenanceModel(
        id: _uuid.v4(),
        userId: user.uid,
        vehicleId: _vehicleId!,
        vehicleName: _vehicleName!,
        maintenanceType: _type,
        notes: _notes.text.trim(),
        currentOdometer: current,
        lastServiceOdometer: last,
        serviceIntervalKm: _trackByKm ? _num(_interval) : 0,
        lastServiceDate: _lastServiceDate == null
            ? null
            : Timestamp.fromDate(_lastServiceDate!),
        nextDueDate: _nextDueDate == null
            ? null
            : Timestamp.fromDate(_nextDueDate!),
        serviceIntervalDays: _trackByDate
            ? (int.tryParse(_dateIntervalDays.text.trim()) ?? 0)
            : 0,
        serviceCost: double.tryParse(_cost.text.trim()) ?? 0,
        trackByKm: _trackByKm,
        trackByDate: _trackByDate,
        createdAt: now,
        updatedAt: now,
      );

      await _service.addMaintenance(item);

      if (!mounted) return;
      Navigator.pop(context, true);
    } catch (e) {
      _message('Unable to save maintenance: $e');
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  Widget _header(IconData icon, String title, String subtitle) {
    final c = Theme.of(context).colorScheme;
    final t = Theme.of(context).textTheme;
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Container(
          width: 44,
          height: 44,
          decoration: BoxDecoration(
            color: c.primaryContainer,
            borderRadius: BorderRadius.circular(14),
          ),
          child: Icon(icon, color: c.onPrimaryContainer),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(title, style: t.titleMedium?.copyWith(fontWeight: FontWeight.w900)),
              const SizedBox(height: 3),
              Text(
                subtitle,
                style: t.bodySmall?.copyWith(
                  color: c.onSurfaceVariant,
                  height: 1.35,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _dateTile(String label, DateTime? date, VoidCallback onTap) {
    return ListTile(
      onTap: onTap,
      tileColor: Theme.of(context).colorScheme.surfaceContainer,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
      leading: const Icon(Icons.calendar_month_rounded),
      title: Text(label),
      subtitle: Text(_date(date)),
      trailing: const Icon(Icons.chevron_right_rounded),
    );
  }

  Widget _preview() {
    final c = Theme.of(context).colorScheme;
    final current = _num(_currentOdo);
    final last = _num(_lastServiceOdo);
    final interval = _num(_interval);
    final next = last + interval;
    final remaining = next - current;

    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: c.primaryContainer,
        borderRadius: BorderRadius.circular(24),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Maintenance Preview',
            style: TextStyle(
              color: c.onPrimaryContainer,
              fontWeight: FontWeight.w900,
              fontSize: 16,
            ),
          ),
          const SizedBox(height: 12),
          if (_trackByKm) ...[
            Text(
              'Next due: ${next.toStringAsFixed(0)} km',
              style: TextStyle(color: c.onPrimaryContainer),
            ),
            const SizedBox(height: 4),
            Text(
              remaining >= 0
                  ? '${remaining.toStringAsFixed(0)} km remaining'
                  : '${remaining.abs().toStringAsFixed(0)} km overdue',
              style: TextStyle(
                color: c.onPrimaryContainer,
                fontWeight: FontWeight.w900,
              ),
            ),
          ],
          if (_trackByDate) ...[
            if (_trackByKm) const SizedBox(height: 8),
            Text(
              'Next due date: ${_date(_nextDueDate)}',
              style: TextStyle(color: c.onPrimaryContainer),
            ),
          ],
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    if (_loading) {
      return const Scaffold(body: Center(child: CircularProgressIndicator()));
    }

    return Scaffold(
      appBar: AppBar(title: const Text('Add Maintenance')),
      body: SafeArea(
        child: Form(
          key: _formKey,
          child: ListView(
            padding: const EdgeInsets.fromLTRB(18, 16, 18, 36),
            children: [
              _header(
                Icons.directions_car_rounded,
                'Vehicle & Maintenance',
                'Choose the vehicle and maintenance type.',
              ),
              const SizedBox(height: 14),
              DropdownButtonFormField<String>(
                initialValue: _vehicleId,
                isExpanded: true,
                decoration: const InputDecoration(
                  labelText: 'Select vehicle',
                  prefixIcon: Icon(Icons.directions_car_rounded),
                ),
                items: _vehicles.map((vehicle) {
                  return DropdownMenuItem<String>(
                    value: vehicle['id']?.toString(),
                    child: Text(vehicle['vehicleName']?.toString() ?? 'Vehicle'),
                  );
                }).toList(),
                onChanged: (value) {
                  if (value == null) return;
                  final selected = _vehicles.firstWhere(
                        (v) => v['id']?.toString() == value,
                  );
                  setState(() {
                    _vehicleId = value;
                    _vehicleName = selected['vehicleName']?.toString() ?? 'Vehicle';
                  });
                },
                validator: (value) => value == null ? 'Select a vehicle' : null,
              ),
              const SizedBox(height: 14),
              DropdownButtonFormField<String>(
                initialValue: _type,
                decoration: const InputDecoration(
                  labelText: 'Maintenance type',
                  prefixIcon: Icon(Icons.build_rounded),
                ),
                items: _types
                    .map((type) => DropdownMenuItem(value: type, child: Text(type)))
                    .toList(),
                onChanged: (value) {
                  if (value == null) return;
                  setState(() {
                    _type = value;
                    _setDefaultInterval();
                  });
                },
              ),
              const SizedBox(height: 24),

              _header(
                Icons.tune_rounded,
                'Tracking Method',
                'Track by kilometres, date, or both.',
              ),
              const SizedBox(height: 10),
              SwitchListTile.adaptive(
                value: _trackByKm,
                onChanged: (v) => setState(() => _trackByKm = v),
                title: const Text('Track by kilometres'),
                subtitle: const Text('Best for oil, service, tyres, brakes and chain.'),
                secondary: const Icon(Icons.route_rounded),
              ),
              SwitchListTile.adaptive(
                value: _trackByDate,
                onChanged: (v) => setState(() => _trackByDate = v),
                title: const Text('Track by date'),
                subtitle: const Text('Best for insurance, battery and certificates.'),
                secondary: const Icon(Icons.calendar_month_rounded),
              ),

              if (_trackByKm) ...[
                const SizedBox(height: 22),
                _header(
                  Icons.speed_rounded,
                  'Kilometre Tracking',
                  'Enter current odometer, last service odometer and interval.',
                ),
                const SizedBox(height: 14),
                TextFormField(
                  controller: _currentOdo,
                  keyboardType: const TextInputType.numberWithOptions(decimal: true),
                  inputFormatters: [
                    FilteringTextInputFormatter.allow(RegExp(r'^\d*\.?\d{0,1}')),
                  ],
                  decoration: const InputDecoration(
                    labelText: 'Current odometer (km)',
                    prefixIcon: Icon(Icons.speed_rounded),
                  ),
                  validator: _kmValidator,
                  onChanged: (_) => setState(() {}),
                ),
                const SizedBox(height: 14),
                TextFormField(
                  controller: _lastServiceOdo,
                  keyboardType: const TextInputType.numberWithOptions(decimal: true),
                  decoration: const InputDecoration(
                    labelText: 'Last service odometer (km)',
                    prefixIcon: Icon(Icons.history_rounded),
                  ),
                  validator: _kmValidator,
                  onChanged: (_) => setState(() {}),
                ),
                const SizedBox(height: 14),
                TextFormField(
                  controller: _interval,
                  keyboardType: const TextInputType.numberWithOptions(decimal: true),
                  decoration: const InputDecoration(
                    labelText: 'Service interval (km)',
                    prefixIcon: Icon(Icons.repeat_rounded),
                  ),
                  validator: _kmValidator,
                  onChanged: (_) => setState(() {}),
                ),
              ],

              if (_trackByDate) ...[
                const SizedBox(height: 22),
                _header(
                  Icons.calendar_month_rounded,
                  'Date Tracking',
                  'Set the last service and next due dates.',
                ),
                const SizedBox(height: 14),
                _dateTile('Last service date', _lastServiceDate, _pickLastDate),
                const SizedBox(height: 10),
                _dateTile('Next due date', _nextDueDate, _pickDueDate),
                const SizedBox(height: 14),
                TextFormField(
                  controller: _dateIntervalDays,
                  keyboardType: TextInputType.number,
                  decoration: const InputDecoration(
                    labelText: 'Repeat interval (days)',
                    helperText:
                    'Used to automatically calculate the next due date after service.',
                    prefixIcon: Icon(Icons.repeat_rounded),
                  ),
                  validator: (value) {
                    if (!_trackByDate) return null;
                    final days = int.tryParse(value?.trim() ?? '');
                    if (days == null || days <= 0) {
                      return 'Enter a valid repeat interval';
                    }
                    return null;
                  },
                ),
              ],

              const SizedBox(height: 24),
              _preview(),
              const SizedBox(height: 24),

              _header(
                Icons.payments_outlined,
                'Cost & Notes',
                'Optional service cost and notes.',
              ),
              const SizedBox(height: 14),
              TextFormField(
                controller: _cost,
                keyboardType: const TextInputType.numberWithOptions(decimal: true),
                decoration: const InputDecoration(
                  labelText: 'Service cost',
                  prefixIcon: Icon(Icons.currency_rupee_rounded),
                ),
              ),
              const SizedBox(height: 14),
              TextFormField(
                controller: _notes,
                maxLines: 3,
                decoration: const InputDecoration(
                  labelText: 'Notes',
                  hintText: 'Example: Castrol 10W40 engine oil used',
                  prefixIcon: Icon(Icons.notes_rounded),
                ),
              ),
              const SizedBox(height: 24),
              SizedBox(
                height: 56,
                child: FilledButton.icon(
                  onPressed: _saving ? null : _save,
                  icon: _saving
                      ? const SizedBox(
                    width: 22,
                    height: 22,
                    child: CircularProgressIndicator(strokeWidth: 2.3),
                  )
                      : const Icon(Icons.save_rounded),
                  label: Text(
                    _saving ? 'Saving...' : 'Save Maintenance',
                    style: const TextStyle(fontWeight: FontWeight.w900),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
