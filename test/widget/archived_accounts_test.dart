import 'package:flutter_test/flutter_test.dart';
import 'package:lifeflow/features/accounts/accounts_controller.dart';
import 'package:lifeflow/features/accounts/accounts_screen.dart';
import 'package:lifeflow/features/accounts/archived_accounts_screen.dart';

import 'helpers/test_helpers.dart';

void main() {
  final active = makeAccount(id: 1, name: 'Main Bank');
  final old = makeAccount(id: 2, name: 'Old Card')
    ..isArchived = true
    ..archivedAt = DateTime(2026, 11, 2);

  testWidgets('My Accounts shows the archived button with a count', (
    tester,
  ) async {
    await tester.pumpWidget(
      testApp(
        const AccountsScreen(),
        overrides: [
          accountsOverride(AccountsState(accounts: [active], archived: [old])),
        ],
      ),
    );
    await tester.pump();
    expect(find.byTooltip('Archived accounts'), findsOneWidget);

    await tester.tap(find.byTooltip('Archived accounts'));
    await tester.pumpAndSettle();
    expect(find.byType(ArchivedAccountsScreen), findsOneWidget);
    expect(find.text('Old Card'), findsOneWidget);
    expect(find.text('Restore'), findsOneWidget);
  });

  testWidgets('no archived button when nothing is archived', (tester) async {
    await tester.pumpWidget(
      testApp(
        const AccountsScreen(),
        overrides: [
          accountsOverride(AccountsState(accounts: [active])),
        ],
      ),
    );
    await tester.pump();
    expect(find.byTooltip('Archived accounts'), findsNothing);
  });

  testWidgets('empty page still offers the archived accounts', (tester) async {
    await tester.pumpWidget(
      testApp(
        const AccountsScreen(),
        overrides: [
          accountsOverride(AccountsState(archived: [old])),
        ],
      ),
    );
    await tester.pump();
    expect(find.text('View archived accounts (1)'), findsOneWidget);
  });

  testWidgets('archiving asks first', (tester) async {
    await tester.pumpWidget(
      testApp(
        const AccountsScreen(),
        overrides: [
          accountsOverride(AccountsState(accounts: [active])),
        ],
      ),
    );
    await tester.pump();
    await tester.tap(find.byTooltip('More options'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Archive Account'));
    await tester.pumpAndSettle();
    expect(find.text('Archive Main Bank?'), findsOneWidget);
    await tester.tap(find.text('Archive'));
    await tester.pumpAndSettle();
    expect(find.text('Main Bank archived'), findsOneWidget);
    expect(find.text('Undo'), findsOneWidget);

    // Closes on its own (a snackbar with an action used to stay forever).
    await tester.pump(const Duration(seconds: 6));
    await tester.pumpAndSettle();
    expect(find.text('Main Bank archived'), findsNothing);
  });
}
