import 'package:flutter_test/flutter_test.dart';
import 'package:lifeflow/features/onboarding/daily_reminder_prompt.dart';

void main() {
  group('DailyReminderPromptPolicy.shouldShow', () {
    test('does not show below the transaction threshold', () {
      expect(
        DailyReminderPromptPolicy.shouldShow(
          alreadyResolved: false,
          transactionCount: 2,
          threshold: 3,
        ),
        isFalse,
      );
    });

    test('shows once the transaction count reaches the threshold', () {
      expect(
        DailyReminderPromptPolicy.shouldShow(
          alreadyResolved: false,
          transactionCount: 3,
          threshold: 3,
        ),
        isTrue,
      );
    });

    test('shows when well above the threshold', () {
      expect(
        DailyReminderPromptPolicy.shouldShow(
          alreadyResolved: false,
          transactionCount: 50,
          threshold: 3,
        ),
        isTrue,
      );
    });

    test('never shows again once already resolved, regardless of count', () {
      expect(
        DailyReminderPromptPolicy.shouldShow(
          alreadyResolved: true,
          transactionCount: 100,
          threshold: 3,
        ),
        isFalse,
      );
    });
  });
}
