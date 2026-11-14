import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lifeflow/app/theme/lifeflow_theme.dart';
import 'package:lifeflow/features/dashboard/widgets/cash_flow_card.dart';

import 'helpers/test_helpers.dart';

Widget _host(Widget child, {double width = 411, double textScale = 1}) =>
    MaterialApp(
      theme: LifeFlowTheme.lightTheme,
      home: MediaQuery(
        data: MediaQueryData(
          size: Size(width, 800),
          textScaler: TextScaler.linear(textScale),
        ),
        child: Scaffold(
          body: Center(
            child: SizedBox(width: width - 32, child: child),
          ),
        ),
      ),
    );

void main() {
  setUpAll(loadRealisticFont);
  final colors = LifeFlowPalette.dashboardLight;

  group('CashFlowStatus', () {
    test('nothing recorded', () {
      final s = CashFlowStatus.of(income: 0, expense: 0);
      expect(s.text, 'Nothing recorded yet');
      expect(s.tone, CashFlowTone.neutral);
      expect(s.spentShare, isNull);
    });

    test('spending with no income', () {
      final s = CashFlowStatus.of(income: 0, expense: 50);
      expect(s.text, 'No income recorded yet');
      expect(s.tone, CashFlowTone.warning);
    });

    test('saving part of income', () {
      final s = CashFlowStatus.of(income: 1000, expense: 770);
      expect(s.text, 'Saved 23% of income');
      expect(s.tone, CashFlowTone.good);
      expect(s.spentShare, closeTo(0.77, 1e-9));
    });

    test('close to spending everything is a warning', () {
      final s = CashFlowStatus.of(income: 1000, expense: 950);
      expect(s.text, 'Saved 5% of income');
      expect(s.tone, CashFlowTone.warning);
    });

    test('spent exactly the income', () {
      final s = CashFlowStatus.of(income: 1000, expense: 1000);
      expect(s.text, 'Spent all your income');
      expect(s.tone, CashFlowTone.warning);
    });

    test('overspending', () {
      final s = CashFlowStatus.of(income: 1000, expense: 1250);
      expect(s.text, 'Spent 25% more than income');
      expect(s.tone, CashFlowTone.bad);
    });
  });

  testWidgets('each part opens its own place', (tester) async {
    final taps = <String>[];
    await tester.pumpWidget(
      _host(
        CashFlowCard(
          currency: 'USD',
          income: 1000,
          expense: 770,
          balance: 230,
          colors: colors,
          onIncomeTap: () => taps.add('income'),
          onExpenseTap: () => taps.add('expense'),
          onBalanceTap: () => taps.add('balance'),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Saved 23% of income'), findsOneWidget);
    await tester.tap(find.text('Income'));
    await tester.tap(find.text('Expense'));
    await tester.tap(find.text('THIS MONTH\'S BALANCE'));
    expect(taps, ['income', 'expense', 'balance']);
  });

  testWidgets('a negative balance shows a minus sign', (tester) async {
    await tester.pumpWidget(
      _host(
        CashFlowCard(
          currency: 'USD',
          income: 1000,
          expense: 1250,
          balance: -250,
          colors: colors,
          onIncomeTap: () {},
          onExpenseTap: () {},
          onBalanceTap: () {},
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('−'), findsOneWidget);
    expect(find.text('Spent 25% more than income'), findsOneWidget);
  });

  testWidgets('big amounts fit on small phones with large text', (
    tester,
  ) async {
    for (final currency in ['AED', 'USD', 'INR']) {
      for (final width in [320.0, 360.0]) {
        for (final scale in [1.0, 1.3, 1.5]) {
          await tester.pumpWidget(
            _host(
              CashFlowCard(
                currency: currency,
                income: 12345678.9,
                expense: 98765432.1,
                balance: -86419753.2,
                colors: colors,
                onIncomeTap: () {},
                onExpenseTap: () {},
                onBalanceTap: () {},
              ),
              width: width,
              textScale: scale,
            ),
          );
          await tester.pumpAndSettle();
          expect(
            tester.takeException(),
            isNull,
            reason: '$currency $width @ $scale',
          );
        }
      }
    }
  });
}
