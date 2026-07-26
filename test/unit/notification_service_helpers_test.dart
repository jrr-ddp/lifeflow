import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lifeflow/services/notifications/notification_service.dart';

void main() {
  group('nextDailyOccurrence', () {
    test('returns later today when the time has not passed yet', () {
      final now = DateTime(2026, 3, 5, 14, 0);
      final result = nextDailyOccurrence(
        const TimeOfDay(hour: 21, minute: 0),
        now,
      );
      expect(result, DateTime(2026, 3, 5, 21, 0));
    });

    test('rolls over to tomorrow when the time has already passed today', () {
      final now = DateTime(2026, 3, 5, 22, 0);
      final result = nextDailyOccurrence(
        const TimeOfDay(hour: 21, minute: 0),
        now,
      );
      expect(result, DateTime(2026, 3, 6, 21, 0));
    });

    test('rolls over to tomorrow at the exact boundary (now == time)', () {
      final now = DateTime(2026, 3, 5, 21, 0);
      final result = nextDailyOccurrence(
        const TimeOfDay(hour: 21, minute: 0),
        now,
      );
      expect(result, DateTime(2026, 3, 6, 21, 0));
    });

    test('rolling over correctly crosses a month/year boundary', () {
      final now = DateTime(2025, 12, 31, 22, 0);
      final result = nextDailyOccurrence(
        const TimeOfDay(hour: 21, minute: 0),
        now,
      );
      expect(result, DateTime(2026, 1, 1, 21, 0));
    });
  });
}
