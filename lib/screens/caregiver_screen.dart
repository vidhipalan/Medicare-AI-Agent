import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../states/med_state.dart';
import '../screens/log_screen.dart';

class CaregiverScreen extends StatelessWidget {
  const CaregiverScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final medState = Provider.of<MedState>(context);

    return Scaffold(
      appBar: AppBar(
        centerTitle: true,
        title: const Text(
          'Caregiver Dashboard',
          style: TextStyle(fontSize: 24, fontWeight: FontWeight.bold),
        ),
        actions: [
          IconButton(
            icon: const Icon(Icons.logout),
            onPressed: () {
              Navigator.of(context).pop();
            },
            tooltip: 'Logout',
          ),
        ],
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          child: Padding(
            padding: const EdgeInsets.all(24.0),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                // Welcome message
                Container(
                  padding: const EdgeInsets.all(20),
                  decoration: BoxDecoration(
                    color: Colors.blue.shade50,
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: Colors.blue, width: 2),
                  ),
                  child: Column(
                    children: [
                      const Icon(
                        Icons.medical_services,
                        size: 48,
                        color: Colors.blue,
                      ),
                      const SizedBox(height: 12),
                      const Text(
                        'Caregiver View',
                        style: TextStyle(
                          fontSize: 24,
                          fontWeight: FontWeight.bold,
                          color: Colors.blue,
                        ),
                      ),
                      const SizedBox(height: 8),
                      Text(
                        'View all medication logs and patient activity',
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          fontSize: 18,
                          color: Colors.blue.shade900,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 24),
                // Statistics summary
                Row(
                  children: [
                    Expanded(
                      child: _StatCard(
                        title: 'Total Logs',
                        value: medState.logEntries.length.toString(),
                        icon: Icons.list_alt,
                        color: Colors.blue,
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: _StatCard(
                        title: 'Confirmed',
                        value: medState.logEntries
                            .where((e) => e.status == MedStatus.confirmed)
                            .length
                            .toString(),
                        icon: Icons.check_circle,
                        color: Colors.green,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                Row(
                  children: [
                    Expanded(
                      child: _StatCard(
                        title: 'Pending',
                        value: medState.logEntries
                            .where((e) => e.status == MedStatus.pending ||
                                e.status == MedStatus.potentialMissed)
                            .length
                            .toString(),
                        icon: Icons.warning,
                        color: Colors.orange,
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: _StatCard(
                        title: 'Scheduled',
                        value: medState.scheduledReminders.length.toString(),
                        icon: Icons.schedule,
                        color: Colors.purple,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 24),
                // View all logs button
                ElevatedButton.icon(
                  onPressed: () {
                    Navigator.of(context).push(
                      MaterialPageRoute(
                        builder: (_) => const LogScreen(),
                      ),
                    );
                  },
                  icon: const Icon(Icons.visibility, size: 28),
                  label: const Text(
                    'View All Logs',
                    style: TextStyle(fontSize: 20),
                  ),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: Colors.blue,
                    foregroundColor: Colors.white,
                    padding: const EdgeInsets.symmetric(vertical: 16),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                  ),
                ),
                const SizedBox(height: 24),
                // Recent activity section
                const Text(
                  'Recent Activity',
                  style: TextStyle(
                    fontSize: 22,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(height: 12),
                if (medState.logEntries.isEmpty)
                  const Padding(
                    padding: EdgeInsets.all(32.0),
                    child: Text(
                      'No activity logs yet.',
                      textAlign: TextAlign.center,
                      style: TextStyle(fontSize: 18, color: Colors.grey),
                    ),
                  )
                else
                  ...medState.logEntries.reversed.take(10).map((entry) => Card(
                        margin: const EdgeInsets.only(bottom: 8),
                        child: ListTile(
                          leading: Icon(
                            _getStatusIcon(entry.status),
                            color: _getStatusColor(entry.status),
                            size: 28,
                          ),
                          title: Text(
                            entry.label,
                            style: const TextStyle(
                              fontSize: 18,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                          subtitle: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              const SizedBox(height: 4),
                              Text(
                                _formatTime(entry.timestamp),
                                style: const TextStyle(fontSize: 16),
                              ),
                              Text(
                                entry.method,
                                style: TextStyle(
                                  fontSize: 14,
                                  color: Colors.grey.shade600,
                                ),
                              ),
                            ],
                          ),
                          trailing: Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 12,
                              vertical: 6,
                            ),
                            decoration: BoxDecoration(
                              color: _getStatusColor(entry.status)
                                  .withOpacity(0.1),
                              borderRadius: BorderRadius.circular(12),
                            ),
                            child: Text(
                              _getStatusLabel(entry.status),
                              style: TextStyle(
                                fontSize: 14,
                                fontWeight: FontWeight.w600,
                                color: _getStatusColor(entry.status),
                              ),
                            ),
                          ),
                        ),
                      )),
              ],
            ),
          ),
        ),
      ),
    );
  }

  IconData _getStatusIcon(MedStatus status) {
    switch (status) {
      case MedStatus.confirmed:
        return Icons.check_circle;
      case MedStatus.snoozed:
        return Icons.snooze;
      case MedStatus.pending:
        return Icons.pending;
      case MedStatus.potentialMissed:
        return Icons.warning;
      case MedStatus.missed:
        return Icons.error;
      case MedStatus.triggered:
        return Icons.notifications_active;
    }
  }

  Color _getStatusColor(MedStatus status) {
    switch (status) {
      case MedStatus.confirmed:
        return Colors.green;
      case MedStatus.snoozed:
        return Colors.blue;
      case MedStatus.pending:
        return Colors.orange;
      case MedStatus.potentialMissed:
        return Colors.red;
      case MedStatus.missed:
        return Colors.red.shade900;
      case MedStatus.triggered:
        return Colors.blue.shade700;
    }
  }

  String _getStatusLabel(MedStatus status) {
    switch (status) {
      case MedStatus.confirmed:
        return 'Confirmed';
      case MedStatus.snoozed:
        return 'Snoozed';
      case MedStatus.pending:
        return 'Pending';
      case MedStatus.potentialMissed:
        return 'Potential Missed';
      case MedStatus.missed:
        return 'Missed';
      case MedStatus.triggered:
        return 'Triggered';
    }
  }

  String _formatTime(DateTime timestamp) {
    final hour = timestamp.hour > 12 ? timestamp.hour - 12 : timestamp.hour;
    final minute = timestamp.minute.toString().padLeft(2, '0');
    final period = timestamp.hour >= 12 ? 'PM' : 'AM';
    final month = timestamp.month;
    final day = timestamp.day;
    return '$month/$day ${hour == 0 ? 12 : hour}:$minute $period';
  }
}

class _StatCard extends StatelessWidget {
  final String title;
  final String value;
  final IconData icon;
  final Color color;

  const _StatCard({
    required this.title,
    required this.value,
    required this.icon,
    required this.color,
  });

  @override
  Widget build(BuildContext context) {
    return Card(
      elevation: 2,
      child: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          children: [
            Icon(icon, size: 32, color: color),
            const SizedBox(height: 8),
            Text(
              value,
              style: TextStyle(
                fontSize: 28,
                fontWeight: FontWeight.bold,
                color: color,
              ),
            ),
            const SizedBox(height: 4),
            Text(
              title,
              style: const TextStyle(
                fontSize: 14,
                color: Colors.grey,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

