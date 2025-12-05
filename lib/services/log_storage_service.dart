import 'dart:convert';
import 'package:shared_preferences/shared_preferences.dart';
import '../states/med_state.dart';

class LogStorageService {
  static const String _logEntriesKey = 'medication_log_entries';

  /// Save log entries to persistent storage
  static Future<void> saveLogEntries(List<MedLogEntry> entries) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final jsonList = entries.map((entry) => _entryToJson(entry)).toList();
      await prefs.setString(_logEntriesKey, jsonEncode(jsonList));
    } catch (e) {
      print('Error saving log entries: $e');
    }
  }

  /// Load log entries from persistent storage
  static Future<List<MedLogEntry>> loadLogEntries() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final jsonString = prefs.getString(_logEntriesKey);
      if (jsonString == null || jsonString.isEmpty) {
        return [];
      }
      final jsonList = jsonDecode(jsonString) as List;
      return jsonList.map((json) => _entryFromJson(json)).toList();
    } catch (e) {
      print('Error loading log entries: $e');
      return [];
    }
  }

  /// Clear all saved log entries
  static Future<void> clearLogEntries() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.remove(_logEntriesKey);
    } catch (e) {
      print('Error clearing log entries: $e');
    }
  }

  /// Convert MedLogEntry to JSON
  static Map<String, dynamic> _entryToJson(MedLogEntry entry) {
    return {
      'timestamp': entry.timestamp.toIso8601String(),
      'label': entry.label,
      'status': entry.status.toString().split('.').last,
      'method': entry.method,
    };
  }

  /// Convert JSON to MedLogEntry
  static MedLogEntry _entryFromJson(Map<String, dynamic> json) {
    return MedLogEntry(
      timestamp: DateTime.parse(json['timestamp'] as String),
      label: json['label'] as String,
      status: _statusFromString(json['status'] as String),
      method: json['method'] as String,
    );
  }

  /// Convert string to MedStatus enum
  static MedStatus _statusFromString(String status) {
    switch (status) {
      case 'triggered':
        return MedStatus.triggered;
      case 'confirmed':
        return MedStatus.confirmed;
      case 'snoozed':
        return MedStatus.snoozed;
      case 'pending':
        return MedStatus.pending;
      case 'missed':
        return MedStatus.missed;
      case 'potentialMissed':
        return MedStatus.potentialMissed;
      default:
        return MedStatus.triggered;
    }
  }
}

