// Smoke test: verifies that key screen widgets build without throwing.
// For full coverage see test/unit/, test/controllers/, test/widget/, test/integration/.

import 'package:flutter_test/flutter_test.dart';
import 'package:lifeflow/features/tasks/tasks_controller.dart';
import 'package:lifeflow/features/bills/bills_controller.dart';
import 'package:lifeflow/features/accounts/accounts_controller.dart';
import 'package:lifeflow/features/tasks/tasks_screen.dart';
import 'package:lifeflow/features/bills/bills_screen.dart';
import 'package:lifeflow/features/accounts/accounts_screen.dart';
import 'widget/helpers/test_helpers.dart';

void main() {
  testWidgets('TasksScreen builds without error', (tester) async {
    await tester.pumpWidget(
      testApp(const TasksScreen(), overrides: [tasksOverride(TasksState())]),
    );
    await tester.pump();
    expect(find.byType(TasksScreen), findsOneWidget);
  });

  testWidgets('BillsScreen builds without error', (tester) async {
    await tester.pumpWidget(
      testApp(const BillsScreen(), overrides: [billsOverride(BillsState())]),
    );
    await tester.pump();
    expect(find.byType(BillsScreen), findsOneWidget);
  });

  testWidgets('AccountsScreen builds without error', (tester) async {
    await tester.pumpWidget(
      testApp(
        const AccountsScreen(),
        overrides: [accountsOverride(const AccountsState())],
      ),
    );
    await tester.pump();
    expect(find.byType(AccountsScreen), findsOneWidget);
  });
}
