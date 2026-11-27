import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';

import '../models/maintenance_model.dart';
import '../services/maintenance_service.dart';
import 'add_maintenance_screen.dart';
import 'maintenance_history_screen.dart';

class MaintenanceListScreen extends StatefulWidget {
  const MaintenanceListScreen({super.key});

  @override
  State<MaintenanceListScreen> createState() => _MaintenanceListScreenState();
}

class _MaintenanceListScreenState extends State<MaintenanceListScreen> {
  final MaintenanceService _service = MaintenanceService();

  String _filter = 'All';

  final _filters = const [
    'All',
    'Good',
    'Due Soon',
    'Overdue',
  ];

  Future<void> _openAdd() async {
    final result = await Navigator.push<bool>(
      context,
      MaterialPageRoute(
        builder: (_) => const AddMaintenanceScreen(),
      ),
    );

    if (!mounted) return;

    if (result == true) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Maintenance reminder added'),
          behavior: SnackBarBehavior.floating,
        ),
      );
    }
  }

  Color _statusColor(String status) {
    switch (status) {
      case 'Overdue':
        return Colors.red;
      case 'Due Soon':
        return Colors.orange;
      default:
        return Colors.green;
    }
  }

  IconData _icon(String type) {
    switch (type.toLowerCase()) {
      case 'engine oil':
        return Icons.oil_barrel_rounded;
      case 'tyres':
        return Icons.tire_repair_rounded;
      case 'battery':
        return Icons.battery_charging_full_rounded;
      case 'coolant':
        return Icons.water_drop_rounded;
      case 'brake pads':
        return Icons.car_repair_rounded;
      case 'chain service':
        return Icons.settings_rounded;
      case 'insurance':
        return Icons.shield_rounded;
      case 'pollution certificate':
        return Icons.eco_rounded;
      default:
        return Icons.build_circle_rounded;
    }
  }

  String _formatDate(Timestamp? timestamp) {
    if (timestamp == null) return 'Not set';
    final d = timestamp.toDate();
    final day = d.day.toString().padLeft(2, '0');
    final month = d.month.toString().padLeft(2, '0');
    return '$day/$month/${d.year}';
  }

  double _progress(MaintenanceModel item) {
    if (!item.trackByKm || item.serviceIntervalKm <= 0) {
      return 0;
    }

    final travelled =
        item.currentOdometer - item.lastServiceOdometer;
    return (travelled / item.serviceIntervalKm).clamp(0.0, 1.0);
  }

  Widget _card(MaintenanceModel item) {
    final c = Theme.of(context).colorScheme;
    final t = Theme.of(context).textTheme;
    final accent = _statusColor(item.status);

    return Container(
      margin: const EdgeInsets.only(bottom: 16),
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: c.surfaceContainer,
        borderRadius: BorderRadius.circular(25),
        border: Border.all(color: c.outlineVariant),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 58,
                height: 58,
                decoration: BoxDecoration(
                  color: accent.withValues(alpha: 0.14),
                  borderRadius: BorderRadius.circular(18),
                ),
                child: Icon(
                  _icon(item.maintenanceType),
                  color: accent,
                  size: 31,
                ),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      item.maintenanceType,
                      style: t.titleMedium?.copyWith(
                        fontWeight: FontWeight.w900,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      item.vehicleName,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: t.bodyMedium?.copyWith(
                        color: c.onSurfaceVariant,
                      ),
                    ),
                  ],
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 6,
                ),
                decoration: BoxDecoration(
                  color: accent.withValues(alpha: 0.13),
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Text(
                  item.status,
                  style: TextStyle(
                    color: accent,
                    fontWeight: FontWeight.w800,
                    fontSize: 12,
                  ),
                ),
              ),
            ],
          ),

          if (item.trackByKm) ...[
            const SizedBox(height: 18),
            ClipRRect(
              borderRadius: BorderRadius.circular(20),
              child: LinearProgressIndicator(
                value: _progress(item),
                minHeight: 9,
                backgroundColor: c.surfaceContainerHighest,
                valueColor: AlwaysStoppedAnimation<Color>(accent),
              ),
            ),
            const SizedBox(height: 12),
            Row(
              children: [
                Expanded(
                  child: Text(
                    item.remainingKm >= 0
                        ? '${item.remainingKm.toStringAsFixed(0)} km remaining'
                        : '${item.remainingKm.abs().toStringAsFixed(0)} km overdue',
                    style: TextStyle(
                      color: accent,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ),
                Text(
                  'Due at ${item.nextDueOdometer.toStringAsFixed(0)} km',
                  style: t.bodySmall?.copyWith(
                    color: c.onSurfaceVariant,
                  ),
                ),
              ],
            ),
          ],

          if (item.trackByDate) ...[
            const SizedBox(height: 14),
            Row(
              children: [
                const Icon(
                  Icons.calendar_month_rounded,
                  size: 19,
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    'Due: ${_formatDate(item.nextDueDate)}',
                  ),
                ),
                Text(
                  item.remainingDays >= 0
                      ? '${item.remainingDays} days'
                      : '${item.remainingDays.abs()} days overdue',
                  style: TextStyle(
                    color: accent,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ],
            ),
          ],

          if (item.serviceCost > 0) ...[
            const SizedBox(height: 13),
            Text(
              'Last service cost: ₹${item.serviceCost.toStringAsFixed(0)}',
              style: t.bodyMedium?.copyWith(
                color: c.onSurfaceVariant,
              ),
            ),
          ],

          if (item.notes.trim().isNotEmpty) ...[
            const SizedBox(height: 8),
            Text(
              item.notes,
              style: t.bodySmall?.copyWith(
                color: c.onSurfaceVariant,
              ),
            ),
          ],

          const SizedBox(height: 14),
          Row(
            children: [
              Expanded(
                child: FilledButton.icon(
                  onPressed: () => _markServiced(item),
                  icon: const Icon(Icons.check_circle_outline_rounded),
                  label: const Text(
                    'Mark Serviced',
                    style: TextStyle(fontWeight: FontWeight.w800),
                  ),
                ),
              ),
              const SizedBox(width: 8),
              IconButton(
                tooltip: 'Delete reminder',
                onPressed: () async {
                  final confirmed = await showDialog<bool>(
                    context: context,
                    builder: (dialogContext) => AlertDialog(
                      title: const Text('Delete maintenance reminder?'),
                      content: Text(
                        'Delete ${item.maintenanceType} for ${item.vehicleName}?',
                      ),
                      actions: [
                        TextButton(
                          onPressed: () =>
                              Navigator.pop(dialogContext, false),
                          child: const Text('Cancel'),
                        ),
                        FilledButton(
                          onPressed: () =>
                              Navigator.pop(dialogContext, true),
                          child: const Text('Delete'),
                        ),
                      ],
                    ),
                  );

                  if (confirmed == true) {
                    await _service.deleteMaintenance(item.id);
                  }
                },
                icon: Icon(
                  Icons.delete_outline_rounded,
                  color: c.error,
                ),
              ),
            ],
          ),
          /* old delete block removed */
          if (false)
            Align(
              alignment: Alignment.centerRight,
              child: IconButton(
                tooltip: 'Delete reminder',
                onPressed: () async {
                  final confirmed = await showDialog<bool>(
                    context: context,
                    builder: (dialogContext) => AlertDialog(
                      title: const Text('Delete maintenance reminder?'),
                      content: Text(
                        'Delete ${item.maintenanceType} for ${item.vehicleName}?',
                      ),
                      actions: [
                        TextButton(
                          onPressed: () =>
                              Navigator.pop(dialogContext, false),
                          child: const Text('Cancel'),
                        ),
                        FilledButton(
                          onPressed: () =>
                              Navigator.pop(dialogContext, true),
                          child: const Text('Delete'),
                        ),
                      ],
                    ),
                  );

                  if (confirmed == true) {
                    await _service.deleteMaintenance(item.id);
                  }
                },
                icon: Icon(
                  Icons.delete_outline_rounded,
                  color: c.error,
                ),
              ),
            ),
        ],
      ),
    );
  }


  Future<void> _markServiced(
      MaintenanceModel item,
      ) async {
    final odometerController = TextEditingController(
      text: item.currentOdometer.toStringAsFixed(0),
    );
    final costController = TextEditingController(
      text: item.serviceCost > 0
          ? item.serviceCost.toStringAsFixed(0)
          : '',
    );
    final notesController = TextEditingController();

    DateTime servicedDate = DateTime.now();

    final result = await showDialog<bool>(
      context: context,
      builder: (dialogContext) {
        return StatefulBuilder(
          builder: (context, setDialogState) {
            return AlertDialog(
              title: Text(
                'Mark ${item.maintenanceType} as serviced',
              ),
              content: SingleChildScrollView(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    if (item.trackByKm)
                      TextField(
                        controller: odometerController,
                        keyboardType:
                        const TextInputType.numberWithOptions(
                          decimal: true,
                        ),
                        decoration: const InputDecoration(
                          labelText: 'Serviced odometer (km)',
                          prefixIcon: Icon(Icons.speed_rounded),
                        ),
                      ),
                    if (item.trackByKm)
                      const SizedBox(height: 12),
                    ListTile(
                      contentPadding: EdgeInsets.zero,
                      leading:
                      const Icon(Icons.calendar_month_rounded),
                      title: const Text('Service date'),
                      subtitle: Text(
                        '${servicedDate.day.toString().padLeft(2, '0')}/'
                            '${servicedDate.month.toString().padLeft(2, '0')}/'
                            '${servicedDate.year}',
                      ),
                      onTap: () async {
                        final picked = await showDatePicker(
                          context: dialogContext,
                          initialDate: servicedDate,
                          firstDate: DateTime(2010),
                          lastDate: DateTime(2040),
                        );

                        if (picked != null) {
                          setDialogState(() {
                            servicedDate = picked;
                          });
                        }
                      },
                    ),
                    const SizedBox(height: 12),
                    TextField(
                      controller: costController,
                      keyboardType:
                      const TextInputType.numberWithOptions(
                        decimal: true,
                      ),
                      decoration: const InputDecoration(
                        labelText: 'Service cost',
                        prefixIcon:
                        Icon(Icons.currency_rupee_rounded),
                      ),
                    ),
                    const SizedBox(height: 12),
                    TextField(
                      controller: notesController,
                      maxLines: 3,
                      decoration: const InputDecoration(
                        labelText: 'Service notes',
                        prefixIcon: Icon(Icons.notes_rounded),
                      ),
                    ),
                  ],
                ),
              ),
              actions: [
                TextButton(
                  onPressed: () =>
                      Navigator.pop(dialogContext, false),
                  child: const Text('Cancel'),
                ),
                FilledButton.icon(
                  onPressed: () {
                    if (item.trackByKm) {
                      final odometer = double.tryParse(
                        odometerController.text.trim(),
                      ) ??
                          0;

                      if (odometer < item.currentOdometer) {
                        ScaffoldMessenger.of(context).showSnackBar(
                          const SnackBar(
                            content: Text(
                              'Serviced odometer cannot be lower than the current odometer.',
                            ),
                          ),
                        );
                        return;
                      }
                    }

                    Navigator.pop(dialogContext, true);
                  },
                  icon: const Icon(Icons.check_rounded),
                  label: const Text('Mark Serviced'),
                ),
              ],
            );
          },
        );
      },
    );

    if (result != true) {
      odometerController.dispose();
      costController.dispose();
      notesController.dispose();
      return;
    }

    final servicedOdometer = item.trackByKm
        ? (double.tryParse(odometerController.text.trim()) ??
        item.currentOdometer)
        : item.currentOdometer;

    final serviceCost =
        double.tryParse(costController.text.trim()) ?? 0;

    final serviceNotes = notesController.text.trim();

    odometerController.dispose();
    costController.dispose();
    notesController.dispose();

    try {
      await _service.markAsServiced(
        item: item,
        servicedOdometer: servicedOdometer,
        servicedDate: servicedDate,
        serviceCost: serviceCost,
        serviceNotes: serviceNotes,
      );

      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            '${item.maintenanceType} marked as serviced. Next reminder updated automatically.',
          ),
          behavior: SnackBarBehavior.floating,
        ),
      );
    } catch (error) {
      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            'Unable to complete maintenance: $error',
          ),
          behavior: SnackBarBehavior.floating,
          backgroundColor: Theme.of(context).colorScheme.error,
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Maintenance'),
        actions: [
          IconButton(
            tooltip: 'Service history',
            onPressed: () {
              Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (_) => const MaintenanceHistoryScreen(),
                ),
              );
            },
            icon: const Icon(Icons.history_rounded),
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: _openAdd,
        icon: const Icon(Icons.add_rounded),
        label: const Text('Add Reminder'),
      ),
      body: StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
        stream: _service.getMaintenanceRecords(),
        builder: (context, snapshot) {
          if (snapshot.hasError) {
            return Center(
              child: Padding(
                padding: const EdgeInsets.all(24),
                child: Text(
                  'Unable to load maintenance.\n${snapshot.error}',
                  textAlign: TextAlign.center,
                ),
              ),
            );
          }

          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(
              child: CircularProgressIndicator(),
            );
          }

          final items = snapshot.data?.docs.map((document) {
            final data = document.data();
            return MaintenanceModel.fromMap({
              ...data,
              'id': data['id'] ?? document.id,
            });
          }).toList() ??
              <MaintenanceModel>[];

          final filtered = _filter == 'All'
              ? items
              : items.where((item) => item.status == _filter).toList();

          final overdueCount =
              items.where((item) => item.status == 'Overdue').length;

          final dueSoonCount =
              items.where((item) => item.status == 'Due Soon').length;

          return RefreshIndicator(
            onRefresh: () async {
              await Future<void>.delayed(
                const Duration(milliseconds: 300),
              );
            },
            child: ListView(
              physics: const AlwaysScrollableScrollPhysics(),
              padding: const EdgeInsets.fromLTRB(17, 17, 17, 100),
              children: [
                Container(
                  padding: const EdgeInsets.all(20),
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      colors: [
                        Theme.of(context).colorScheme.primary,
                        Theme.of(context).colorScheme.secondary,
                      ],
                    ),
                    borderRadius: BorderRadius.circular(27),
                  ),
                  child: Row(
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'Vehicle Care',
                              style: Theme.of(context)
                                  .textTheme
                                  .headlineSmall
                                  ?.copyWith(
                                color: Theme.of(context)
                                    .colorScheme
                                    .onPrimary,
                                fontWeight: FontWeight.w900,
                              ),
                            ),
                            const SizedBox(height: 8),
                            Text(
                              '${items.length} reminders • '
                                  '$dueSoonCount due soon • '
                                  '$overdueCount overdue',
                              style: TextStyle(
                                color: Theme.of(context)
                                    .colorScheme
                                    .onPrimary,
                              ),
                            ),
                          ],
                        ),
                      ),
                      Icon(
                        Icons.car_repair_rounded,
                        size: 48,
                        color: Theme.of(context)
                            .colorScheme
                            .onPrimary,
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 18),

                SizedBox(
                  height: 42,
                  child: ListView.separated(
                    scrollDirection: Axis.horizontal,
                    itemCount: _filters.length,
                    separatorBuilder: (_, _) =>
                    const SizedBox(width: 8),
                    itemBuilder: (context, index) {
                      final filter = _filters[index];
                      return FilterChip(
                        selected: filter == _filter,
                        label: Text(filter),
                        onSelected: (_) {
                          setState(() {
                            _filter = filter;
                          });
                        },
                      );
                    },
                  ),
                ),

                const SizedBox(height: 20),

                if (items.isEmpty)
                  Container(
                    padding: const EdgeInsets.all(30),
                    child: Column(
                      children: [
                        const Icon(
                          Icons.build_circle_outlined,
                          size: 70,
                        ),
                        const SizedBox(height: 14),
                        const Text(
                          'No maintenance reminders yet',
                          style: TextStyle(
                            fontSize: 18,
                            fontWeight: FontWeight.w900,
                          ),
                        ),
                        const SizedBox(height: 8),
                        const Text(
                          'Add your first reminder to track service due dates and kilometres.',
                          textAlign: TextAlign.center,
                        ),
                        const SizedBox(height: 18),
                        FilledButton.icon(
                          onPressed: _openAdd,
                          icon: const Icon(Icons.add_rounded),
                          label: const Text('Add Reminder'),
                        ),
                      ],
                    ),
                  )
                else if (filtered.isEmpty)
                  const Padding(
                    padding: EdgeInsets.all(30),
                    child: Center(
                      child: Text('No reminders match this filter.'),
                    ),
                  )
                else
                  ...filtered.map(_card),
              ],
            ),
          );
        },
      ),
    );
  }
}
