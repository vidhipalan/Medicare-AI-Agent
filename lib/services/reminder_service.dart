import 'dart:async';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../models/scheduled_reminder.dart';
import '../screens/reminder_screen.dart';
import '../services/tts_service.dart';
import '../states/med_state.dart';

class ReminderService {
  Timer? _scheduledReminderTimer;
  Timer? _checkScheduledRemindersTimer;
  GlobalKey<NavigatorState>? _navigatorKey;

  /// Set the navigator key (called from main.dart)
  void setNavigatorKey(GlobalKey<NavigatorState> key) {
    _navigatorKey = key;
    _startCheckingScheduledReminders();
  }

  /// Start periodic check for scheduled reminders
  /// For demo: checks every 10 seconds. In production, would check every minute
  void _startCheckingScheduledReminders() {
    _checkScheduledRemindersTimer?.cancel();
    _checkScheduledRemindersTimer = Timer.periodic(
      const Duration(seconds: 10), // Demo: check every 10 seconds
      (_) => _checkAndTriggerScheduledReminders(),
    );
  }

  /// Check if any scheduled reminders should be triggered now
  void _checkAndTriggerScheduledReminders() {
    final ctx = _navigatorKey?.currentContext;
    if (ctx == null) return;

    try {
      final medState = Provider.of<MedState>(ctx, listen: false);
      final now = DateTime.now();

      for (final reminder in medState.scheduledReminders) {
        if (reminder.shouldTriggerNow(now)) {
          reminder.lastTriggered = now;
          triggerReminderForMedication(ctx, reminder.medicationName, reminder);
        }
      }
    } catch (e) {
      print('Error checking scheduled reminders: $e');
    }
  }

  /// Schedule a reminder that will automatically trigger after [seconds] delay
  /// This is for demo purposes - in production this would use real scheduling
  void scheduleReminder(BuildContext? context, {required int seconds}) {
    _scheduledReminderTimer?.cancel();

    if (seconds == 0) {
      // Trigger immediately
      triggerReminder(context);
      return;
    }

    _scheduledReminderTimer = Timer(Duration(seconds: seconds), () {
      // Get context from navigator key
      final ctx = context ?? _navigatorKey?.currentContext;
      if (ctx != null) {
        triggerReminder(ctx);
      }
    });
  }

  /// Trigger a reminder immediately - navigates to reminder screen and speaks
  void triggerReminder(BuildContext? context) {
    triggerReminderForMedication(context, 'Blood Pressure Pill');
  }

  /// Trigger a reminder for a specific medication
  void triggerReminderForMedication(BuildContext? context, String medicationName, [ScheduledReminder? scheduledReminder]) {
    final ctx = context ?? _navigatorKey?.currentContext;
    if (ctx == null) return;

    try {
      final medState = Provider.of<MedState>(ctx, listen: false);
      final tts = Provider.of<TtsService>(ctx, listen: false);

      // Trigger new reminder in state, passing the scheduled reminder if available
      medState.triggerNewReminder(
        method: 'Scheduled reminder: $medicationName',
        scheduledReminder: scheduledReminder,
      );

      // Speak the reminder
      tts.speak("It's time to take your medicine.");

      // Navigate to reminder screen
      Navigator.of(ctx).push(
        MaterialPageRoute(
          builder: (_) => const ReminderScreen(),
        ),
      );
    } catch (e) {
      // Context might be invalid, ignore
      print('Error triggering reminder: $e');
    }
  }

  /// Schedule a reminder at a specific time (daily or one-time)
  void scheduleDailyReminder(BuildContext? context, ScheduledReminder reminder) {
    final ctx = context ?? _navigatorKey?.currentContext;
    if (ctx == null) return;

    try {
      final medState = Provider.of<MedState>(ctx, listen: false);
      medState.addScheduledReminder(reminder);

      final tts = Provider.of<TtsService>(ctx, listen: false);
      // Just say the time, don't mention daily/one-time unless explicitly daily
      tts.speak(
        'I will remind you at ${reminder.timeString}.',
      );
    } catch (e) {
      print('Error scheduling reminder: $e');
    }
  }

  /// Cancel any scheduled reminders
  void cancelScheduledReminder() {
    _scheduledReminderTimer?.cancel();
    _scheduledReminderTimer = null;
  }

  void dispose() {
    _scheduledReminderTimer?.cancel();
    _checkScheduledRemindersTimer?.cancel();
  }
}

