import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lifeflow/app/theme/lifeflow_theme.dart';
import 'package:lifeflow/data/models/asset.dart';
import 'package:lifeflow/data/models/bill.dart';
import 'package:lifeflow/data/models/service_record.dart';
import 'package:lifeflow/features/dashboard/dashboard_conroller.dart';
import 'package:lifeflow/features/dashboard/widgets/dashboard_panel.dart';

import 'helpers/test_helpers.dart';

final _now = DateTime(2026, 11, 14, 15, 30);

Bill _bill(
  String name,
  DateTime due, {
  BillStatus status = BillStatus.pending,
}) => Bill()
  ..uid = name
  ..name = name
  ..amount = 1234.5
  ..currency = 'AED'
  ..categoryId = 1
  ..dueDate = due
  ..nextDueDate = due
  ..recurrence = BillRecurrence.values.first
  ..status = status
  ..createdAt = _now
  ..updatedAt = _now;

ServiceRecord _service(String type, DateTime? next) => ServiceRecord()
  ..uid = type
  ..assetId = 1
  ..serviceType = type
  ..lastServiceDate = DateTime(2026, 5, 1)
  ..intervalDays = 180
  ..nextDueDate = next
  ..createdAt = _now
  ..updatedAt = _now;

Widget _host(Widget child, {double width = 411, double textScale = 1}) =>
    MaterialApp(
      theme: LifeFlowTheme.lightTheme,
      home: MediaQuery(
        data: MediaQueryData(
          size: Size(width, 900),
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
  final colors = LifeFlowPalette.dashboardLight;

  group('dueLabel', () {
    test('counts calendar days, not 24-hour blocks', () {
      expect(dueLabel(DateTime(2026, 11, 15, 1), _now).$1, 'Due tomorrow');
      expect(dueLabel(DateTime(2026, 11, 14), _now).$1, 'Due today');
      expect(dueLabel(DateTime(2026, 11, 13, 23), _now).$1, 'Overdue by 1 day');
      expect(dueLabel(DateTime(2026, 11, 10), _now).$1, 'Overdue by 4 days');
      expect(dueLabel(DateTime(2026, 11, 20), _now).$1, 'Due in 6 days');
    });

    test('tones', () {
      expect(dueLabel(DateTime(2026, 11, 13), _now).$2, DueTone.overdue);
      expect(dueLabel(DateTime(2026, 11, 14), _now).$2, DueTone.today);
      expect(dueLabel(DateTime(2026, 11, 17), _now).$2, DueTone.soon);
      expect(dueLabel(DateTime(2026, 11, 18), _now).$2, DueTone.later);
    });
  });

  group('dashboardBillsDue', () {
    test('includes overdue and due-today bills, excludes paid and later', () {
      final bills = [
        _bill('later', DateTime(2026, 11, 22)),
        _bill('week end', DateTime(2026, 11, 21, 23)),
        _bill('today midnight', DateTime(2026, 11, 14)),
        _bill('overdue', DateTime(2026, 11, 2)),
        _bill('paid', DateTime(2026, 11, 15), status: BillStatus.paid),
      ];
      expect(dashboardBillsDue(bills, _now).map((b) => b.name), [
        'today midnight',
        'week end',
        'overdue',
      ]);
    });
  });

  group('dashboardServicesDue', () {
    test('includes overdue, skips one-time and far-off services', () {
      final services = [
        _service('far', DateTime(2026, 12, 20)),
        _service('one-time', null),
        _service('soon', DateTime(2026, 11, 30)),
        _service('overdue', DateTime(2026, 10, 1)),
        _service('today', DateTime(2026, 11, 14)),
      ];
      expect(dashboardServicesDue(services, _now).map((s) => s.serviceType), [
        'today',
        'soon',
        'overdue',
      ]);
    });
  });

  testWidgets('panel shows rows with a count, or the empty line', (
    tester,
  ) async {
    var seeAll = 0;
    var added = 0;
    Widget panel(List<Widget> rows) => DashboardPanel(
      title: 'Upcoming bills',
      subtitle: 'Overdue and next 7 days',
      icon: Icons.receipt_long_rounded,
      color: Colors.orange,
      colors: colors,
      onSeeAll: () => seeAll++,
      empty: DashboardEmptyRow(
        icon: Icons.event_available_rounded,
        text: 'No bills due this week',
        color: Colors.orange,
        actionLabel: 'Add bill',
        onAction: () => added++,
      ),
      rows: rows,
    );

    await tester.pumpWidget(_host(panel(const [])));
    await tester.pumpAndSettle();
    expect(find.text('No bills due this week'), findsOneWidget);
    await tester.tap(find.text('Add bill'));
    expect(added, 1);

    await tester.pumpWidget(
      _host(
        panel([
          DashboardBillRow(
            bill: _bill('Rent', DateTime(2026, 11, 10)),
            now: _now,
          ),
          DashboardBillRow(
            bill: _bill('DEWA', DateTime(2026, 11, 16)),
            now: _now,
          ),
        ]),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('2'), findsOneWidget, reason: 'count bubble');
    expect(find.text('Overdue by 4 days'), findsOneWidget);
    expect(find.text('Due in 2 days'), findsOneWidget);
    await tester.tap(find.text('See all'));
    expect(seeAll, 1);
  });

  testWidgets('rows fit on small phones with large text', (tester) async {
    final asset = Asset()
      ..id = 1
      ..name = 'Toyota Land Cruiser 2019 family car'
      ..group = AssetGroup.vehicle
      ..createdAt = _now
      ..updatedAt = _now;
    for (final width in [320.0, 360.0]) {
      for (final scale in [1.0, 1.3, 1.5]) {
        await tester.pumpWidget(
          _host(
            Column(
              children: [
                DashboardPanel(
                  title: 'Service reminders',
                  subtitle: 'Overdue and next 30 days',
                  icon: Icons.build_rounded,
                  color: Colors.purple,
                  colors: colors,
                  onSeeAll: () {},
                  empty: const SizedBox(),
                  rows: [
                    DashboardServiceRow(
                      service: _service(
                        'Full engine service and oil change',
                        DateTime(2026, 11, 2),
                      ),
                      asset: asset,
                      assetName: asset.name,
                      now: _now,
                    ),
                  ],
                ),
                DashboardPanel(
                  title: 'Upcoming bills',
                  subtitle: 'Overdue and next 7 days',
                  icon: Icons.receipt_long_rounded,
                  color: Colors.orange,
                  colors: colors,
                  onSeeAll: () {},
                  empty: const SizedBox(),
                  rows: [
                    DashboardBillRow(
                      bill: _bill(
                        'Children school fees second term',
                        DateTime(2026, 11, 2),
                      )..amount = 98765432.1,
                      now: _now,
                    ),
                  ],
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

  testWidgets('long panels show 3 rows, then expand and collapse', (
    tester,
  ) async {
    await tester.pumpWidget(
      _host(
        DashboardPanel(
          title: 'Upcoming bills',
          subtitle: 'Next 7 days',
          icon: Icons.receipt_long_rounded,
          color: Colors.orange,
          colors: colors,
          empty: const SizedBox(),
          rows: [
            for (var i = 1; i <= 7; i++)
              DashboardBillRow(
                bill: _bill('Bill $i', DateTime(2026, 11, 14 + i)),
                now: _now,
              ),
          ],
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.byType(DashboardBillRow), findsNWidgets(3));
    expect(find.text('7'), findsOneWidget, reason: 'count shows all');

    await tester.tap(find.text('Show 4 more'));
    await tester.pumpAndSettle();
    expect(find.byType(DashboardBillRow), findsNWidgets(7));

    await tester.tap(find.text('Show less'));
    await tester.pumpAndSettle();
    expect(find.byType(DashboardBillRow), findsNWidgets(3));
  });
}
