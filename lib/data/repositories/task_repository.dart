import 'package:flutter/foundation.dart';
import 'package:isar_community/isar.dart';
import 'package:uuid/uuid.dart';
import '../local/isar_service.dart';
import '../models/task_item.dart';
import '../../services/notifications/notification_service.dart';

class TaskRepository {
  final _uuid = const Uuid();

  Future<List<TaskItem>> getAll() async {
    final isar = IsarService.db;
    return await isar.taskItems.where().sortByDueDateDesc().findAll();
  }

  Future<List<TaskItem>> getToday() async {
    final isar = IsarService.db;
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final tomorrow = today.add(const Duration(days: 1));

    return await isar.taskItems
        .filter()
        .isCompletedEqualTo(false)
        .dueDateBetween(today, tomorrow)
        .sortByPriority()
        .findAll();
  }

  Future<List<TaskItem>> getUpcoming() async {
    final isar = IsarService.db;
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final tomorrow = today.add(const Duration(days: 1));

    return await isar.taskItems
        .filter()
        .isCompletedEqualTo(false)
        .dueDateIsNotNull()
        .dueDateGreaterThan(tomorrow)
        .sortByDueDateDesc()
        .findAll();
  }

  Future<List<TaskItem>> getOverdue() async {
    final isar = IsarService.db;
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);

    return await isar.taskItems
        .filter()
        .isCompletedEqualTo(false)
        .dueDateIsNotNull()
        .dueDateLessThan(today)
        .sortByDueDateDesc()
        .findAll();
  }

  Future<List<TaskItem>> getPending() async {
    final isar = IsarService.db;
    return await isar.taskItems
        .filter()
        .isCompletedEqualTo(false)
        .sortByDueDateDesc()
        .findAll();
  }

  Future<List<TaskItem>> getCompleted() async {
    final isar = IsarService.db;
    return await isar.taskItems
        .filter()
        .isCompletedEqualTo(true)
        .sortByCompletedAtDesc()
        .findAll();
  }

  Future<TaskItem?> getById(int id) async {
    final isar = IsarService.db;
    return await isar.taskItems.get(id);
  }

  Future<TaskItem> create(TaskItem task, {bool isRestore = false}) async {
    final isar = IsarService.db;
    task.uid = _uuid.v4();
    task.createdAt = DateTime.now();
    task.updatedAt = DateTime.now();

    // Assign a seriesId to recurring tasks that don't yet have one.
    // Child occurrences already carry the parent's seriesId when passed here.
    if (task.isRecurring && task.seriesId == null) {
      task.seriesId = _uuid.v4();
    }

    if (!isRestore) {
      task.isCompleted = false;
      // A series needs a date to know when the next occurrence is due.
      // Restores keep the file's data exactly (dedup compares it as-is).
      if (task.isRecurring && task.dueDate == null) {
        task.dueDate = firstOccurrenceDate(task);
      }
    }

    await isar.writeTxn(() async {
      await isar.taskItems.put(task);
    });

    // Schedule reminder(s) — service filters out any past times internally
    if (task.dueDate != null && !task.isCompleted) {
      await NotificationService.instance.scheduleTaskReminders(task);
    }

    return task;
  }

  Future<TaskItem> update(TaskItem task) async {
    final isar = IsarService.db;
    task.updatedAt = DateTime.now();
    if (task.isRecurring && !task.isCompleted && task.dueDate == null) {
      task.dueDate = firstOccurrenceDate(task);
    }

    await isar.writeTxn(() async {
      await isar.taskItems.put(task);
    });

    // Cancel old then reschedule — service filters out past times internally
    await NotificationService.instance.cancelTaskNotifications(task.id);
    if (task.dueDate != null && !task.isCompleted) {
      await NotificationService.instance.scheduleTaskReminders(task);
    }

    return task;
  }

  Future<void> toggleComplete(int id) async {
    final task = await getById(id);
    if (task == null) return;

    final wasCompleted = task.isCompleted;
    task.isCompleted = !task.isCompleted;
    task.completedAt = task.isCompleted ? DateTime.now() : null;
    if (!task.isCompleted) {
      task
        ..isSkipped = false
        ..skippedThrough = null
        ..skippedCount = null;
    }
    task.updatedAt = DateTime.now();

    final isar = IsarService.db;
    await isar.writeTxn(() async {
      await isar.taskItems.put(task);
    });

    await NotificationService.instance.cancelTaskNotifications(id);

    if (!task.isCompleted && task.dueDate != null) {
      await NotificationService.instance.scheduleTaskReminders(task);
    }

    if (task.isCompleted && task.isRecurring) {
      // Completing: generate the next occurrence
      await _createNextRecurrence(task);
    } else if (wasCompleted && !task.isCompleted && task.isRecurring && task.seriesId != null) {
      // Un-completing (undo): remove the next pending occurrence that was
      // auto-generated when this task was completed, so the series doesn't fork.
      await _deleteNextPendingOccurrence(task.seriesId!, task.dueDate);
    }
  }

  /// Skips this occurrence of a recurring task.
  /// The task is marked complete (leaves active list) with isSkipped=true,
  /// and the next recurrence is generated exactly as if it were completed.
  Future<void> skipTask(int id) async {
    final task = await getById(id);
    if (task == null) return;

    task.isCompleted = true;
    task.isSkipped = true;
    task.completedAt = DateTime.now();
    task.updatedAt = DateTime.now();

    final isar = IsarService.db;
    await isar.writeTxn(() async {
      await isar.taskItems.put(task);
    });

    await NotificationService.instance.cancelTaskNotifications(id);

    // Still generate next occurrence even when skipped
    if (task.isRecurring) {
      await _createNextRecurrence(task);
    }
  }

  /// Marks this occurrence done on an earlier day than its due date allows
  /// for — e.g. a missed class made up on another day. The occurrence keeps
  /// its scheduled due date (the series stays on schedule); [day] is stored
  /// as the completion date. Generates the next occurrence like completing.
  Future<void> completeOn(int id, DateTime day) async {
    final task = await getById(id);
    if (task == null || task.isCompleted) return;

    final now = DateTime.now();
    final completedAt = DateTime(day.year, day.month, day.day, now.hour, now.minute);
    task
      ..isCompleted = true
      ..isSkipped = false
      ..completedAt = completedAt.isAfter(now) ? now : completedAt
      ..updatedAt = now;

    final isar = IsarService.db;
    await isar.writeTxn(() async {
      await isar.taskItems.put(task);
    });
    await NotificationService.instance.cancelTaskNotifications(id);

    if (task.isRecurring) await _createNextRecurrence(task);
  }

  /// Catch up a recurring series that is stuck in the past: this overdue
  /// occurrence is marked skipped, and the next one is created on the first
  /// scheduled date from today on — the missed ones in between are skipped
  /// in one go (only counted, not stored as separate rows). Returns how many
  /// occurrences were skipped in total (0 if nothing was overdue).
  Future<int> catchUpToToday(int id, {DateTime? now}) async {
    final task = await getById(id);
    if (task == null ||
        task.isCompleted ||
        !task.isRecurring ||
        task.dueDate == null) {
      return 0;
    }
    final n = now ?? DateTime.now();
    final today = DateTime(n.year, n.month, n.day);
    if (!task.dueDate!.isBefore(today)) return 0;

    final missed = missedOccurrences(task, today);
    task
      ..isCompleted = true
      ..isSkipped = true
      ..skippedThrough = missed.isEmpty ? null : missed.last
      ..skippedCount = missed.isEmpty ? null : 1 + missed.length
      ..completedAt = n
      ..updatedAt = n;
    final isar = IsarService.db;
    await isar.writeTxn(() async {
      await isar.taskItems.put(task);
    });
    await NotificationService.instance.cancelTaskNotifications(id);

    await _createNextRecurrence(task, notBefore: today);
    return 1 + missed.length;
  }

  /// The scheduled dates after [task]'s due date and before [today] —
  /// the classes skipped together with it by "Catch up to today". Stops at
  /// the series' end date and "repeat N times" limit.
  @visibleForTesting
  static List<DateTime> missedOccurrences(TaskItem task, DateTime today) {
    final result = <DateTime>[];
    var date = task.dueDate!;
    while (true) {
      final next = _nextDueDate(
        date,
        task.recurrenceType,
        task.recurrenceInterval,
        task.recurrenceDays,
      );
      if (next == null || !next.isBefore(today)) break;
      final end = task.recurrenceEndDate;
      if (end != null && next.isAfter(end)) break;
      final max = task.recurrenceMaxOccurrences;
      if (max != null && task.recurrenceCount + 1 + result.length > max) break;
      result.add(next);
      date = next;
    }
    return result;
  }

  /// Moves this occurrence to [newDate] without marking it complete.
  /// The series continues normally once the rescheduled task is done.
  Future<void> rescheduleTask(int id, DateTime newDate) async {
    final task = await getById(id);
    if (task == null) return;

    final oldDue = task.dueDate;
    task.dueDate = newDate;
    task.updatedAt = DateTime.now();

    if (oldDue != null && task.reminderTimes.isNotEmpty) {
      task.reminderTimes = _shiftReminderTimes(
        task.reminderTimes,
        oldDue,
        newDate,
      );
    }

    final isar = IsarService.db;
    await isar.writeTxn(() async {
      await isar.taskItems.put(task);
    });

    await NotificationService.instance.cancelTaskNotifications(id);
    await NotificationService.instance.scheduleTaskReminders(task);
  }

  Future<void> delete(int id) async {
    final isar = IsarService.db;
    await isar.writeTxn(() async {
      await isar.taskItems.delete(id);
    });
    await NotificationService.instance.cancelTaskNotifications(id);
  }

  /// One-time idempotent cleanup that removes duplicate non-completed recurring
  /// task occurrences created by the pre-seriesId bug.
  ///
  /// Two passes:
  ///  1. Tasks WITH seriesId: group by (seriesId, dueDate) — keep oldest id.
  ///  2. Tasks WITHOUT seriesId: group by (title, dueDate) — keep oldest id.
  Future<void> cleanupDuplicateTasks() async {
    final isar = IsarService.db;
    final all = await isar.taskItems.filter().isCompletedEqualTo(false).findAll();
    final recurring = all.where((t) => t.isRecurring).toList();

    final toDelete = <int>{};

    // Pass 1 — tasks that already have a seriesId
    final bySeriesDate = <String, List<TaskItem>>{};
    for (final t in recurring) {
      if (t.seriesId != null && t.dueDate != null) {
        final key = '${t.seriesId}_${t.dueDate!.millisecondsSinceEpoch}';
        bySeriesDate.putIfAbsent(key, () => []).add(t);
      }
    }
    for (final group in bySeriesDate.values) {
      if (group.length <= 1) continue;
      group.sort((a, b) => a.id.compareTo(b.id)); // oldest first
      for (final dup in group.skip(1)) { toDelete.add(dup.id); }
    }

    // Pass 2 — old tasks without seriesId, group by title + recurrence config + dueDate
    // Including recurrenceType and interval prevents deleting unrelated recurring
    // tasks that share a title and due date but have different schedules.
    final byTitleDate = <String, List<TaskItem>>{};
    for (final t in recurring) {
      if (t.seriesId == null && t.dueDate != null) {
        final key =
            '${t.title}_${t.recurrenceType.index}_${t.recurrenceInterval}_${t.dueDate!.millisecondsSinceEpoch}';
        byTitleDate.putIfAbsent(key, () => []).add(t);
      }
    }
    for (final group in byTitleDate.values) {
      if (group.length <= 1) continue;
      group.sort((a, b) => a.id.compareTo(b.id));
      for (final dup in group.skip(1)) { toDelete.add(dup.id); }
    }

    for (final id in toDelete) {
      await delete(id);
    }
  }

  /// Deletes only this occurrence of a recurring task and generates the next
  /// occurrence so the series continues uninterrupted.
  Future<void> deleteThisOnlyRecurring(int id) async {
    final task = await getById(id);
    if (task == null) return;

    // Generate the next occurrence first so the series keeps going
    if (task.isRecurring) {
      await _createNextRecurrence(task);
    }

    await delete(id);
  }

  /// Deletes this occurrence and all non-completed future occurrences in the
  /// same series (identified by seriesId).  Falls back to a simple delete
  /// when seriesId is null (tasks created before series tracking was added).
  Future<void> deleteThisAndFuture(int id) async {
    final task = await getById(id);
    if (task == null) return;

    if (task.isRecurring && task.seriesId != null && task.dueDate != null) {
      final isar = IsarService.db;
      // >= task.dueDate: include this occurrence and everything after it
      final futures = await isar.taskItems
          .filter()
          .seriesIdEqualTo(task.seriesId!)
          .isCompletedEqualTo(false)
          .dueDateGreaterThan(
            task.dueDate!.subtract(const Duration(microseconds: 1)),
          )
          .findAll();

      for (final t in futures) {
        await delete(t.id);
      }
    } else {
      await delete(id);
    }
  }

  /// Updates this task and propagates the same content changes (title,
  /// description, type, priority, recurrence config, etc.) to all non-completed
  /// future occurrences in the same series.  Each future task keeps its own
  /// dueDate and reminderTimes.
  Future<void> updateThisAndFuture(TaskItem task) async {
    await update(task);

    if (!task.isRecurring || task.seriesId == null || task.dueDate == null) return;

    final isar = IsarService.db;
    final futures = await isar.taskItems
        .filter()
        .seriesIdEqualTo(task.seriesId!)
        .isCompletedEqualTo(false)
        .dueDateGreaterThan(task.dueDate!)
        .findAll();

    for (final future in futures) {
      future
        ..title = task.title
        ..description = task.description
        ..priority = task.priority
        ..taskType = task.taskType
        ..isReminderOnly = task.isReminderOnly
        ..notificationIntensity = task.notificationIntensity
        ..isRecurring = task.isRecurring
        ..recurrenceType = task.recurrenceType
        ..recurrenceInterval = task.recurrenceInterval
        ..recurrenceEndDate = task.recurrenceEndDate
        ..recurrenceMaxOccurrences = task.recurrenceMaxOccurrences
        ..recurrenceDays = List.from(task.recurrenceDays)
        ..subTasks = task.subTasks
            .map((s) => SubTask()
              ..uid = _uuid.v4()
              ..title = s.title)
            .toList();
      await update(future);
    }
  }

  // ── Series management (pause / resume / delete-all) ────────────────────────

  /// Pauses or resumes an entire recurring series. While paused, completing
  /// the current occurrence will not generate the next one. Resuming a series
  /// that has no live (non-completed) occurrence left generates one immediately
  /// so the toggle has a visible effect right away.
  Future<void> toggleSeriesPaused(String seriesId, bool paused) async {
    final isar = IsarService.db;
    final rows = await isar.taskItems
        .filter()
        .seriesIdEqualTo(seriesId)
        .isCompletedEqualTo(false)
        .findAll();

    for (final row in rows) {
      row.isSeriesPaused = paused;
      await update(row);
    }

    if (!paused && rows.isEmpty) {
      final lastCompleted = await isar.taskItems
          .filter()
          .seriesIdEqualTo(seriesId)
          .isCompletedEqualTo(true)
          .sortByDueDateDesc()
          .findFirst();
      if (lastCompleted != null) {
        lastCompleted.isSeriesPaused = false;
        await _createNextRecurrence(lastCompleted);
      }
    }
  }

  /// One representative TaskItem per logical recurring series, for management
  /// UIs. Prefers the current live (non-completed) occurrence; falls back to
  /// the most recently due row when the whole series is completed/dead.
  /// Non-recurring tasks are not series and are excluded.
  Future<List<TaskItem>> getSeriesRepresentatives() async {
    final all = await getAll();
    final recurring = all.where((t) => t.isRecurring).toList();

    final bySeries = <String, List<TaskItem>>{};
    for (final t in recurring) {
      final key = t.seriesId ?? 'row_${t.id}';
      bySeries.putIfAbsent(key, () => []).add(t);
    }

    final representatives = <TaskItem>[];
    for (final rows in bySeries.values) {
      final live = rows.where((t) => !t.isCompleted).toList()
        ..sort((a, b) => (a.dueDate ?? DateTime(2100)).compareTo(b.dueDate ?? DateTime(2100)));
      if (live.isNotEmpty) {
        representatives.add(live.first);
      } else {
        rows.sort((a, b) => (b.dueDate ?? DateTime(2000)).compareTo(a.dueDate ?? DateTime(2000)));
        representatives.add(rows.first);
      }
    }
    return representatives;
  }

  /// Deletes every row belonging to [seriesId], including completed history.
  /// Use for "delete this whole recurring task" and for cleaning up dead
  /// duplicate series left behind by the historical backup-restore bug.
  Future<void> deleteEntireSeries(String seriesId) async {
    final isar = IsarService.db;
    final rows = await isar.taskItems.filter().seriesIdEqualTo(seriesId).findAll();
    for (final row in rows) {
      await delete(row.id);
    }
  }

  // ── Recurring helpers ───────────────────────────────────────────────────────

  /// Creates the next occurrence after [completed]. With [notBefore], dates
  /// before it are passed over (catch-up); returns how many were passed.
  Future<int> _createNextRecurrence(
    TaskItem completed, {
    DateTime? notBefore,
  }) async {
    // Paused series: don't generate any further occurrences until resumed.
    if (completed.isSeriesPaused) return 0;

    // Check max-occurrences cap
    if (completed.recurrenceMaxOccurrences != null &&
        completed.recurrenceCount >= completed.recurrenceMaxOccurrences!) {
      return 0;
    }

    // Legacy rows created before seriesId tracking existed have none. Backfill
    // one now so this row and every occurrence generated from it converge onto
    // a single lineage instead of each completion forking a brand-new series
    // (the root cause of the historical duplicate-series bug).
    // Rows saved without a date by older versions: treat the day it was
    // completed (or today) as this occurrence's date and store it, so the
    // series can continue and undo/calendar work from then on.
    final needsDate = completed.dueDate == null;
    if (needsDate) {
      final when = completed.completedAt ?? DateTime.now();
      completed.dueDate = DateTime(when.year, when.month, when.day);
    }
    final needsSeries = completed.seriesId == null;
    if (needsSeries) completed.seriesId = _uuid.v4();
    if (needsDate || needsSeries) await update(completed);

    final step = nextOccurrence(completed, notBefore: notBefore);
    final nextDueDate = step.date;
    final passed = step.passed;
    final nextCount = completed.recurrenceCount + 1 + passed;
    if (nextDueDate == null) return passed;

    // Check end-date and max-occurrences caps
    if (completed.recurrenceEndDate != null &&
        nextDueDate.isAfter(completed.recurrenceEndDate!)) {
      return passed;
    }
    if (completed.recurrenceMaxOccurrences != null &&
        nextCount > completed.recurrenceMaxOccurrences!) {
      return passed;
    }

    // Duplicate guard: skip creation if a non-completed occurrence with the
    // same seriesId and dueDate already exists (prevents doubles when the user
    // marks complete → incomplete → complete again).
    final isar = IsarService.db;
    final existing = await isar.taskItems
        .filter()
        .seriesIdEqualTo(completed.seriesId!)
        .isCompletedEqualTo(false)
        .dueDateEqualTo(nextDueDate)
        .findFirst();
    if (existing != null) return passed;

    final next = TaskItem()
      ..seriesId = completed.seriesId
      ..isSeriesPaused = completed.isSeriesPaused
      ..title = completed.title
      ..description = completed.description
      ..priority = completed.priority
      ..taskType = completed.taskType
      ..isReminderOnly = completed.isReminderOnly
      ..notificationIntensity = completed.notificationIntensity
      ..isRecurring = completed.isRecurring
      ..recurrenceType = completed.recurrenceType
      ..recurrenceInterval = completed.recurrenceInterval
      ..recurrenceEndDate = completed.recurrenceEndDate
      ..recurrenceMaxOccurrences = completed.recurrenceMaxOccurrences
      ..recurrenceCount = nextCount
      ..recurrenceDays = List.from(completed.recurrenceDays)
      ..dueDate = nextDueDate
      ..reminderTimes = _shiftReminderTimes(
        completed.reminderTimes,
        completed.dueDate!,
        nextDueDate,
      )
      ..subTasks = completed.subTasks
          .map(
            (s) => SubTask()
              ..uid = _uuid.v4()
              ..title = s.title,
          )
          .toList();

    await create(next);
    return passed;
  }

  /// Finds and deletes the next non-completed occurrence in [seriesId] that
  /// has a dueDate strictly after [afterDate].  Called when a recurring task
  /// is un-completed (marked incomplete) to undo the auto-generated child.
  Future<void> _deleteNextPendingOccurrence(
    String seriesId,
    DateTime? afterDate,
  ) async {
    if (afterDate == null) return;
    final isar = IsarService.db;
    final next = await isar.taskItems
        .filter()
        .seriesIdEqualTo(seriesId)
        .isCompletedEqualTo(false)
        .dueDateGreaterThan(afterDate)
        .sortByDueDate()
        .findFirst();
    if (next != null) {
      await delete(next.id);
    }
  }

  /// The occurrence after [task]'s due date. With [notBefore], scheduled
  /// dates before it are passed over; [passed] says how many.
  @visibleForTesting
  static ({DateTime? date, int passed}) nextOccurrence(
    TaskItem task, {
    DateTime? notBefore,
  }) {
    var next = _nextDueDate(
      task.dueDate!,
      task.recurrenceType,
      task.recurrenceInterval,
      task.recurrenceDays,
    );
    var passed = 0;
    while (notBefore != null && next != null && next.isBefore(notBefore)) {
      next = _nextDueDate(
        next,
        task.recurrenceType,
        task.recurrenceInterval,
        task.recurrenceDays,
      );
      passed++;
    }
    return (date: next, passed: passed);
  }

  static DateTime? _nextDueDate(
    DateTime from,
    RecurrenceType type,
    int interval,
    List<int> recurrenceDays,
  ) {
    final safeInterval = interval.clamp(1, 365);
    DateTime next;
    switch (type) {
      case RecurrenceType.daily:
        next = from.add(Duration(days: safeInterval));
        break;
      case RecurrenceType.weekly:
        if (recurrenceDays.length > 1) {
          // Multi-day weekly: advance to next selected weekday
          return _nextMultiDayDate(from, recurrenceDays);
        }
        next = from.add(Duration(days: 7 * safeInterval));
        break;
      case RecurrenceType.biweekly:
        // biweekly = every 2 weeks; interval is a multiplier on top of that
        next = from.add(Duration(days: 14 * safeInterval));
        break;
      case RecurrenceType.monthly:
        // Compute target month/year with proper year rollover
        final rawMonth = from.month + safeInterval;
        final targetYear = from.year + (rawMonth - 1) ~/ 12;
        final targetMonth = ((rawMonth - 1) % 12) + 1;
        // Clamp day to the last valid day in the target month
        final maxDay = DateTime(targetYear, targetMonth + 1, 0).day;
        next = DateTime(targetYear, targetMonth, from.day.clamp(1, maxDay));
        break;
      case RecurrenceType.yearly:
        // Handle Feb 29 → Feb 28 in non-leap years
        final targetYear = from.year + safeInterval;
        final maxDay = DateTime(targetYear, from.month + 1, 0).day;
        next = DateTime(targetYear, from.month, from.day.clamp(1, maxDay));
        break;
    }
    // Guard: never create more than 2 years into the future
    final cap = DateTime.now().add(const Duration(days: 730));
    if (next.isAfter(cap)) return null;
    return next;
  }

  /// The date of the first occurrence for a recurring task saved without a
  /// due date: the first selected weekday from today on (weekly with repeat
  /// days), otherwise today.
  static DateTime firstOccurrenceDate(TaskItem task, {DateTime? now}) {
    final n = now ?? DateTime.now();
    final today = DateTime(n.year, n.month, n.day);
    if (task.recurrenceType == RecurrenceType.weekly &&
        task.recurrenceDays.isNotEmpty) {
      for (var i = 0; i < 7; i++) {
        final d = today.add(Duration(days: i));
        if (task.recurrenceDays.contains(d.weekday)) return d;
      }
    }
    return today;
  }

  /// Returns the next date whose weekday is in [days], starting the day after [from].
  /// [days] uses Dart weekday encoding: 1=Mon … 7=Sun.
  static DateTime _nextMultiDayDate(DateTime from, List<int> days) {
    final sorted = [...days]..sort();
    // Check remaining days in the same week (after from.weekday)
    for (final d in sorted) {
      if (d > from.weekday) {
        return from.add(Duration(days: d - from.weekday));
      }
    }
    // Wrap: jump to the first selected day of next week
    final firstDay = sorted.first;
    return from.add(Duration(days: 7 - from.weekday + firstDay));
  }

  /// Shift stored reminder DateTimes from oldDue → newDue keeping the same
  /// day-offset AND exact time-of-day from the original reminder.
  List<DateTime> _shiftReminderTimes(
    List<DateTime> original,
    DateTime oldDue,
    DateTime newDue,
  ) {
    return original.map((r) {
      final offset = oldDue.difference(r);
      final shifted = newDue.subtract(offset);
      // Preserve the original reminder's hour:minute, only move the date.
      return DateTime(
        shifted.year,
        shifted.month,
        shifted.day,
        r.hour,
        r.minute,
      );
    }).toList();
  }
}
