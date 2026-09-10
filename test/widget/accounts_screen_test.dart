import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lifeflow/features/accounts/accounts_screen.dart';
import 'package:lifeflow/features/accounts/accounts_controller.dart';
import 'package:lifeflow/data/models/account.dart';
import 'helpers/test_helpers.dart';

void main() {
  group('AccountsScreen', () {
    testWidgets('renders without crashing', (tester) async {
      await tester.pumpWidget(
        testApp(
          const AccountsScreen(),
          overrides: [accountsOverride(const AccountsState())],
        ),
      );
      await tester.pump();
      expect(find.byType(AccountsScreen), findsOneWidget);
    });

    testWidgets('shows "My Accounts" in app bar', (tester) async {
      await tester.pumpWidget(
        testApp(
          const AccountsScreen(),
          overrides: [accountsOverride(const AccountsState())],
        ),
      );
      await tester.pump();
      expect(find.text('My Accounts'), findsOneWidget);
    });

    testWidgets('shows loading indicator when isLoading', (tester) async {
      await tester.pumpWidget(
        testApp(
          const AccountsScreen(),
          overrides: [accountsOverride(const AccountsState(isLoading: true))],
        ),
      );
      await tester.pump();
      expect(find.byType(CircularProgressIndicator), findsWidgets);
    });

    testWidgets('displays account name when accounts are loaded', (tester) async {
      final account = makeAccount(name: 'Savings Account');
      await tester.pumpWidget(
        testApp(
          const AccountsScreen(),
          overrides: [
            accountsOverride(AccountsState(accounts: [account], balances: {})),
          ],
        ),
      );
      await tester.pump();
      expect(find.text('Savings Account'), findsOneWidget);
    });

    testWidgets('shows multiple accounts', (tester) async {
      final bank = makeAccount(id: 1, name: 'Bank Account');
      final savings = makeAccount(id: 2, name: 'Savings');
      await tester.pumpWidget(
        testApp(
          const AccountsScreen(),
          overrides: [
            accountsOverride(AccountsState(accounts: [bank, savings])),
          ],
        ),
      );
      await tester.pump();
      expect(find.text('Bank Account'), findsWidgets);
      expect(find.text('Savings'), findsWidgets);
    });

    testWidgets('credit card account is displayed', (tester) async {
      final credit = makeAccount(id: 3, name: 'Visa Card', type: AccountType.creditCard);
      await tester.pumpWidget(
        testApp(
          const AccountsScreen(),
          overrides: [
            accountsOverride(AccountsState(accounts: [credit])),
          ],
        ),
      );
      await tester.pump();
      expect(find.text('Visa Card'), findsOneWidget);
    });

    testWidgets('long-press on an account card offers "View History"', (
      tester,
    ) async {
      final account = makeAccount(name: 'Main Bank');
      await tester.pumpWidget(
        testApp(
          const AccountsScreen(),
          overrides: [
            accountsOverride(
              AccountsState(accounts: [account], balances: {1: 500}),
            ),
          ],
        ),
      );
      await tester.pump();

      await tester.longPress(find.text('Main Bank'));
      await tester.pumpAndSettle();

      expect(find.text('View History'), findsOneWidget);
      expect(find.text('Edit Account'), findsOneWidget);
    });
  });
}
