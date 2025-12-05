class ScheduledReminder {
  ScheduledReminder({
    required this.medicationName,
    required this.hour,
    required this.minute,
    required this.isDaily,
    required this.createdAt,
  });

  final String medicationName;
  final int hour; // 0-23
  final int minute; // 0-59
  final bool isDaily;
  final DateTime createdAt;
  DateTime? lastTriggered;

  /// Check if it's time to trigger this reminder
  bool shouldTriggerNow(DateTime now) {
    final currentHour = now.hour;
    final currentMinute = now.minute;

    // Trigger if it's the right hour and minute (within the same minute)
    if (currentHour == hour && currentMinute == minute) {
      if (lastTriggered == null) {
        return true;
      }
      // Check if we've already triggered today (for daily reminders)
      if (isDaily) {
        final lastTriggeredDate = DateTime(
          lastTriggered!.year,
          lastTriggered!.month,
          lastTriggered!.day,
        );
        final today = DateTime(now.year, now.month, now.day);
        return lastTriggeredDate.isBefore(today);
      } else {
        // For one-time reminders, only trigger once - if already triggered, don't trigger again
        return false;
      }
    }
    return false;
  }

  String get timeString {
    final period = hour >= 12 ? 'PM' : 'AM';
    final displayHour = hour > 12 ? hour - 12 : (hour == 0 ? 12 : hour);
    return '$displayHour:${minute.toString().padLeft(2, '0')} $period';
  }
}

