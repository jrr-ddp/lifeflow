import '../../data/models/task_item.dart';

class NlpParseResult {
  final String cleanTitle;
  final DateTime? suggestedDate;
  final TaskType? suggestedType;
  final TaskPriority? suggestedPriority;
  final bool? suggestedReminderOnly;
  final List<Duration> suggestedReminderOffsets;

  const NlpParseResult({
    required this.cleanTitle,
    this.suggestedDate,
    this.suggestedType,
    this.suggestedPriority,
    this.suggestedReminderOnly,
    this.suggestedReminderOffsets = const [],
  });

  bool get hasAnySuggestion =>
      suggestedDate != null ||
      suggestedType != null ||
      suggestedPriority != null ||
      suggestedReminderOnly == true;
}

class NlpTaskParser {
  static NlpParseResult parse(String input) {
    if (input.trim().isEmpty) {
      return NlpParseResult(cleanTitle: input);
    }

    final lower = input.toLowerCase();
    DateTime? suggestedDate;
    TaskType? suggestedType;
    TaskPriority? suggestedPriority;
    bool? suggestedReminderOnly;

    // ── Date Parsing ──────────────────────────────────────────────────────────

    if (lower.contains('today')) {
      final now = DateTime.now();
      suggestedDate = DateTime(now.year, now.month, now.day);
    } else if (lower.contains('tomorrow')) {
      final t = DateTime.now().add(const Duration(days: 1));
      suggestedDate = DateTime(t.year, t.month, t.day);
    } else {
      // "next [weekday]"
      final weekdayMatch = RegExp(
        r'next\s+(monday|tuesday|wednesday|thursday|friday|saturday|sunday)',
        caseSensitive: false,
      ).firstMatch(lower);
      if (weekdayMatch != null) {
        final dayName = weekdayMatch.group(1)!;
        suggestedDate = _nextWeekday(_weekdayIndex(dayName));
      }
    }

    // "in [N] days"
    if (suggestedDate == null) {
      final m = RegExp(
        r'in\s+(\d+)\s+days?',
        caseSensitive: false,
      ).firstMatch(lower);
      if (m != null) {
        final n = int.tryParse(m.group(1)!) ?? 1;
        final d = DateTime.now().add(Duration(days: n));
        suggestedDate = DateTime(d.year, d.month, d.day);
      }
    }

    // "in [N] weeks"
    if (suggestedDate == null) {
      final m = RegExp(
        r'in\s+(\d+)\s+weeks?',
        caseSensitive: false,
      ).firstMatch(lower);
      if (m != null) {
        final n = int.tryParse(m.group(1)!) ?? 1;
        final d = DateTime.now().add(Duration(days: n * 7));
        suggestedDate = DateTime(d.year, d.month, d.day);
      }
    }

    // "[MonthName] [day]" e.g. "March 15"
    if (suggestedDate == null) {
      final m = RegExp(
        r'(january|february|march|april|may|june|july|august|september|october|november|december)\s+(\d{1,2})',
        caseSensitive: false,
      ).firstMatch(lower);
      if (m != null) {
        final month = _monthIndex(m.group(1)!);
        final day = int.tryParse(m.group(2)!) ?? 1;
        final now = DateTime.now();
        var candidate = DateTime(now.year, month, day);
        if (candidate.isBefore(now)) {
          candidate = DateTime(now.year + 1, month, day);
        }
        suggestedDate = candidate;
      }
    }

    // ── Task Type Detection ───────────────────────────────────────────────────

    if (_contains(lower, ['birthday', 'bday', 'anniversary'])) {
      suggestedType = TaskType.birthday;
      suggestedReminderOnly = true;
    } else if (_contains(
      lower,
      ['meeting', 'appointment', 'standup', 'interview', 'call with'],
    )) {
      suggestedType = TaskType.appointment;
    } else if (_contains(
      lower,
      ['buy', 'shop', 'grocery', 'groceries', 'purchase', 'order'],
    )) {
      suggestedType = TaskType.shopping;
    } else if (_contains(
      lower,
      ['doctor', 'dentist', 'gym', 'workout', 'exercise', 'medicine', 'health'],
    )) {
      suggestedType = TaskType.health;
    } else if (_contains(
      lower,
      ['pay', 'bill', 'invoice', 'tax', 'insurance', 'salary', 'loan'],
    )) {
      suggestedType = TaskType.financial;
    } else if (_contains(
      lower,
      ['work', 'project', 'report', 'deadline', 'submit', 'presentation', 'client'],
    )) {
      suggestedType = TaskType.work;
    }

    // ── Priority Detection ────────────────────────────────────────────────────

    if (_contains(lower, ['urgent', 'asap', 'emergency', '!!!'])) {
      suggestedPriority = TaskPriority.urgent;
    } else if (_contains(lower, ['important', 'critical', 'must', 'priority'])) {
      suggestedPriority = TaskPriority.high;
    }

    // ── Smart Reminder Offsets ────────────────────────────────────────────────

    List<Duration> offsets = [];
    if (suggestedType == TaskType.birthday) {
      offsets = [const Duration(days: 7), const Duration(days: 1)];
    } else if (suggestedType == TaskType.appointment) {
      offsets = [const Duration(days: 1), const Duration(hours: 2)];
    } else if (suggestedPriority == TaskPriority.urgent) {
      offsets = [
        const Duration(days: 3),
        const Duration(days: 1),
        const Duration(hours: 2),
      ];
    } else if (suggestedType == TaskType.work ||
        suggestedType == TaskType.financial) {
      offsets = [const Duration(days: 1)];
    }

    return NlpParseResult(
      cleanTitle: input,
      suggestedDate: suggestedDate,
      suggestedType: suggestedType,
      suggestedPriority: suggestedPriority,
      suggestedReminderOnly: suggestedReminderOnly,
      suggestedReminderOffsets: offsets,
    );
  }

  // ── Helpers ──────────────────────────────────────────────────────────────────

  static bool _contains(String text, List<String> keywords) =>
      keywords.any((k) => text.contains(k));

  static int _weekdayIndex(String day) {
    const map = {
      'monday': DateTime.monday,
      'tuesday': DateTime.tuesday,
      'wednesday': DateTime.wednesday,
      'thursday': DateTime.thursday,
      'friday': DateTime.friday,
      'saturday': DateTime.saturday,
      'sunday': DateTime.sunday,
    };
    return map[day.toLowerCase()] ?? DateTime.monday;
  }

  static DateTime _nextWeekday(int weekday) {
    final now = DateTime.now();
    var diff = weekday - now.weekday;
    if (diff <= 0) diff += 7;
    final t = now.add(Duration(days: diff));
    return DateTime(t.year, t.month, t.day);
  }

  static int _monthIndex(String month) {
    const map = {
      'january': 1, 'february': 2, 'march': 3, 'april': 4,
      'may': 5, 'june': 6, 'july': 7, 'august': 8,
      'september': 9, 'october': 10, 'november': 11, 'december': 12,
    };
    return map[month.toLowerCase()] ?? 1;
  }
}
