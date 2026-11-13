// Widget-level smoke tests for lib/features/categories/categories_screen.dart.
//
// Architecture note: unlike most screens in this app, CategoriesScreen has no
// StateNotifier controller to override in tests — both
// _CategoriesScreenState and _AddEditCategoryScreenState instantiate
// `CategoryRepository()` directly, and CategoryRepository reads/writes via
// `IsarService.db`, a static getter against a real (not injected) Isar
// instance. This repo has no in-memory-Isar test harness (see the "Known
// infrastructure gap" row in docs/money-category-change-checklist.md), so in
// the test environment `IsarService.db` throws a StateError (Isar was never
// opened) every time the repository is touched.
//
// These tests lean into that: `_loadCategories` and `_save` both already
// wrap their repository calls in try/catch, so the screens degrade
// gracefully (empty state / snackbar) instead of crashing. That graceful
// degradation is itself what's under test here, alongside the pieces of the
// screens (form validation, icon picker, premium gating, prefill) that don't
// require a working repository at all.
//
// What's deliberately NOT covered: the actual create/edit/delete/reorder
// round-trip through CategoryRepository and Isar (rendering a populated
// category list, tapping Edit/Delete on a real tile, confirming a delete
// dialog's effect on the list). None of that is reachable without either
// modifying production code to inject the repository, or standing up a real
// in-memory Isar instance in tests -- neither of which exists today. See the
// task report for details.

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lifeflow/data/models/category.dart';
import 'package:lifeflow/features/categories/categories_screen.dart';
import 'package:lifeflow/providers/premium_status_provider.dart';
import 'helpers/test_helpers.dart';

Category _makeCategory({
  int id = 1,
  String name = 'Groceries',
  String iconKey = 'shopping_cart',
  bool isCustom = true,
  bool isFavorite = false,
}) {
  final cat = Category()
    ..id = id
    ..name = name
    ..iconKey = iconKey
    ..type = CategoryType.money
    ..isCustom = isCustom
    ..isFavorite = isFavorite
    ..createdAt = DateTime.now()
    ..updatedAt = DateTime.now();
  return cat;
}

const _fullAccess = PremiumStatus(
  isPremium: true,
  isInTrial: false,
  isPromoActive: false,
  trialDaysLeft: 0,
);

void main() {
  group('CategoriesScreen', () {
    testWidgets('shows a loading indicator on the first frame', (tester) async {
      await tester.pumpWidget(testApp(const CategoriesScreen()));
      // No further pump() yet: initState has kicked off _loadCategories()
      // but the repository call hasn't been given a chance to fail yet.
      expect(find.byType(CircularProgressIndicator), findsOneWidget);
    });

    testWidgets('renders app bar and an empty custom-categories state once the '
        'repository call fails (no Isar opened in tests)', (tester) async {
      await tester.pumpWidget(testApp(const CategoriesScreen()));
      await tester.pump(); // let the caught repository error settle

      expect(find.text('Manage Categories'), findsOneWidget);
      // Repository threw before returning any categories, so there are no
      // Built-in / Starred sections, and the custom section falls back to
      // its empty state.
      expect(find.text('Built-in'), findsNothing);
      expect(find.text('Starred'), findsNothing);
      expect(find.text('No custom categories yet'), findsOneWidget);
      expect(find.byType(CircularProgressIndicator), findsNothing);
    });

    testWidgets('Add Category button is shown once loaded', (tester) async {
      await tester.pumpWidget(testApp(const CategoriesScreen()));
      await tester.pump();

      expect(find.text('Add Category'), findsOneWidget);
    });

    testWidgets(
      'tapping Add navigates to /upgrade for a free (non-premium) user',
      (tester) async {
        await tester.pumpWidget(
          testAppWithUpgradeRoute(
            const CategoriesScreen(),
            overrides: [premiumOverride(const PremiumStatus.free())],
          ),
        );
        await tester.pump();

        await tester.tap(find.text('Add Category'));
        await tester.pumpAndSettle();

        expect(find.text('Upgrade Screen'), findsOneWidget);
      },
    );

    testWidgets(
      'tapping Add opens AddEditCategoryScreen for a user with full access',
      (tester) async {
        await tester.pumpWidget(
          testApp(
            const CategoriesScreen(),
            overrides: [premiumOverride(_fullAccess)],
          ),
        );
        await tester.pump();

        await tester.tap(find.text('Add Category'));
        await tester.pumpAndSettle();

        expect(find.byType(AddEditCategoryScreen), findsOneWidget);
        expect(find.text('Add Category'), findsOneWidget);
      },
    );
  });

  group('CategoriesScreen with categories', () {
    final categories = [
      _makeCategory(
        id: 1,
        name: 'Food',
        iconKey: 'restaurant',
        isCustom: false,
      ),
      _makeCategory(
        id: 2,
        name: 'Transport',
        iconKey: 'directions_car',
        isCustom: false,
        isFavorite: true,
      ),
      _makeCategory(id: 3, name: 'Gym', iconKey: 'fitness_center'),
    ];

    Widget app() =>
        testApp(CategoriesScreen(loadCategories: () async => categories));

    testWidgets('groups into Starred, Your categories and Built-in', (
      tester,
    ) async {
      await tester.pumpWidget(app());
      await tester.pumpAndSettle();

      expect(find.text('Starred'), findsOneWidget);
      expect(find.text('Your categories'), findsOneWidget);
      expect(find.text('Built-in'), findsOneWidget);
      expect(find.text('Food'), findsOneWidget);
      expect(find.text('Transport'), findsOneWidget);
      expect(find.text('Gym'), findsOneWidget);
      expect(find.text('No custom categories yet'), findsNothing);
    });

    testWidgets('search narrows the grid', (tester) async {
      await tester.pumpWidget(app());
      await tester.pumpAndSettle();

      await tester.enterText(find.byType(TextField), 'gy');
      await tester.pumpAndSettle();

      expect(find.text('Gym'), findsOneWidget);
      expect(find.text('Food'), findsNothing);
      expect(find.text('Built-in'), findsNothing);

      await tester.enterText(find.byType(TextField), 'zzz');
      await tester.pumpAndSettle();
      expect(find.text('No category matches "zzz"'), findsOneWidget);
    });

    testWidgets('a built-in category can be starred but not deleted', (
      tester,
    ) async {
      await tester.pumpWidget(app());
      await tester.pumpAndSettle();

      await tester.ensureVisible(find.text('Food'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Food'));
      await tester.pumpAndSettle();

      expect(find.text('Star'), findsOneWidget);
      expect(find.text('Delete'), findsNothing);
      expect(
        find.text('Built-in categories can\'t be renamed or deleted.'),
        findsOneWidget,
      );
    });

    testWidgets('a custom category offers edit and delete', (tester) async {
      await tester.pumpWidget(app());
      await tester.pumpAndSettle();

      await tester.ensureVisible(find.text('Gym'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Gym'));
      await tester.pumpAndSettle();

      expect(find.text('Edit name and icon'), findsOneWidget);
      expect(find.text('Delete'), findsOneWidget);
    });
  });

  group('AddEditCategoryScreen (create mode)', () {
    testWidgets(
      'shows the Add Category title, default icon prompt and button',
      (tester) async {
        await tester.pumpWidget(testApp(const AddEditCategoryScreen()));
        await tester.pump();

        expect(find.text('Add Category'), findsOneWidget);
        expect(find.text('Tap to change icon'), findsOneWidget);
        expect(find.text('Create Category'), findsOneWidget);
        expect(find.text('Update Category'), findsNothing);
      },
    );

    testWidgets('shows a validation error when the name is empty', (
      tester,
    ) async {
      await tester.pumpWidget(testApp(const AddEditCategoryScreen()));
      await tester.pump();

      await tester.tap(find.text('Create Category'));
      await tester.pump();

      expect(find.text('Category name is required'), findsOneWidget);
    });

    testWidgets('shows a validation error when the name is too short', (
      tester,
    ) async {
      await tester.pumpWidget(testApp(const AddEditCategoryScreen()));
      await tester.pump();

      await tester.enterText(find.byType(TextFormField), 'A');
      await tester.tap(find.text('Create Category'));
      await tester.pump();

      expect(
        find.text('Category name must be at least 2 characters'),
        findsOneWidget,
      );
    });

    testWidgets('shows a validation error for disallowed characters', (
      tester,
    ) async {
      await tester.pumpWidget(testApp(const AddEditCategoryScreen()));
      await tester.pump();

      await tester.enterText(find.byType(TextFormField), 'Food!!');
      await tester.tap(find.text('Create Category'));
      await tester.pump();

      expect(
        find.text('Category name contains invalid characters'),
        findsOneWidget,
      );
    });

    testWidgets('tapping the icon container opens the "Choose Icon" picker', (
      tester,
    ) async {
      await tester.pumpWidget(testApp(const AddEditCategoryScreen()));
      await tester.pump();

      await tester.tap(find.text('Tap to change icon'));
      await tester.pumpAndSettle();

      expect(find.text('Choose Icon'), findsOneWidget);
    });

    testWidgets('selecting an icon updates the preview and closes the picker', (
      tester,
    ) async {
      await tester.pumpWidget(testApp(const AddEditCategoryScreen()));
      await tester.pump();

      await tester.tap(find.text('Tap to change icon'));
      await tester.pumpAndSettle();
      expect(find.text('Choose Icon'), findsOneWidget);

      // Pick the very first icon tile in the grid.
      await tester.tap(find.byIcon(Icons.restaurant).first);
      await tester.pumpAndSettle();

      expect(find.text('Choose Icon'), findsNothing);
    });
  });

  group('AddEditCategoryScreen (edit mode)', () {
    testWidgets('prefills the name and title for an existing category', (
      tester,
    ) async {
      final category = _makeCategory(
        name: 'Groceries',
        iconKey: 'shopping_cart',
      );

      await tester.pumpWidget(
        testApp(AddEditCategoryScreen(category: category)),
      );
      await tester.pump();

      expect(find.text('Edit Category'), findsOneWidget);
      expect(find.text('Update Category'), findsOneWidget);
      expect(find.text('Create Category'), findsNothing);
      expect(find.widgetWithText(TextFormField, 'Groceries'), findsOneWidget);
    });

    testWidgets('shows the prefilled icon from the existing category', (
      tester,
    ) async {
      final category = _makeCategory(iconKey: 'movie');

      await tester.pumpWidget(
        testApp(AddEditCategoryScreen(category: category)),
      );
      await tester.pump();

      expect(find.byIcon(Icons.movie), findsOneWidget);
    });
  });
}
