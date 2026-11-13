import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lifeflow/features/settings/export_data_screen.dart';
import 'package:lifeflow/services/csv_export_service.dart';

import 'helpers/test_helpers.dart';

void main() {
  final now = DateTime.now();
  final lastYear = DateTime(now.year - 1, 3, 3);

  Widget app() => testApp(
    ExportDataScreen(
      loadDates: () async => {
        ExportDataType.transactions: [now, now, lastYear],
        ExportDataType.bills: [now],
        ExportDataType.tasks: [lastYear],
        ExportDataType.services: [],
      },
    ),
  );

  void tall(WidgetTester tester) {
    tester.view.physicalSize = const Size(411 * 3, 1400 * 3);
    tester.view.devicePixelRatio = 3;
    addTearDown(tester.view.reset);
  }

  testWidgets('shows row counts and a ZIP for several types', (tester) async {
    tall(tester);
    await tester.pumpWidget(app());
    await tester.pumpAndSettle();

    expect(find.text('3 rows'), findsOneWidget); // transactions
    expect(find.text('5 rows'), findsOneWidget); // hero total
    expect(find.text('Export ZIP (4 files)'), findsOneWidget);
  });

  testWidgets('period changes the counts', (tester) async {
    tall(tester);
    await tester.pumpWidget(app());
    await tester.pumpAndSettle();

    await tester.tap(find.text('${now.year}'));
    await tester.pumpAndSettle();
    expect(find.text('2 rows'), findsOneWidget); // transactions this year
    expect(find.text('3 rows'), findsOneWidget); // hero total
  });

  testWidgets('one type exports a single CSV; none disables export', (
    tester,
  ) async {
    tall(tester);
    await tester.pumpWidget(app());
    await tester.pumpAndSettle();

    await tester.tap(find.text('Clear'));
    await tester.pumpAndSettle();
    expect(find.text('Choose what to export'), findsOneWidget);

    await tester.tap(find.text('Bills'));
    await tester.pumpAndSettle();
    expect(find.text('Export CSV'), findsOneWidget);
  });
}
