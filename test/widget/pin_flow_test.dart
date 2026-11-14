import 'package:flutter/material.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lifeflow/features/auth/pin_setup_screen.dart';
import 'package:lifeflow/features/auth/pin_verification_screen.dart';
import 'package:lifeflow/services/security/secure_storage_service.dart';

void main() {
  final storage = SecureStorageService.instance;

  void tall(WidgetTester tester) {
    tester.view.physicalSize = const Size(411 * 3, 860 * 3);
    tester.view.devicePixelRatio = 3;
    addTearDown(tester.view.reset);
  }

  Future<void> type(WidgetTester tester, String digits) async {
    for (final d in digits.split('')) {
      await tester.tap(find.bySemanticsLabel(d).first);
      await tester.pump();
    }
    await tester.pumpAndSettle();
  }

  group('Unlock', () {
    setUp(
      () => FlutterSecureStorage.setMockInitialValues({
        'user_pin': '1234',
        'pin_setup_complete': 'true',
      }),
    );

    testWidgets('right PIN unlocks as soon as 4 digits are typed', (
      tester,
    ) async {
      tall(tester);
      var unlocked = false;
      await tester.pumpWidget(
        MaterialApp(
          home: PinVerificationScreen(onUnlocked: () => unlocked = true),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Forgot PIN?'), findsOneWidget);
      await type(tester, '1234');
      expect(unlocked, isTrue);
    });

    testWidgets('wrong PIN shakes and counts down attempts', (tester) async {
      tall(tester);
      var unlocked = false;
      await tester.pumpWidget(
        MaterialApp(
          home: PinVerificationScreen(onUnlocked: () => unlocked = true),
        ),
      );
      await tester.pumpAndSettle();

      await type(tester, '9999');
      expect(unlocked, isFalse);
      expect(find.text('Wrong PIN · 4 attempts left'), findsOneWidget);
    });
  });

  group('Change PIN', () {
    setUp(
      () => FlutterSecureStorage.setMockInitialValues({
        'user_pin': '1234',
        'pin_setup_complete': 'true',
        'biometric_enabled': 'true',
      }),
    );

    Future<bool?> openChange(WidgetTester tester) async {
      bool? result;
      await tester.pumpWidget(
        MaterialApp(
          home: Builder(
            builder: (context) => Scaffold(
              body: TextButton(
                onPressed: () async {
                  result = await Navigator.push<bool>(
                    context,
                    MaterialPageRoute(
                      builder: (_) =>
                          const PinSetupScreen(mode: PinSetupMode.change),
                    ),
                  );
                },
                child: const Text('open'),
              ),
            ),
          ),
        ),
      );
      await tester.tap(find.text('open'));
      await tester.pumpAndSettle();
      return result;
    }

    testWidgets('current → new → confirm saves and keeps fingerprint', (
      tester,
    ) async {
      tall(tester);
      await openChange(tester);

      expect(find.text('Enter current PIN'), findsOneWidget);
      await type(tester, '1234');
      expect(find.text('Choose a new PIN'), findsOneWidget);

      await type(tester, '5678');
      await tester.tap(find.bySemanticsLabel('Continue'));
      await tester.pumpAndSettle();
      expect(find.text('Confirm your PIN'), findsOneWidget);

      await type(tester, '5678');
      expect(find.byType(PinSetupScreen), findsNothing); // popped back
      expect(await storage.verifyPin('5678'), isTrue);
      expect(await storage.isBiometricEnabled(), isTrue);
    });

    testWidgets('wrong current PIN is refused', (tester) async {
      tall(tester);
      await openChange(tester);
      await type(tester, '0000');
      expect(find.text('That is not your current PIN'), findsOneWidget);
      expect(find.text('Enter current PIN'), findsOneWidget);
    });

    testWidgets('mismatch goes back to choosing the PIN', (tester) async {
      tall(tester);
      await openChange(tester);
      await type(tester, '1234');
      await type(tester, '5678');
      await tester.tap(find.bySemanticsLabel('Continue'));
      await tester.pumpAndSettle();
      await type(tester, '5679');

      expect(find.text('Choose a new PIN'), findsOneWidget);
      expect(
        find.text("PINs didn't match. Choose your PIN again."),
        findsOneWidget,
      );
      expect(await storage.verifyPin('1234'), isTrue); // unchanged
    });
  });
}
