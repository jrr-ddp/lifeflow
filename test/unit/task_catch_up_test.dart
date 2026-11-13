import 'package:flutter_test/flutter_test.dart';
import 'package:lifeflow/data/models/task_item.dart';
import 'package:lifeflow/data/repositories/task_repository.dart';

// "Catch up to today": a series stuck in the past (e.g. a weekly class not
// ticked for weeks) jumps to its first occurrence from today on.
void main() {
  TaskItem series(
    RecurrenceType type,
    DateTime due, {
    List<int> days = const [],
    int interval = 1,
  }) =>
      TaskItem()
        ..title = 'Pinpoint Fitness'
        ..isRecurring = true
        ..recurrenceType = type
        ..recurrenceInterval = interval
        ..recurrenceDays = List.of(days)
        ..dueDate = due;

  final today = DateTime(2026, 11, 13); // Friday

  test('without notBefore it is the plain next occurrence', () {
    final r = TaskRepository.nextOccurrence(
      series(RecurrenceType.weekly, DateTime(2026, 9, 18)),
    );
    expect(r.date, DateTime(2026, 9, 25));
    expect(r.passed, 0);
  });

  test('weekly series stuck since September lands on today', () {
    // 18 Sep 2026 is a Friday; every Friday after it up to 6 Nov is missed.
    final r = TaskRepository.nextOccurrence(
      series(RecurrenceType.weekly, DateTime(2026, 9, 18)),
      notBefore: today,
    );
    expect(r.date, DateTime(2026, 11, 13));
    expect(r.passed, 7); // 25 Sep, 2/9/16/23/30 Oct, 6 Nov
  });

  test('multi-day weekly (Mon/Wed/Fri) keeps its weekdays', () {
    final r = TaskRepository.nextOccurrence(
      series(RecurrenceType.weekly, DateTime(2026, 11, 2), days: [1, 3, 5]),
      notBefore: DateTime(2026, 11, 12), // Thursday
    );
    expect(r.date, DateTime(2026, 11, 13)); // Friday
    expect(r.date!.weekday, DateTime.friday);
  });

  test('time of day is kept, and an occurrence later today counts', () {
    final r = TaskRepository.nextOccurrence(
      series(RecurrenceType.daily, DateTime(2026, 11, 1, 18, 30)),
      notBefore: today,
    );
    expect(r.date, DateTime(2026, 11, 13, 18, 30));
    expect(r.passed, 11); // 2..12 Nov
  });

  test('monthly series moves to the next month when today is past the day',
      () {
    final r = TaskRepository.nextOccurrence(
      series(RecurrenceType.monthly, DateTime(2026, 8, 5)),
      notBefore: today,
    );
    expect(r.date, DateTime(2026, 12, 5));
    expect(r.passed, 3); // Sep, Oct, Nov
  });

  group('missedOccurrences (what one catch-up skip covers)', () {
    test('Mon–Fri classes, open since Mon 9 Nov, today Fri 13', () {
      final missed = TaskRepository.missedOccurrences(
        series(RecurrenceType.weekly, DateTime(2026, 11, 9),
            days: [1, 2, 3, 4, 5]),
        today,
      );
      // Mon 9 itself is the skipped row; these are skipped with it.
      expect(missed, [
        DateTime(2026, 11, 10),
        DateTime(2026, 11, 11),
        DateTime(2026, 11, 12),
      ]);
    });

    test('stops at the series end date', () {
      final t = series(RecurrenceType.weekly, DateTime(2026, 9, 18))
        ..recurrenceEndDate = DateTime(2026, 10, 3);
      expect(TaskRepository.missedOccurrences(t, today), [
        DateTime(2026, 9, 25),
        DateTime(2026, 10, 2),
      ]);
    });

    test('stops at the "repeat N times" limit', () {
      final t = series(RecurrenceType.weekly, DateTime(2026, 9, 18))
        ..recurrenceCount = 8
        ..recurrenceMaxOccurrences = 10;
      expect(TaskRepository.missedOccurrences(t, today), hasLength(2));
    });
  });
}
