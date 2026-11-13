import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lifeflow/data/models/asset.dart';
import 'package:lifeflow/features/services/add_edit_asset_screen.dart';
import 'package:lifeflow/features/services/add_edit_service_screen.dart';

import 'helpers/test_helpers.dart';

Asset _asset(int id, String name, AssetGroup group) => Asset()
  ..id = id
  ..name = name
  ..group = group
  ..createdAt = DateTime(2026)
  ..updatedAt = DateTime(2026);

void tallPhone(WidgetTester tester) {
  tester.view.physicalSize = const Size(411 * 3, 1600 * 3);
  tester.view.devicePixelRatio = 3;
  addTearDown(tester.view.reset);
}

void main() {
  group('AddEditAssetScreen', () {
    testWidgets('picking a type updates the preview', (tester) async {
      tallPhone(tester);
      await tester.pumpWidget(testApp(const AddEditAssetScreen()));
      await tester.pump();

      expect(find.text('Add Asset'), findsOneWidget);
      expect(find.text('Save Asset'), findsOneWidget);

      await tester.tap(find.text('Vehicle'));
      await tester.pumpAndSettle();
      // Preview subtitle + selected tile both say Vehicle.
      expect(find.text('Vehicle'), findsNWidgets(2));

      await tester.enterText(find.byType(TextFormField), 'Honda Civic');
      await tester.pump();
      expect(find.text('Honda Civic'), findsNWidgets(2)); // field + preview
    });

    testWidgets('name is required', (tester) async {
      tallPhone(tester);
      await tester.pumpWidget(testApp(const AddEditAssetScreen()));
      await tester.pump();
      await tester.tap(find.text('Save Asset'));
      await tester.pump();
      expect(find.byType(TextFormField), findsOneWidget);
      expect(
        find.descendant(
          of: find.byType(TextFormField),
          matching: find.byWidgetPredicate(
            (w) =>
                w is Text &&
                (w.data ?? '').isNotEmpty &&
                w.style?.color != null &&
                (w.data!.toLowerCase().contains('required') ||
                    w.data!.toLowerCase().contains('enter')),
          ),
        ),
        findsOneWidget,
      );
    });
  });

  group('AddEditServiceScreen', () {
    final assets = [
      _asset(1, 'Honda Civic', AssetGroup.vehicle),
      _asset(2, 'Living Room AC', AssetGroup.home),
    ];

    Widget app({int? assetId}) => testApp(
      AddEditServiceScreen(assetId: assetId, loadAssets: () async => assets),
    );

    testWidgets('suggestions follow the selected asset and fill the name', (
      tester,
    ) async {
      tallPhone(tester);
      await tester.pumpWidget(app(assetId: 1));
      await tester.pumpAndSettle();

      expect(find.text('Oil change'), findsOneWidget);
      await tester.tap(find.text('Oil change'));
      await tester.pump();
      expect(find.widgetWithText(TextFormField, 'Oil change'), findsOneWidget);

      await tester.tap(find.text('Living Room AC').first);
      await tester.pumpAndSettle();
      expect(find.text('AC cleaning'), findsOneWidget);
      expect(find.text('Tyre change'), findsNothing);
    });

    testWidgets('one-time hides the repeat choices', (tester) async {
      tallPhone(tester);
      await tester.pumpWidget(app());
      await tester.pumpAndSettle();

      expect(find.text('3 months'), findsOneWidget);
      await tester.ensureVisible(find.text('One-time'));
      await tester.tap(find.text('One-time'));
      await tester.pumpAndSettle();
      expect(find.text('3 months'), findsNothing);
    });

    testWidgets('no assets shows a way to add one', (tester) async {
      tallPhone(tester);
      await tester.pumpWidget(
        testApp(AddEditServiceScreen(loadAssets: () async => [])),
      );
      await tester.pumpAndSettle();
      expect(find.text('Add an asset first'), findsOneWidget);
      expect(find.text('Add Asset'), findsOneWidget);
    });
  });
}
