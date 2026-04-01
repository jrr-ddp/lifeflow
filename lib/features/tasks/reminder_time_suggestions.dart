import 'package:flutter/material.dart';
import '../../data/models/task_item.dart';

class ReminderTimeSuggestions {
  /// Get smart reminder times based on task type, priority, and due date
  static List<DateTime> getSuggestedReminders({
    required TaskType taskType,
    required TaskPriority priority,
    required DateTime dueDate,
  }) {
    final reminders = <DateTime>[];
    final now = DateTime.now();

    // Don't suggest reminders in the past
    if (dueDate.isBefore(now)) {
      return reminders;
    }

    switch (taskType) {
      case TaskType.birthday:
        // Birthday: 1 week before, 3 days before, 1 day before, morning of
        _addIfFuture(
          reminders,
          now,
          dueDate
              .subtract(const Duration(days: 7))
              .copyWith(hour: 9, minute: 0),
        );
        _addIfFuture(
          reminders,
          now,
          dueDate
              .subtract(const Duration(days: 3))
              .copyWith(hour: 9, minute: 0),
        );
        _addIfFuture(
          reminders,
          now,
          dueDate
              .subtract(const Duration(days: 1))
              .copyWith(hour: 9, minute: 0),
        );
        _addIfFuture(
          reminders,
          now,
          dueDate.copyWith(hour: 7, minute: 0),
        ); // Morning of
        break;

      case TaskType.appointment:
        // Appointment: 1 day before, 3 hours before, 1 hour before
        _addIfFuture(
          reminders,
          now,
          dueDate
              .subtract(const Duration(days: 1))
              .copyWith(hour: 18, minute: 0),
        );
        _addIfFuture(
          reminders,
          now,
          dueDate.subtract(const Duration(hours: 3)),
        );
        _addIfFuture(
          reminders,
          now,
          dueDate.subtract(const Duration(hours: 1)),
        );
        break;

      case TaskType.health:
        // Health: 1 day before (evening), 3 hours before, 1 hour before
        _addIfFuture(
          reminders,
          now,
          dueDate
              .subtract(const Duration(days: 1))
              .copyWith(hour: 20, minute: 0),
        );
        _addIfFuture(
          reminders,
          now,
          dueDate.subtract(const Duration(hours: 3)),
        );
        _addIfFuture(
          reminders,
          now,
          dueDate.subtract(const Duration(hours: 1)),
        );
        break;

      case TaskType.financial:
        // Financial: 3 days before, 1 day before, morning of
        _addIfFuture(
          reminders,
          now,
          dueDate
              .subtract(const Duration(days: 3))
              .copyWith(hour: 10, minute: 0),
        );
        _addIfFuture(
          reminders,
          now,
          dueDate
              .subtract(const Duration(days: 1))
              .copyWith(hour: 10, minute: 0),
        );
        _addIfFuture(reminders, now, dueDate.copyWith(hour: 9, minute: 0));
        break;

      case TaskType.shopping:
        // Shopping: 1 day before (evening), morning of
        _addIfFuture(
          reminders,
          now,
          dueDate
              .subtract(const Duration(days: 1))
              .copyWith(hour: 18, minute: 0),
        );
        _addIfFuture(reminders, now, dueDate.copyWith(hour: 9, minute: 0));
        break;

      case TaskType.work:
        // Work: Based on priority
        if (priority == TaskPriority.urgent) {
          // Urgent work: 6 hours before, 3 hours before, 1 hour before
          _addIfFuture(
            reminders,
            now,
            dueDate.subtract(const Duration(hours: 6)),
          );
          _addIfFuture(
            reminders,
            now,
            dueDate.subtract(const Duration(hours: 3)),
          );
          _addIfFuture(
            reminders,
            now,
            dueDate.subtract(const Duration(hours: 1)),
          );
        } else if (priority == TaskPriority.high) {
          // High priority work: 1 day before, 6 hours before
          _addIfFuture(
            reminders,
            now,
            dueDate
                .subtract(const Duration(days: 1))
                .copyWith(hour: 16, minute: 0),
          );
          _addIfFuture(
            reminders,
            now,
            dueDate.subtract(const Duration(hours: 6)),
          );
        } else {
          // Normal work: 1 day before, at due time
          _addIfFuture(
            reminders,
            now,
            dueDate
                .subtract(const Duration(days: 1))
                .copyWith(hour: 16, minute: 0),
          );
          _addIfFuture(reminders, now, dueDate);
        }
        break;

      case TaskType.personal:
      case TaskType.custom:
      default:
        // Personal/Custom: Based on priority
        if (priority == TaskPriority.urgent) {
          _addIfFuture(
            reminders,
            now,
            dueDate.subtract(const Duration(hours: 3)),
          );
          _addIfFuture(
            reminders,
            now,
            dueDate.subtract(const Duration(hours: 1)),
          );
          _addIfFuture(reminders, now, dueDate);
        } else if (priority == TaskPriority.high) {
          _addIfFuture(
            reminders,
            now,
            dueDate
                .subtract(const Duration(days: 1))
                .copyWith(hour: 18, minute: 0),
          );
          _addIfFuture(reminders, now, dueDate);
        } else {
          _addIfFuture(
            reminders,
            now,
            dueDate
                .subtract(const Duration(days: 1))
                .copyWith(hour: 18, minute: 0),
          );
          _addIfFuture(reminders, now, dueDate);
        }
        break;
    }

    return reminders;
  }

  /// Add reminder only if it's in the future
  static void _addIfFuture(
    List<DateTime> reminders,
    DateTime now,
    DateTime reminder,
  ) {
    if (reminder.isAfter(now)) {
      reminders.add(reminder);
    }
  }

  /// Get human-readable description for a reminder time
  static String getReminderDescription(DateTime reminder, DateTime dueDate) {
    final diff = dueDate.difference(reminder);

    if (diff.inMinutes < 60) {
      return '${diff.inMinutes} min before';
    } else if (diff.inHours < 24) {
      return '${diff.inHours} hour${diff.inHours > 1 ? 's' : ''} before';
    } else {
      final days = diff.inDays;
      return '$days day${days > 1 ? 's' : ''} before';
    }
  }

  /// Get quick-add reminder buttons
  static List<ReminderQuickAdd> getQuickAddOptions(DateTime dueDate) {
    final now = DateTime.now();
    final options = <ReminderQuickAdd>[];

    // 1 week before
    final oneWeekBefore = dueDate
        .subtract(const Duration(days: 7))
        .copyWith(hour: 9, minute: 0);
    if (oneWeekBefore.isAfter(now)) {
      options.add(
        ReminderQuickAdd(
          label: '1 week before',
          icon: Icons.calendar_view_week,
          time: oneWeekBefore,
        ),
      );
    }

    // 3 days before
    final threeDaysBefore = dueDate
        .subtract(const Duration(days: 3))
        .copyWith(hour: 9, minute: 0);
    if (threeDaysBefore.isAfter(now)) {
      options.add(
        ReminderQuickAdd(
          label: '3 days before',
          icon: Icons.calendar_today,
          time: threeDaysBefore,
        ),
      );
    }

    // 1 day before
    final oneDayBefore = dueDate
        .subtract(const Duration(days: 1))
        .copyWith(hour: 18, minute: 0);
    if (oneDayBefore.isAfter(now)) {
      options.add(
        ReminderQuickAdd(
          label: '1 day before',
          icon: Icons.today,
          time: oneDayBefore,
        ),
      );
    }

    // 1 hour before
    final oneHourBefore = dueDate.subtract(const Duration(hours: 1));
    if (oneHourBefore.isAfter(now)) {
      options.add(
        ReminderQuickAdd(
          label: '1 hour before',
          icon: Icons.access_time,
          time: oneHourBefore,
        ),
      );
    }

    // On due date
    if (dueDate.isAfter(now)) {
      options.add(
        ReminderQuickAdd(
          label: 'On due date',
          icon: Icons.alarm,
          time: dueDate,
        ),
      );
    }

    return options;
  }
}

class ReminderQuickAdd {
  final String label;
  final IconData icon;
  final DateTime time;

  ReminderQuickAdd({
    required this.label,
    required this.icon,
    required this.time,
  });
}

extension DateTimeCopy on DateTime {
  DateTime copyWith({
    int? year,
    int? month,
    int? day,
    int? hour,
    int? minute,
    int? second,
  }) {
    return DateTime(
      year ?? this.year,
      month ?? this.month,
      day ?? this.day,
      hour ?? this.hour,
      minute ?? this.minute,
      second ?? this.second,
    );
  }
}
