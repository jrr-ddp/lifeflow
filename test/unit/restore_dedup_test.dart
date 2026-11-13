import 'package:flutter_test/flutter_test.dart';
import 'package:lifeflow/core/utils/record_signatures.dart';
import 'package:lifeflow/data/models/task_item.dart';
import 'package:lifeflow/services/backup_service.dart';

// Covers the restore fixes: one-off tasks are now deduped on Merge restore,
// duplicates are counted (not collapsed) via SignatureLedger, and a malformed
// backup is rejected before Replace mode deletes anything.
void main() {
  TaskItem makeTask({
    String title = 'Pay DEWA',
    DateTime? dueDate,
    bool isRecurring = false,
    String? seriesId,
    bool isCompleted = false,
    String? description,
    TaskType taskType = TaskType.personal,
  }) {
    return TaskItem()
      ..uid = 'u'
      ..title = title
      ..description = description
      ..dueDate = dueDate
      ..priority = TaskPriority.medium
      ..taskType = taskType
      ..isRecurring = isRecurring
      ..seriesId = seriesId
      ..isCompleted = isCompleted
      ..createdAt = DateTime.now()
      ..updatedAt = DateTime.now();
  }

  group('taskSignature', () {
    test('one-off task gets a signature (previously never deduped)', () {
      final a = makeTask(dueDate: DateTime(2026, 3, 1));
      final b = makeTask(dueDate: DateTime(2026, 3, 1));
      expect(taskSignature(a), taskSignature(b));
    });

    test('one-off task edited after backup is still the same task', () {
      final original = makeTask(dueDate: DateTime(2026, 3, 1));
      final edited = makeTask(
        dueDate: DateTime(2026, 3, 1),
        isCompleted: true,
        description: 'paid online',
      );
      expect(taskSignature(original), taskSignature(edited));
    });

    test('title match ignores case and surrounding spaces', () {
      expect(
        taskSignature(makeTask(title: 'Pay DEWA ')),
        taskSignature(makeTask(title: 'pay dewa')),
      );
    });

    test('different due date or task type => different task', () {
      final base = makeTask(dueDate: DateTime(2026, 3, 1));
      expect(
        taskSignature(base),
        isNot(taskSignature(makeTask(dueDate: DateTime(2026, 3, 2)))),
      );
      expect(
        taskSignature(base),
        isNot(taskSignature(
          makeTask(dueDate: DateTime(2026, 3, 1), taskType: TaskType.work),
        )),
      );
      expect(taskSignature(base), isNot(taskSignature(makeTask())));
    });

    test('recurring occurrence keys on seriesId + due date', () {
      final a = makeTask(
        title: 'Gym',
        dueDate: DateTime(2026, 3, 1),
        isRecurring: true,
        seriesId: 's1',
      );
      final renamed = makeTask(
        title: 'Gym (renamed)',
        dueDate: DateTime(2026, 3, 1),
        isRecurring: true,
        seriesId: 's1',
      );
      expect(taskSignature(a), taskSignature(renamed));
    });

    test('same-name occurrences on different days are all distinct', () {
      // Kung Fu every Mon/Wed/Fri: one series, one row per occurrence.
      final sigs = [
        DateTime(2026, 3, 2, 18), // Mon
        DateTime(2026, 3, 4, 18), // Wed
        DateTime(2026, 3, 6, 18), // Fri
      ].map(
        (d) => taskSignature(makeTask(
          title: 'Kung Fu',
          dueDate: d,
          isRecurring: true,
          seriesId: 'kungfu',
        )),
      );
      expect(sigs.toSet(), hasLength(3));
    });

    test('two separate series with the same name are never duplicates', () {
      TaskItem kungFu(String series) => makeTask(
            title: 'Kung Fu',
            dueDate: DateTime(2026, 3, 7, 18),
            isRecurring: true,
            seriesId: series,
          );
      expect(taskSignature(kungFu('weekday')),
          isNot(taskSignature(kungFu('weekend'))));
    });

    test('same-name series WITHOUT a due date are still distinct', () {
      // Weekly tasks can be saved with repeat days and no due date.
      TaskItem kungFu(String series) => makeTask(
            title: 'Kung Fu',
            isRecurring: true,
            seriesId: series,
          );
      expect(taskSignature(kungFu('a')), isNot(taskSignature(kungFu('b'))));
    });

    test('legacy series (no seriesId) with different repeat days differ', () {
      final monWed = makeTask(title: 'Fitness', isRecurring: true)
        ..recurrenceDays = [1, 3];
      final sat = makeTask(title: 'Fitness', isRecurring: true)
        ..recurrenceDays = [6];
      expect(taskSignature(monWed), isNot(taskSignature(sat)));
    });

    test('ignoreSeriesId matches a CSV row (no seriesId) to a stored task', () {
      final stored = makeTask(
        title: 'Gym',
        dueDate: DateTime(2026, 3, 1),
        isRecurring: true,
        seriesId: 's1',
      );
      final fromCsv = makeTask(
        title: 'Gym',
        dueDate: DateTime(2026, 3, 1),
        isRecurring: true,
      );
      expect(
        taskSignature(stored, ignoreSeriesId: true),
        taskSignature(fromCsv, ignoreSeriesId: true),
      );
    });
  });

  group('SignatureLedger', () {
    test('re-importing the same records skips all of them', () {
      final ledger = SignatureLedger(['a', 'b', 'b']);
      expect(ledger.isDuplicate('a'), isTrue);
      expect(ledger.isDuplicate('b'), isTrue);
      expect(ledger.isDuplicate('b'), isTrue);
      expect(ledger.skipped, 3);
    });

    test('identical records inside one backup are all kept on empty device',
        () {
      final ledger = SignatureLedger(const []);
      expect(ledger.isDuplicate('coffee'), isFalse);
      expect(ledger.isDuplicate('coffee'), isFalse);
      expect(ledger.skipped, 0);
    });

    test('partial overlap adds only the missing copies', () {
      // Device has 1 copy, backup has 2 => 1 skipped, 1 imported.
      final ledger = SignatureLedger(['coffee']);
      expect(ledger.isDuplicate('coffee'), isTrue);
      expect(ledger.isDuplicate('coffee'), isFalse);
      expect(ledger.skipped, 1);
    });
  });

  group('BackupService.validateBackupJson', () {
    test('accepts a well-formed backup and returns its data section', () {
      final data = BackupService.validateBackupJson({
        'version': '1.1.0',
        'data': {'transactions': [], 'tasks': []},
      });
      expect(data.containsKey('transactions'), isTrue);
    });

    test('missing sections are allowed (older backups)', () {
      expect(
        () => BackupService.validateBackupJson({'version': '1.0.0', 'data': {}}),
        returnsNormally,
      );
    });

    test('rejects non-backup JSON', () {
      expect(
        () => BackupService.validateBackupJson([1, 2, 3]),
        throwsFormatException,
      );
      expect(
        () => BackupService.validateBackupJson({'data': {}}),
        throwsFormatException,
      );
      expect(
        () => BackupService.validateBackupJson({'version': '1', 'data': 'x'}),
        throwsFormatException,
      );
    });

    test('rejects a damaged section before Replace deletes anything', () {
      expect(
        () => BackupService.validateBackupJson({
          'version': '1.1.0',
          'data': {'transactions': 'oops'},
        }),
        throwsFormatException,
      );
    });
  });
}
