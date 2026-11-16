import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lifeflow/data/models/account.dart';
import 'package:lifeflow/features/accounts/account_history_controller.dart';
import 'package:lifeflow/features/accounts/account_history_entry.dart';
import 'package:lifeflow/features/accounts/account_history_screen.dart';

import 'helpers/test_helpers.dart';

AccountHistoryEntry _entry({
  required DateTime date,
  required AccountHistoryKind kind,
  required String title,
  required double amount,
  required double balance,
  String? note,
  int? categoryId,
}) {
  final inflow =
      kind == AccountHistoryKind.income ||
      kind == AccountHistoryKind.transferIn;
  return AccountHistoryEntry(
    date: date,
    kind: kind,
    source: AccountHistorySource.transaction,
    sourceId: date.day,
    title: title,
    note: note,
    currency: 'AED',
    amount: amount,
    isInflow: inflow,
    signedDelta: inflow ? amount : -amount,
    countedInBalance: true,
    runningBalance: balance,
    categoryId: categoryId,
    categoryIconKey: categoryId == null ? null : 'fastfood',
  );
}

void main() {
  setUpAll(loadRealisticFont);

  final account = makeAccount(id: 1, name: 'Emirates NBD');
  final entries = [
    _entry(
      date: DateTime(2026, 11, 14),
      kind: AccountHistoryKind.expense,
      title: 'Food & Dining',
      amount: 44.10,
      balance: 955.90,
      note: 'Lunch with team',
      categoryId: 3,
    ),
    _entry(
      date: DateTime(2026, 11, 2),
      kind: AccountHistoryKind.income,
      title: 'Salary',
      amount: 1000,
      balance: 1000,
      categoryId: 5,
    ),
    _entry(
      date: DateTime(2026, 10, 20),
      kind: AccountHistoryKind.transferOut,
      title: 'Transfer to Cash',
      amount: 50,
      balance: 0,
    ),
  ];

  Widget app({Size size = const Size(411, 860), double scale = 1}) =>
      ProviderScope(
        overrides: [
          accountHistoryProvider(1).overrideWith((ref) async => entries),
        ],
        child: MaterialApp(
          home: MediaQuery(
            data: MediaQueryData(
              size: size,
              textScaler: TextScaler.linear(scale),
            ),
            child: AccountHistoryScreen(account: account),
          ),
        ),
      );

  testWidgets('shows balance, month groups and rows', (tester) async {
    await tester.pumpWidget(app());
    await tester.pumpAndSettle();

    expect(find.text('Current balance'), findsOneWidget);
    expect(find.text('November 2026'), findsOneWidget);
    expect(find.text('October 2026'), findsOneWidget);
    expect(find.text('Food & Dining'), findsOneWidget);
    expect(find.text('Salary'), findsOneWidget);
  });

  testWidgets('filter and search narrow the list', (tester) async {
    await tester.pumpWidget(app());
    await tester.pumpAndSettle();

    await tester.tap(find.text('In'));
    await tester.pumpAndSettle();
    expect(find.text('Salary'), findsOneWidget);
    expect(find.text('Food & Dining'), findsNothing);

    await tester.tap(find.text('All'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField), 'lunch');
    await tester.pumpAndSettle();
    expect(find.text('Food & Dining'), findsOneWidget);
    expect(find.text('Salary'), findsNothing);

    await tester.enterText(find.byType(TextField), 'zzz');
    await tester.pumpAndSettle();
    expect(find.text('Nothing matches'), findsOneWidget);
  });

  testWidgets('fits a small phone with large text', (tester) async {
    tester.view.physicalSize = const Size(320, 568);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(app(size: const Size(320, 568), scale: 1.3));
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
  });

  testWidgets('credit cards say Payments / Charges', (tester) async {
    final card = makeAccount(
      id: 1,
      name: 'Visa',
      type: AccountType.creditCard,
    );
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          accountHistoryProvider(1).overrideWith((ref) async => entries),
        ],
        child: MaterialApp(home: AccountHistoryScreen(account: card)),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('Currently owed'), findsOneWidget);
    expect(find.text('Payments'), findsWidgets);
    expect(find.text('Charges'), findsWidgets);
  });
}
