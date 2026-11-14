import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lifeflow/app/theme/lifeflow_theme.dart';
import 'package:lifeflow/data/models/bill.dart';
import 'package:lifeflow/features/bills/widgets/bill_parts.dart';

import 'helpers/test_helpers.dart';

Bill _bill(
  String name,
  DateTime due, {
  BillStatus status = BillStatus.pending,
  BillRecurrence recurrence = BillRecurrence.monthly,
  double amount = 450,
  String currency = 'AED',
  DateTime? paidAt,
}) => Bill()
  ..uid = name
  ..name = name
  ..amount = amount
  ..currency = currency
  ..categoryId = 1
  ..dueDate = due
  ..nextDueDate = due
  ..recurrence = recurrence
  ..status = status
  ..lastPaidAt = paidAt
  ..createdAt = due
  ..updatedAt = due;

Widget _host(Widget child, {double width = 411, double textScale = 1}) =>
    MaterialApp(
      theme: LifeFlowTheme.lightTheme,
      home: MediaQuery(
        data: MediaQueryData(
          size: Size(width, 1000),
          textScaler: TextScaler.linear(textScale),
        ),
        child: Scaffold(
          body: SingleChildScrollView(
            child: Center(
              child: SizedBox(width: width - 32, child: child),
            ),
          ),
        ),
      ),
    );

void main() {
  setUpAll(loadRealisticFont);
  final now = DateTime(2026, 11, 14, 10);
  final colors = LifeFlowPalette.billsLight;

  group('helpers', () {
    test('due labels', () {
      expect(billDueLabel(_bill('a', DateTime(2026, 11, 14)), now), (
        'Due today',
        BillTone.soon,
      ));
      expect(
        billDueLabel(_bill('a', DateTime(2026, 11, 15)), now).$1,
        'Tomorrow',
      );
      expect(billDueLabel(_bill('a', DateTime(2026, 11, 17)), now), (
        'In 3 days',
        BillTone.soon,
      ));
      expect(billDueLabel(_bill('a', DateTime(2026, 11, 24)), now), (
        'In 10 days',
        BillTone.calm,
      ));
      expect(
        billDueLabel(_bill('a', DateTime(2026, 12, 20)), now).$1,
        '20 Dec',
      );
      expect(billDueLabel(_bill('a', DateTime(2026, 11, 13)), now), (
        '1 day late',
        BillTone.late,
      ));
      expect(
        billDueLabel(
          _bill(
            'a',
            DateTime(2026, 11, 1),
            status: BillStatus.paid,
            paidAt: DateTime(2026, 11, 12),
          ),
          now,
        ),
        ('Paid 12 Nov', BillTone.paid),
      );
    });

    test('upcoming sections', () {
      final groups = groupUpcomingBills([
        _bill('today', DateTime(2026, 11, 14)),
        _bill('tomorrow', DateTime(2026, 11, 15)),
        _bill('week', DateTime(2026, 11, 20)),
        _bill('month', DateTime(2026, 11, 28)),
        _bill('dec', DateTime(2026, 12, 3)),
        _bill('dec2', DateTime(2026, 12, 9)),
        _bill('jan', DateTime(2027, 1, 2)),
      ], now);
      expect(groups.map((g) => g.$1), [
        'Today',
        'Tomorrow',
        'This week',
        'Later this month',
        'December',
        'January 2027',
      ]);
      expect(groups[4].$2.length, 2);
    });

    test('overdue and paid sections', () {
      final overdue = groupOverdueBills([
        _bill('old', DateTime(2026, 10, 1)),
        _bill('new', DateTime(2026, 11, 12)),
      ], now);
      expect(overdue.map((g) => g.$1), ['Late this week', 'Late for longer']);

      final paid = groupPaidBills([
        _bill('a', now, status: BillStatus.paid, paidAt: DateTime(2026, 11, 3)),
        _bill('b', now, status: BillStatus.paid, paidAt: DateTime(2026, 10, 3)),
      ]);
      expect(paid.map((g) => g.$1), ['November 2026', 'October 2026']);
    });

    test('totals skip other currencies; monthly cost', () {
      expect(
        billsTotal([
          _bill('a', now, amount: 100),
          _bill('b', now, amount: 50),
          _bill('c', now, amount: 999, currency: 'USD'),
        ], 'AED'),
        150,
      );
      expect(billPerMonth(1200, BillRecurrence.yearly), 100);
      expect(billPerMonth(300, BillRecurrence.everyThreeMonths), 100);
      expect(billPerMonth(300, BillRecurrence.oneTime), 0);
    });
  });

  testWidgets('a bill row shows its pill and pay button', (tester) async {
    var paid = 0;
    await tester.pumpWidget(
      _host(
        BillRow(
          bill: _bill('DEWA', DateTime(2026, 11, 16)),
          now: now,
          categoryName: 'Utilities',
          categoryIcon: Icons.bolt,
          categoryColor: Colors.orange,
          background: colors.card,
          onTap: () {},
          onPay: () => paid++,
        ),
      ),
    );
    expect(find.text('DEWA'), findsOneWidget);
    expect(find.text('In 2 days'), findsOneWidget);
    await tester.tap(find.byIcon(Icons.check_rounded));
    await tester.pumpAndSettle();
    expect(paid, 1);
  });

  testWidgets('bill parts fit on small phones with large text', (tester) async {
    final long = _bill(
      'Emirates NBD credit card monthly statement payment',
      DateTime(2026, 11, 16),
      amount: 98765.43,
      recurrence: BillRecurrence.everyThreeMonths,
    );
    for (final width in [320.0, 360.0]) {
      for (final scale in [1.0, 1.3]) {
        await tester.pumpWidget(
          _host(
            Column(
              children: [
                BillsHero(
                  label: 'To pay',
                  total: 987654.32,
                  currencyCode: 'AED',
                  tone: Colors.orange,
                  facts: const ['12 bills', '+3 in other currencies'],
                  footer: 'Next: ${long.name} · Tomorrow',
                  colors: colors,
                ),
                BillGroupCard(
                  title: 'Later this month',
                  bills: [long, long],
                  colors: colors,
                  rowBuilder: (b) => BillRow(
                    bill: b,
                    now: now,
                    categoryName: 'Children education and school fees',
                    categoryIcon: Icons.school,
                    categoryColor: Colors.indigo,
                    background: colors.card,
                    accountName: 'Emirates NBD Platinum Credit Card',
                    showCurrencyCode: true,
                    onTap: () {},
                    onPay: () {},
                  ),
                ),
                BillDetailHero(
                  bill: long,
                  now: now,
                  categoryIcon: Icons.school,
                  categoryColor: Colors.indigo,
                ),
                BillPreviewCard(
                  name: long.name,
                  amount: long.amount,
                  currency: 'AED',
                  recurrence: long.recurrence,
                  dueDate: long.nextDueDate,
                  categoryName: 'Education',
                  categoryIcon: Icons.school,
                  categoryColor: Colors.indigo,
                  colors: colors,
                ),
                const BillsEmptyState(
                  icon: Icons.event_available_rounded,
                  tone: Colors.orange,
                  title: 'No bills coming up',
                  message: 'Add rent, utilities or subscriptions.',
                ),
              ],
            ),
            width: width,
            textScale: scale,
          ),
        );
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull, reason: '$width @ $scale');
      }
    }
  });
}
