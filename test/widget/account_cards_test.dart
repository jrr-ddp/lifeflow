import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lifeflow/data/models/account.dart';
import 'package:lifeflow/features/accounts/accounts_controller.dart';
import 'package:lifeflow/features/accounts/accounts_screen.dart';
import 'package:lifeflow/features/accounts/widgets/account_card.dart';

import 'helpers/test_helpers.dart';

void main() {
  testWidgets('card shows the masked number, never more digits', (
    tester,
  ) async {
    final visa = makeAccount(
      id: 1,
      name: 'Visa Platinum',
      type: AccountType.creditCard,
    )..lastDigits = '4821';
    await tester.pumpWidget(
      testApp(
        Center(
          child: SizedBox(
            width: 340,
            child: AccountCardFace.fromAccount(visa, balance: 1200),
          ),
        ),
      ),
    );
    expect(find.text('••••  ••••  ••••  4821'), findsOneWidget);
    expect(find.text('Visa Platinum'), findsOneWidget);
    expect(find.text('Owed'), findsOneWidget);
  });

  testWidgets('swiping to the next card switches the details below', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(411 * 3, 900 * 3);
    tester.view.devicePixelRatio = 3;
    addTearDown(tester.view.reset);

    final bank = makeAccount(id: 1, name: 'Main Bank');
    final card = makeAccount(
      id: 2,
      name: 'Visa Card',
      type: AccountType.creditCard,
    )..creditLimit = 10000;

    await tester.pumpWidget(
      testApp(
        const AccountsScreen(),
        overrides: [
          accountsOverride(
            AccountsState(accounts: [bank, card], balances: {1: 5000, 2: 2500}),
          ),
        ],
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('1 of 2'), findsOneWidget);
    expect(find.text('Money out'), findsOneWidget);
    expect(find.text('Credit used'), findsNothing);

    await tester.fling(find.byType(PageView), const Offset(-300, 0), 1500);
    await tester.pumpAndSettle();

    expect(find.text('2 of 2'), findsOneWidget);
    expect(find.text('Spent on card'), findsOneWidget);
    expect(find.text('Credit used'), findsOneWidget);
    expect(find.text('25%'), findsOneWidget);
  });
}
