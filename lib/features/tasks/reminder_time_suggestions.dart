import 'package:flutter/material.dart';
import '../../data/models/task_item.dart';

class ReminderTimeSuggestions {
  /// Computes the reminder anchor for [dueDate].
  ///
  /// If the user set an explicit task time (non-midnight), we use it directly.
  /// Otherwise we fall back to 9:00 AM so reminders never land at midnight.
  static DateTime _anchor(DateTime dueDate) {
    final hasTime = dueDate.hour != 0 || dueDate.minute != 0;
    return hasTime
        ? dueDate
        : DateTime(dueDate.year, dueDate.month, dueDate.day, 9, 0);
  }

  /// Get smart reminder times based on task type, priority, and due date.
  /// All times are relative to the task's anchor (actual time if set, 9 AM otherwise).
  static List<DateTime> getSuggestedReminders({
    required TaskType taskType,
    required TaskPriority priority,
    required DateTime dueDate,
  }) {
    final reminders = <DateTime>[];
    final now = DateTime.now();

    if (dueDate.isBefore(now)) return reminders;

    final anchor = _anchor(dueDate);

    switch (taskType) {
      case TaskType.birthday:
        _addIfFuture(reminders, now, anchor.subtract(const Duration(days: 7)));
        _addIfFuture(reminders, now, anchor.subtract(const Duration(days: 3)));
        _addIfFuture(reminders, now, anchor.subtract(const Duration(days: 1)));
        _addIfFuture(reminders, now, anchor); // morning of birthday
        break;

      case TaskType.appointment:
        _addIfFuture(reminders, now, anchor.subtract(const Duration(days: 1)));
        _addIfFuture(reminders, now, anchor.subtract(const Duration(hours: 3)));
        _addIfFuture(reminders, now, anchor.subtract(const Duration(hours: 1)));
        break;

      case TaskType.health:
        _addIfFuture(reminders, now, anchor.subtract(const Duration(days: 1)));
        _addIfFuture(reminders, now, anchor.subtract(const Duration(hours: 3)));
        _addIfFuture(reminders, now, anchor.subtract(const Duration(hours: 1)));
        break;

      case TaskType.financial:
        _addIfFuture(reminders, now, anchor.subtract(const Duration(days: 3)));
        _addIfFuture(reminders, now, anchor.subtract(const Duration(days: 1)));
        _addIfFuture(reminders, now, anchor);
        break;

      case TaskType.shopping:
        _addIfFuture(reminders, now, anchor.subtract(const Duration(days: 1)));
        _addIfFuture(reminders, now, anchor);
        break;

      case TaskType.work:
        if (priority == TaskPriority.urgent) {
          _addIfFuture(reminders, now, anchor.subtract(const Duration(hours: 6)));
          _addIfFuture(reminders, now, anchor.subtract(const Duration(hours: 3)));
          _addIfFuture(reminders, now, anchor.subtract(const Duration(hours: 1)));
        } else if (priority == TaskPriority.high) {
          _addIfFuture(reminders, now, anchor.subtract(const Duration(days: 1)));
          _addIfFuture(reminders, now, anchor.subtract(const Duration(hours: 6)));
        } else {
          _addIfFuture(reminders, now, anchor.subtract(const Duration(days: 1)));
          _addIfFuture(reminders, now, anchor);
        }
        break;

      case TaskType.personal:
      case TaskType.custom:
        if (priority == TaskPriority.urgent) {
          _addIfFuture(reminders, now, anchor.subtract(const Duration(hours: 3)));
          _addIfFuture(reminders, now, anchor.subtract(const Duration(hours: 1)));
          _addIfFuture(reminders, now, anchor);
        } else if (priority == TaskPriority.high) {
          _addIfFuture(reminders, now, anchor.subtract(const Duration(days: 1)));
          _addIfFuture(reminders, now, anchor);
        } else {
          _addIfFuture(reminders, now, anchor.subtract(const Duration(days: 1)));
          _addIfFuture(reminders, now, anchor);
        }
        break;
    }

    return reminders;
  }

  static void _addIfFuture(
    List<DateTime> reminders,
    DateTime now,
    DateTime reminder,
  ) {
    if (reminder.isAfter(now)) reminders.add(reminder);
  }

  /// Human-readable label for a reminder chip ("2 hours before", "3 days before", etc.)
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

  /// Quick-add chips shown in the reminder section.
  /// All times are relative to the task's anchor (actual time if set, 9 AM otherwise).
  static List<ReminderQuickAdd> getQuickAddOptions(DateTime dueDate) {
    final now = DateTime.now();
    final options = <ReminderQuickAdd>[];
    final anchor = _anchor(dueDate);

    // 1 week before — same time, 7 days earlier
    final oneWeekBefore = anchor.subtract(const Duration(days: 7));
    if (oneWeekBefore.isAfter(now)) {
      options.add(ReminderQuickAdd(
        label: '1 week before',
        icon: Icons.calendar_view_week,
        time: oneWeekBefore,
      ));
    }

    // 3 days before — same time, 3 days earlier
    final threeDaysBefore = anchor.subtract(const Duration(days: 3));
    if (threeDaysBefore.isAfter(now)) {
      options.add(ReminderQuickAdd(
        label: '3 days before',
        icon: Icons.calendar_today,
        time: threeDaysBefore,
      ));
    }

    // 1 day before — same time, 1 day earlier
    final oneDayBefore = anchor.subtract(const Duration(days: 1));
    if (oneDayBefore.isAfter(now)) {
      options.add(ReminderQuickAdd(
        label: '1 day before',
        icon: Icons.today,
        time: oneDayBefore,
      ));
    }

    // 1 hour before — same day, 1 hour earlier
    final oneHourBefore = anchor.subtract(const Duration(hours: 1));
    if (oneHourBefore.isAfter(now)) {
      options.add(ReminderQuickAdd(
        label: '1 hour before',
        icon: Icons.access_time,
        time: oneHourBefore,
      ));
    }

    // On due date — at the anchor time
    if (anchor.isAfter(now)) {
      options.add(ReminderQuickAdd(
        label: 'On due date',
        icon: Icons.alarm,
        time: anchor,
      ));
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
