import 'package:flutter_test/flutter_test.dart';
import 'package:lifeflow/features/tasks/nlp_task_parser.dart';
import 'package:lifeflow/data/models/task_item.dart';

void main() {
  // ── Date parsing ─────────────────────────────────────────────────────────────
  group('NlpTaskParser - date parsing', () {
    test('detects "today"', () {
      final result = NlpTaskParser.parse('Buy milk today');
      final now = DateTime.now();
      expect(result.suggestedDate, isNotNull);
      expect(result.suggestedDate!.year, now.year);
      expect(result.suggestedDate!.month, now.month);
      expect(result.suggestedDate!.day, now.day);
    });

    test('detects "tomorrow"', () {
      final result = NlpTaskParser.parse('Call doctor tomorrow');
      final tomorrow = DateTime.now().add(const Duration(days: 1));
      expect(result.suggestedDate, isNotNull);
      expect(result.suggestedDate!.day, tomorrow.day);
    });

    test('detects "in N days"', () {
      final result = NlpTaskParser.parse('Submit report in 3 days');
      final expected = DateTime.now().add(const Duration(days: 3));
      expect(result.suggestedDate, isNotNull);
      expect(result.suggestedDate!.day, expected.day);
    });

    test('detects "in 1 day"', () {
      final result = NlpTaskParser.parse('do something in 1 day');
      final expected = DateTime.now().add(const Duration(days: 1));
      expect(result.suggestedDate, isNotNull);
      expect(result.suggestedDate!.day, expected.day);
    });

    test('detects "in N weeks"', () {
      final result = NlpTaskParser.parse('Review contract in 2 weeks');
      final expected = DateTime.now().add(const Duration(days: 14));
      expect(result.suggestedDate, isNotNull);
      expect(result.suggestedDate!.day, expected.day);
    });

    test('detects "next [weekday]"', () {
      final result = NlpTaskParser.parse('Meeting next Monday');
      expect(result.suggestedDate, isNotNull);
      expect(result.suggestedDate!.weekday, DateTime.monday);
    });

    test('detects month + day like "March 15"', () {
      final result = NlpTaskParser.parse('Pay rent March 15');
      expect(result.suggestedDate, isNotNull);
      expect(result.suggestedDate!.month, 3);
      expect(result.suggestedDate!.day, 15);
    });

    test('returns null date when no date keyword found', () {
      final result = NlpTaskParser.parse('Buy groceries');
      expect(result.suggestedDate, isNull);
    });

    test('handles empty input without crashing', () {
      final result = NlpTaskParser.parse('');
      expect(result.suggestedDate, isNull);
      expect(result.cleanTitle, isEmpty);
    });
  });

  // ── Task type detection ───────────────────────────────────────────────────────
  group('NlpTaskParser - task type detection', () {
    test('detects birthday', () {
      final result = NlpTaskParser.parse("Mom's birthday today");
      expect(result.suggestedType, TaskType.birthday);
    });

    test('detects bday as birthday', () {
      final result = NlpTaskParser.parse('John bday next Monday');
      expect(result.suggestedType, TaskType.birthday);
    });

    test('detects appointment', () {
      final result = NlpTaskParser.parse('Doctor appointment tomorrow');
      expect(result.suggestedType, TaskType.appointment);
    });

    test('detects meeting as appointment', () {
      final result = NlpTaskParser.parse('Team meeting today');
      expect(result.suggestedType, TaskType.appointment);
    });

    test('detects shopping', () {
      final result = NlpTaskParser.parse('Buy groceries today');
      expect(result.suggestedType, TaskType.shopping);
    });

    test('detects health', () {
      final result = NlpTaskParser.parse('Go to gym tomorrow');
      expect(result.suggestedType, TaskType.health);
    });

    test('detects financial', () {
      final result = NlpTaskParser.parse('Pay electricity bill today');
      expect(result.suggestedType, TaskType.financial);
    });

    test('detects work', () {
      final result = NlpTaskParser.parse('Submit project deadline tomorrow');
      expect(result.suggestedType, TaskType.work);
    });

    test('returns null type for unrecognized input', () {
      final result = NlpTaskParser.parse('Walk the dog');
      expect(result.suggestedType, isNull);
    });
  });

  // ── Priority detection ────────────────────────────────────────────────────────
  group('NlpTaskParser - priority detection', () {
    test('detects urgent priority from "urgent"', () {
      final result = NlpTaskParser.parse('Fix server urgent');
      expect(result.suggestedPriority, TaskPriority.urgent);
    });

    test('detects urgent priority from "asap"', () {
      final result = NlpTaskParser.parse('Call client asap');
      expect(result.suggestedPriority, TaskPriority.urgent);
    });

    test('detects high priority from "important"', () {
      final result = NlpTaskParser.parse('Important meeting');
      expect(result.suggestedPriority, TaskPriority.high);
    });

    test('detects high priority from "critical"', () {
      final result = NlpTaskParser.parse('Critical bug fix');
      expect(result.suggestedPriority, TaskPriority.high);
    });

    test('returns null priority for normal input', () {
      final result = NlpTaskParser.parse('Buy milk today');
      expect(result.suggestedPriority, isNull);
    });
  });

  // ── Reminder-only detection ───────────────────────────────────────────────────
  group('NlpTaskParser - reminder-only detection', () {
    test('birthday is reminder-only', () {
      final result = NlpTaskParser.parse("Dad birthday tomorrow");
      expect(result.suggestedReminderOnly, isTrue);
    });

    test('shopping task is not reminder-only', () {
      final result = NlpTaskParser.parse('Buy milk');
      expect(result.suggestedReminderOnly, isNot(isTrue));
    });
  });

  // ── Smart reminder offsets ────────────────────────────────────────────────────
  group('NlpTaskParser - reminder offsets', () {
    test('birthday gets 7-day and 1-day reminders', () {
      final result = NlpTaskParser.parse("Mom birthday next Monday");
      expect(result.suggestedReminderOffsets, contains(const Duration(days: 7)));
      expect(result.suggestedReminderOffsets, contains(const Duration(days: 1)));
    });

    test('appointment gets 1-day and 2-hour reminders', () {
      final result = NlpTaskParser.parse('Meeting appointment today');
      expect(result.suggestedReminderOffsets, contains(const Duration(days: 1)));
      expect(result.suggestedReminderOffsets, contains(const Duration(hours: 2)));
    });

    test('urgent task gets 3-day, 1-day, 2-hour reminders', () {
      final result = NlpTaskParser.parse('Fix server urgent');
      expect(result.suggestedReminderOffsets, contains(const Duration(days: 3)));
      expect(result.suggestedReminderOffsets, contains(const Duration(days: 1)));
      expect(result.suggestedReminderOffsets, contains(const Duration(hours: 2)));
    });

    test('normal task has no offsets', () {
      final result = NlpTaskParser.parse('Walk the dog');
      expect(result.suggestedReminderOffsets, isEmpty);
    });
  });

  // ── hasAnySuggestion ─────────────────────────────────────────────────────────
  group('NlpParseResult.hasAnySuggestion', () {
    test('returns true when date is detected', () {
      final result = NlpTaskParser.parse('Call mom today');
      expect(result.hasAnySuggestion, isTrue);
    });

    test('returns false when nothing detected', () {
      final result = NlpTaskParser.parse('Random task');
      expect(result.hasAnySuggestion, isFalse);
    });
  });
}
