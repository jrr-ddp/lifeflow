import 'package:flutter/material.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lifeflow/features/auth/pin_verification_screen.dart';
import 'package:lifeflow/services/security/app_lock_service.dart';

void main() {
  group('AppLockService.shouldLock', () {
    test('Immediately locks after any time away', () {
      expect(
        AppLockService.shouldLock(away: Duration.zero, timeoutSeconds: 0),
        isTrue,
      );
    });

    test('locks only once the timeout has passed', () {
      expect(
        AppLockService.shouldLock(
          away: const Duration(seconds: 59),
          timeoutSeconds: 60,
        ),
        isFalse,
      );
      expect(
        AppLockService.shouldLock(
          away: const Duration(seconds: 60),
          timeoutSeconds: 60,
        ),
        isTrue,
      );
    });

    test('"Only when the app restarts" never locks on resume', () {
      expect(
        AppLockService.shouldLock(
          away: const Duration(days: 1),
          timeoutSeconds: -1,
        ),
        isFalse,
      );
    });

    test('sitting in Recent Apps (only paused) locks after the timeout', () {
      expect(
        AppLockService.shouldLockAfter(
          away: const Duration(seconds: 61),
          timeoutSeconds: 60,
          fullyBackgrounded: false,
        ),
        isTrue,
      );
    });

    test('a quick glance at the notification shade does not lock', () {
      expect(
        AppLockService.shouldLockAfter(
          away: const Duration(seconds: 1),
          timeoutSeconds: 0,
          fullyBackgrounded: false,
        ),
        isFalse,
      );
      expect(
        AppLockService.shouldLockAfter(
          away: const Duration(seconds: 1),
          timeoutSeconds: 0,
          fullyBackgrounded: true,
        ),
        isTrue,
      );
    });

    test('open but untouched: locks after the timeout', () {
      bool idle(int seconds, int timeout) => AppLockService.shouldIdleLock(
            idle: Duration(seconds: seconds),
            timeoutSeconds: timeout,
          );
      expect(idle(59, 60), isFalse);
      expect(idle(60, 60), isTrue);
      expect(idle(30, 30), isTrue);
      // "Immediately" can't lock the instant you stop touching: 1 minute.
      expect(idle(10, 0), isFalse);
      expect(idle(60, 0), isTrue);
      // "Only when the app restarts" never idle-locks.
      expect(idle(3600, -1), isFalse);
    });

    test('every timeout option has a label', () {
      for (final seconds in AppLockService.timeoutOptions.keys) {
        expect(AppLockService.labelFor(seconds), isNotEmpty);
      }
    });
  });

  group('AppLockRoute', () {
    setUp(() {
      FlutterSecureStorage.setMockInitialValues({});
    });

    Future<NavigatorState> pumpApp(WidgetTester tester) async {
      final key = GlobalKey<NavigatorState>();
      await tester.pumpWidget(
        MaterialApp(
          navigatorKey: key,
          home: const Scaffold(body: Text('secret balance')),
        ),
      );
      return key.currentState!;
    }

    testWidgets('covers the app and shows the PIN screen', (tester) async {
      final nav = await pumpApp(tester);
      nav.push(AppLockRoute());
      await tester.pumpAndSettle();

      expect(find.byType(PinVerificationScreen), findsOneWidget);
      expect(find.text('secret balance'), findsNothing);
      expect(find.text('Forgot PIN?'), findsOneWidget);
      expect(AppLockService.instance.isLockScreenVisible, isTrue);
    });

    testWidgets('back button does not dismiss the lock', (tester) async {
      final nav = await pumpApp(tester);
      nav.push(AppLockRoute());
      await tester.pumpAndSettle();

      await nav.maybePop();
      await tester.pumpAndSettle();

      expect(find.byType(PinVerificationScreen), findsOneWidget);
    });

    testWidgets(
      'a dialog closing underneath does not remove the lock, '
      'and closes after unlock',
      (tester) async {
        final nav = await pumpApp(tester);
        showDialog<void>(
          context: nav.context,
          builder: (_) => const AlertDialog(content: Text('Restoring...')),
        );
        await tester.pumpAndSettle();

        final lock = AppLockRoute();
        nav.push(lock);
        await tester.pumpAndSettle();

        // The restore finishes while locked and calls Navigator.pop.
        nav.pop();
        await tester.pumpAndSettle();
        expect(find.byType(PinVerificationScreen), findsOneWidget);

        lock.unlockForTest();
        await tester.pumpAndSettle();
        expect(find.byType(PinVerificationScreen), findsNothing);
        expect(find.text('Restoring...'), findsNothing);
        expect(find.text('secret balance'), findsOneWidget);
        expect(AppLockService.instance.isLockScreenVisible, isFalse);
      },
    );
  });
}
