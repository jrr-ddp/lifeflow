import 'package:flutter_test/flutter_test.dart';
import 'package:lifeflow/features/settings/settings_screen.dart';

void main() {
  group('QuickAddNotificationCoupling.displayedValue', () {
    test('reflects the user preference when Back Tap is off', () {
      expect(
        QuickAddNotificationCoupling.displayedValue(
          userPreference: true,
          backTapEnabled: false,
        ),
        isTrue,
      );
      expect(
        QuickAddNotificationCoupling.displayedValue(
          userPreference: false,
          backTapEnabled: false,
        ),
        isFalse,
      );
    });

    test('is forced on when Back Tap is on, regardless of user preference', () {
      expect(
        QuickAddNotificationCoupling.displayedValue(
          userPreference: false,
          backTapEnabled: true,
        ),
        isTrue,
      );
      expect(
        QuickAddNotificationCoupling.displayedValue(
          userPreference: true,
          backTapEnabled: true,
        ),
        isTrue,
      );
    });
  });

  group('QuickAddNotificationCoupling.isEditable', () {
    test('editable when Back Tap is off', () {
      expect(
        QuickAddNotificationCoupling.isEditable(backTapEnabled: false),
        isTrue,
      );
    });

    test('locked when Back Tap is on', () {
      expect(
        QuickAddNotificationCoupling.isEditable(backTapEnabled: true),
        isFalse,
      );
    });
  });

  group('QuickAddNotificationCoupling.shouldRestorePlainNotification', () {
    test('restores the plain notification if the user wanted it independently', () {
      expect(
        QuickAddNotificationCoupling.shouldRestorePlainNotification(
          userPreference: true,
        ),
        isTrue,
      );
    });

    test('does not restore it if the user never opted in on their own', () {
      expect(
        QuickAddNotificationCoupling.shouldRestorePlainNotification(
          userPreference: false,
        ),
        isFalse,
      );
    });
  });
}
