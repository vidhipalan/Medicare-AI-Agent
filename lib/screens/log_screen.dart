import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../states/med_state.dart';

class LogScreen extends StatelessWidget {
  const LogScreen({super.key});

  String _statusLabel(MedStatus status) {
    switch (status) {
      case MedStatus.triggered:
        return 'Triggered';
      case MedStatus.confirmed:
        return 'Confirmed';
      case MedStatus.snoozed:
        return 'Snoozed';
      case MedStatus.pending:
        return 'Pending / Alert';
      case MedStatus.missed:
        return 'Missed';
      case MedStatus.potentialMissed:
        return 'Potential Missed';
    }
  }

  Color _statusColor(MedStatus status) {
    switch (status) {
      case MedStatus.triggered:
        return Colors.blue;
      case MedStatus.confirmed:
        return Colors.green;
      case MedStatus.snoozed:
        return Colors.orange;
      case MedStatus.pending:
        return Colors.redAccent;
      case MedStatus.missed:
        return Colors.red;
      case MedStatus.potentialMissed:
        return Colors.deepOrange;
    }
  }

  @override
  Widget build(BuildContext context) {
    final medState = Provider.of<MedState>(context);
    final entries = medState.logEntries.reversed.toList();

    return Scaffold(
      appBar: AppBar(
        centerTitle: true,
        title: const Text(
          'Medication Log',
          style: TextStyle(fontSize: 24, fontWeight: FontWeight.bold),
        ),
      ),
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(16.0),
          child: entries.isEmpty
              ? const Center(
                  child: Text(
                    'No entries yet.\nTrigger a reminder first.',
                    textAlign: TextAlign.center,
                    style: TextStyle(fontSize: 22),
                  ),
                )
              : ListView.separated(
                  itemCount: entries.length,
                  separatorBuilder: (_, __) => const SizedBox(height: 12),
                  itemBuilder: (context, index) {
                    final entry = entries[index];
                    final time = TimeOfDay.fromDateTime(entry.timestamp).format(context);
                    final statusLabel = _statusLabel(entry.status);
                    final color = _statusColor(entry.status);

                    return Container(
                      padding: const EdgeInsets.all(16),
                      decoration: BoxDecoration(
                        color: Colors.grey.shade100,
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(color: Colors.grey.shade300, width: 1.5),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              Icon(Icons.circle, size: 18, color: color),
                              const SizedBox(width: 8),
                              Text(
                                '$time — $statusLabel',
                                style: const TextStyle(
                                  fontSize: 20,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 8),
                          Text(
                            entry.label,
                            style: const TextStyle(fontSize: 18),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            'Method: ${entry.method}',
                            style: const TextStyle(fontSize: 16, color: Colors.black54),
                          ),
                        ],
                      ),
                    );
                  },
                ),
        ),
      ),
    );
  }
}


