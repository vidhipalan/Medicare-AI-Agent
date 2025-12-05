import 'package:flutter/foundation.dart';

import '../models/scheduled_reminder.dart';
import '../services/log_storage_service.dart';

enum MedStatus {
  triggered,
  confirmed,
  snoozed,
  pending,
  missed,
  potentialMissed,
}

class MedLogEntry {
  MedLogEntry({
    required this.timestamp,
    required this.label,
    required this.status,
    required this.method,
  });

  final DateTime timestamp;
  final String label;
  final MedStatus status;
  final String method; // e.g. "Button tap (simulated voice)"
}

class MedState extends ChangeNotifier {
  /// Simple single-medication demo
  static const String medicationName = 'Blood Pressure Pill';

  int _currentDoseId = 0;
  bool _currentDoseConfirmed = false;
  DateTime? _currentDoseConfirmedTime;
  int _snoozeCount = 0;
  bool _caregiverAlertLoggedForCurrentDose = false;
  ScheduledReminder? _currentScheduledReminder; // Track which scheduled reminder triggered this dose

  List<MedLogEntry> _logEntries = [];
  final List<ScheduledReminder> _scheduledReminders = [];

  int get currentDoseId => _currentDoseId;
  bool get currentDoseConfirmed => _currentDoseConfirmed;
  DateTime? get currentDoseConfirmedTime => _currentDoseConfirmedTime;
  int get snoozeCount => _snoozeCount;
  List<MedLogEntry> get logEntries => List.unmodifiable(_logEntries);
  List<ScheduledReminder> get scheduledReminders => List.unmodifiable(_scheduledReminders);

  /// Initialize and load saved logs
  Future<void> initialize() async {
    _logEntries = await LogStorageService.loadLogEntries();
    notifyListeners();
  }

  /// Save logs to persistent storage
  Future<void> _saveLogs() async {
    await LogStorageService.saveLogEntries(_logEntries);
  }

  void addScheduledReminder(ScheduledReminder reminder) {
    _scheduledReminders.add(reminder);
    notifyListeners();
  }

  void removeScheduledReminder(ScheduledReminder reminder) {
    // Find and remove by comparing properties since object references may differ
    _scheduledReminders.removeWhere((r) => 
      r.medicationName == reminder.medicationName &&
      r.hour == reminder.hour &&
      r.minute == reminder.minute &&
      r.isDaily == reminder.isDaily
    );
    notifyListeners();
  }

  void triggerNewReminder({String method = 'Button tap (demo)', ScheduledReminder? scheduledReminder}) {
    _currentDoseId++;
    _currentDoseConfirmed = false;
    _currentDoseConfirmedTime = null;
    _snoozeCount = 0;
    _caregiverAlertLoggedForCurrentDose = false;
    _currentScheduledReminder = scheduledReminder; // Store which scheduled reminder triggered this

    _logEntries.add(
      MedLogEntry(
        timestamp: DateTime.now(),
        label: '$medicationName — Reminder triggered',
        status: MedStatus.triggered,
        method: method,
      ),
    );
    _saveLogs();
    notifyListeners();
  }

  bool hasConfirmedCurrentDose() => _currentDoseConfirmed;

  void confirmCurrentDose({String method = 'Button tap'}) {
    final now = DateTime.now();
    _currentDoseConfirmed = true;
    _currentDoseConfirmedTime = now;

    _logEntries.add(
      MedLogEntry(
        timestamp: now,
        label: '$medicationName — Confirmed',
        status: MedStatus.confirmed,
        method: method,
      ),
    );
    
    // If this was triggered by a scheduled reminder, remove it if it's one-time
    // (keep daily reminders so they can repeat)
    if (_currentScheduledReminder != null && !_currentScheduledReminder!.isDaily) {
      removeScheduledReminder(_currentScheduledReminder!);
      _currentScheduledReminder = null;
    }
    
    _saveLogs();
    notifyListeners();
  }

  /// Returns true if caregiver alert was triggered
  bool markPending({String method = 'Button tap'}) {
    _logEntries.add(
      MedLogEntry(
        timestamp: DateTime.now(),
        label: '$medicationName — Not yet (still pending)',
        status: MedStatus.pending,
        method: method,
      ),
    );
    _snoozeCount++;
    final caregiverAlerted = _maybeLogCaregiverSimulation();
    _saveLogs();
    notifyListeners();
    return caregiverAlerted;
  }

  /// Returns true if caregiver alert was triggered
  bool snooze({String method = 'Button tap'}) {
    _snoozeCount++;
    _logEntries.add(
      MedLogEntry(
        timestamp: DateTime.now(),
        label: '$medicationName — Snoozed',
        status: MedStatus.snoozed,
        method: method,
      ),
    );
    final caregiverAlerted = _maybeLogCaregiverSimulation();
    _saveLogs();
    notifyListeners();
    return caregiverAlerted;
  }

  /// Returns true if caregiver alert was logged
  bool _maybeLogCaregiverSimulation() {
    if (_snoozeCount >= 2 && !_caregiverAlertLoggedForCurrentDose && !_currentDoseConfirmed) {
      _caregiverAlertLoggedForCurrentDose = true;
      
      // Mark as Potential Missed
      _logEntries.add(
        MedLogEntry(
          timestamp: DateTime.now(),
          label: '$medicationName — Potential Missed',
          status: MedStatus.potentialMissed,
          method: 'System rule (2x snooze without confirmation)',
        ),
      );
      
      // Log caregiver simulation
      _logEntries.add(
        MedLogEntry(
          timestamp: DateTime.now(),
          label: '$medicationName — Caregiver would be notified (simulation)',
          status: MedStatus.pending,
          method: 'System rule (2x snooze / pending)',
        ),
      );
      _saveLogs();
      return true;
    }
    return false;
  }
}


