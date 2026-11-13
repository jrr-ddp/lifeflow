import 'package:flutter_test/flutter_test.dart';
import 'package:lifeflow/features/services/service_status.dart';

import '../widget/helpers/test_helpers.dart';

void main() {
  final today = DateTime(2026, 11, 14);

  ServiceStatus statusFor({DateTime? last, DateTime? next, int interval = 90}) =>
      ServiceStatus.of(
        makeService(
          lastServiceDate: last ?? DateTime(2026, 9, 1),
          nextDueDate: next,
          intervalDays: next == null ? 0 : interval,
        ),
        today: today,
      );

  test('one-time services have no due date', () {
    final s = statusFor();
    expect(s.state, ServiceState.oneTime);
    expect(s.daysLeft, isNull);
    expect(s.label, 'One-time');
  });

  test('overdue, due soon and ok', () {
    expect(statusFor(next: DateTime(2026, 11, 10)).state, ServiceState.overdue);
    expect(statusFor(next: DateTime(2026, 11, 10)).label, 'Overdue by 4 days');
    expect(statusFor(next: DateTime(2026, 11, 14)).label, 'Due today');
    expect(statusFor(next: DateTime(2026, 11, 28)).state, ServiceState.dueSoon);
    expect(statusFor(next: DateTime(2026, 11, 29)).state, ServiceState.ok);
    expect(statusFor(next: DateTime(2026, 11, 29)).label, 'In 15 days');
  });

  test('progress is how far through the interval we are', () {
    final s = statusFor(
      last: DateTime(2026, 11, 4),
      next: DateTime(2026, 11, 24),
    );
    expect(s.progress, closeTo(0.5, 0.001));
    expect(
      statusFor(next: DateTime(2026, 11, 1)).progress,
      1.0, // overdue = full
    );
  });

  test('worstStatus picks the most urgent', () {
    final worst = worstStatus([
      makeService(id: 1, nextDueDate: DateTime(2027, 1, 1), intervalDays: 90),
      makeService(id: 2, nextDueDate: DateTime(2026, 11, 20), intervalDays: 90),
      makeService(id: 3),
    ], today: today);
    expect(worst?.state, ServiceState.dueSoon);
    expect(worst?.daysLeft, 6);
    expect(worstStatus(const [], today: today), isNull);
  });
}
