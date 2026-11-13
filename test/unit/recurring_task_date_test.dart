import 'package:flutter_test/flutter_test.dart';
import 'package:lifeflow/data/models/task_item.dart';
import 'package:lifeflow/data/repositories/task_repository.dart';
import 'package:lifeflow/services/csv_import_service.dart';

// A recurring task saved without a due date used to never create its next
// occurrence. The repository now gives it a first date when it is saved.
void main() {
  TaskItem recurring(RecurrenceType type, {List<int> days = const []}) =>
      TaskItem()
        ..title = 'Kung Fu'
        ..isRecurring = true
        ..recurrenceType = type
        ..recurrenceDays = List.of(days);

  // Thursday 12 Nov 2026, mid-afternoon.
  final now = DateTime(2026, 11, 12, 15, 30);

  group('TaskRepository.firstOccurrenceDate', () {
    test('daily / monthly / yearly start today (date only)', () {
      for (final type in [
        RecurrenceType.daily,
        RecurrenceType.monthly,
        RecurrenceType.yearly,
        RecurrenceType.biweekly,
      ]) {
        expect(
          TaskRepository.firstOccurrenceDate(recurring(type), now: now),
          DateTime(2026, 11, 12),
        );
      }
    });

    test('weekly Mon/Wed/Fri on a Thursday starts Friday', () {
      final thu = DateTime(2026, 11, 12); // Thursday
      expect(thu.weekday, DateTime.thursday);
      expect(
        TaskRepository.firstOccurrenceDate(
          recurring(RecurrenceType.weekly, days: [1, 3, 5]),
          now: thu,
        ),
        DateTime(2026, 11, 13),
      );
    });

    test('weekly that includes today starts today', () {
      expect(
        TaskRepository.firstOccurrenceDate(
          recurring(RecurrenceType.weekly, days: [4]),
          now: now,
        ),
        DateTime(2026, 11, 12),
      );
    });

    test('weekly Monday only on a Thursday starts next Monday', () {
      expect(
        TaskRepository.firstOccurrenceDate(
          recurring(RecurrenceType.weekly, days: [1]),
          now: now,
        ),
        DateTime(2026, 11, 16),
      );
    });
  });

  group('CsvImportService.parseWeekdays', () {
    test('reads exported names', () {
      expect(CsvImportService.parseWeekdays('MON|WED|FRI'), [1, 3, 5]);
    });

    test('reads numbers and full names, ignores junk', () {
      expect(CsvImportService.parseWeekdays('5, 1, x, 9'), [1, 5]);
      expect(CsvImportService.parseWeekdays('Saturday Sunday'), [6, 7]);
      expect(CsvImportService.parseWeekdays(''), isEmpty);
    });
  });
}
