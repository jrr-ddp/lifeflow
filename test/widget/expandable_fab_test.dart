import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lifeflow/core/widgets/expandable_fab.dart';

import 'helpers/test_helpers.dart';

Widget _host(List<FABMenuItem> items) => testApp(
      Scaffold(
        floatingActionButton: ExpandableFAB(items: items),
      ),
    );

List<FABMenuItem> _items(List<String> taps) => [
      FABMenuItem(
        label: 'Add Expense',
        icon: Icons.attach_money,
        color: Colors.green,
        onTap: () async => taps.add('expense'),
      ),
      FABMenuItem(
        label: 'Add Task',
        icon: Icons.check_circle,
        color: Colors.blue,
        onTap: () async => taps.add('task'),
      ),
    ];

void main() {
  group('ExpandableFAB', () {
    testWidgets('starts collapsed showing the Quick Add label and add icon', (
      tester,
    ) async {
      await tester.pumpWidget(_host(_items([])));

      expect(find.text('Quick Add'), findsOneWidget);
      expect(find.text('Close'), findsNothing);
      expect(find.byIcon(Icons.add), findsOneWidget);
      expect(find.byIcon(Icons.close), findsNothing);
      // Sheet content isn't in the tree until opened.
      expect(find.text('Add Expense'), findsNothing);
    });

    testWidgets('tapping the main FAB opens the sheet with the child actions', (
      tester,
    ) async {
      await tester.pumpWidget(_host(_items([])));

      await tester.tap(find.text('Quick Add'));
      await tester.pumpAndSettle();

      // Main button flips to the "Close" state. The sheet header also has
      // its own close (X) icon button, so two close icons are expected.
      expect(find.text('Close'), findsOneWidget);
      expect(find.byIcon(Icons.close), findsNWidgets(2));

      // Sheet is open: its own header reads "Quick Add" and both actions
      // are present and tappable.
      expect(find.text('Quick Add'), findsOneWidget);
      expect(find.text('Add Expense'), findsOneWidget);
      expect(find.text('Add Task'), findsOneWidget);
    });

    testWidgets('tapping a child action invokes its callback and closes the sheet', (
      tester,
    ) async {
      final taps = <String>[];
      await tester.pumpWidget(_host(_items(taps)));

      await tester.tap(find.text('Quick Add'));
      await tester.pumpAndSettle();

      await tester.tap(find.text('Add Expense'));
      // Sheet pops immediately; the item's onTap fires after a short delay
      // so the two transitions don't visually collide.
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 250));
      await tester.pumpAndSettle();

      expect(taps, ['expense']);
      // Sheet content is gone and the FAB is back to its collapsed state.
      expect(find.text('Add Expense'), findsNothing);
      expect(find.text('Add Task'), findsNothing);
      expect(find.text('Quick Add'), findsOneWidget);
      expect(find.byIcon(Icons.add), findsOneWidget);
    });

    testWidgets('tapping the backdrop scrim dismisses the sheet without a callback', (
      tester,
    ) async {
      final taps = <String>[];
      await tester.pumpWidget(_host(_items(taps)));

      await tester.tap(find.text('Quick Add'));
      await tester.pumpAndSettle();
      expect(find.text('Add Expense'), findsOneWidget);

      // Tap far above the bottom sheet, on the modal barrier it supplies.
      await tester.tapAt(const Offset(20, 20));
      await tester.pumpAndSettle();

      expect(taps, isEmpty);
      expect(find.text('Add Expense'), findsNothing);
      expect(find.text('Quick Add'), findsOneWidget);
      expect(find.byIcon(Icons.add), findsOneWidget);
      expect(find.byIcon(Icons.close), findsNothing);
    });
  });
}
