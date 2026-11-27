import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';

import '../services/maintenance_service.dart';

class MaintenanceHistoryScreen extends StatelessWidget {
  const MaintenanceHistoryScreen({super.key});

  String _date(dynamic value) {
    if (value is! Timestamp) return 'Date unavailable';
    final d = value.toDate();
    final day = d.day.toString().padLeft(2, '0');
    final month = d.month.toString().padLeft(2, '0');
    return '$day/$month/${d.year}';
  }

  double _number(dynamic value) {
    if (value is num) return value.toDouble();
    return double.tryParse(value?.toString() ?? '') ?? 0;
  }

  @override
  Widget build(BuildContext context) {
    final service = MaintenanceService();

    return Scaffold(
      appBar: AppBar(
        title: const Text('Maintenance History'),
      ),
      body: StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
        stream: service.getMaintenanceHistory(),
        builder: (context, snapshot) {
          if (snapshot.hasError) {
            return Center(
              child: Padding(
                padding: const EdgeInsets.all(24),
                child: Text(
                  'Unable to load maintenance history.\n${snapshot.error}',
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

          final records = snapshot.data?.docs ?? [];

          if (records.isEmpty) {
            return const Center(
              child: Padding(
                padding: EdgeInsets.all(28),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(
                      Icons.history_rounded,
                      size: 72,
                    ),
                    SizedBox(height: 14),
                    Text(
                      'No service history yet',
                      style: TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.w900,
                      ),
                    ),
                    SizedBox(height: 7),
                    Text(
                      'Mark a maintenance item as serviced and it will appear here.',
                      textAlign: TextAlign.center,
                    ),
                  ],
                ),
              ),
            );
          }

          return ListView.separated(
            padding: const EdgeInsets.fromLTRB(16, 16, 16, 30),
            itemCount: records.length,
            separatorBuilder: (_, _) => const SizedBox(height: 12),
            itemBuilder: (context, index) {
              final data = records[index].data();
              final type = data['maintenanceType']?.toString() ?? 'Maintenance';
              final vehicle = data['vehicleName']?.toString() ?? 'Vehicle';
              final odo = _number(data['servicedOdometer']);
              final cost = _number(data['serviceCost']);
              final nextOdo = _number(data['nextDueOdometer']);
              final notes = data['notes']?.toString().trim() ?? '';

              return Card(
                child: Padding(
                  padding: const EdgeInsets.all(17),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          const CircleAvatar(
                            child: Icon(Icons.check_rounded),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  type,
                                  style: const TextStyle(
                                    fontWeight: FontWeight.w900,
                                    fontSize: 16,
                                  ),
                                ),
                                Text(vehicle),
                              ],
                            ),
                          ),
                          Text(
                            _date(data['servicedDate']),
                            style: Theme.of(context).textTheme.bodySmall,
                          ),
                        ],
                      ),
                      const SizedBox(height: 14),
                      Wrap(
                        spacing: 10,
                        runSpacing: 8,
                        children: [
                          Chip(
                            avatar: const Icon(Icons.speed_rounded, size: 18),
                            label: Text('${odo.toStringAsFixed(0)} km'),
                          ),
                          if (cost > 0)
                            Chip(
                              avatar: const Icon(
                                Icons.currency_rupee_rounded,
                                size: 18,
                              ),
                              label: Text('₹${cost.toStringAsFixed(0)}'),
                            ),
                          if (nextOdo > 0)
                            Chip(
                              avatar: const Icon(Icons.flag_rounded, size: 18),
                              label: Text(
                                'Next ${nextOdo.toStringAsFixed(0)} km',
                              ),
                            ),
                        ],
                      ),
                      if (notes.isNotEmpty) ...[
                        const SizedBox(height: 10),
                        Text(notes),
                      ],
                    ],
                  ),
                ),
              );
            },
          );
        },
      ),
    );
  }
}
