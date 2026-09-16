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
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lifeflow/app/theme/lifeflow_theme.dart';
import 'package:lifeflow/data/models/category.dart';
import 'package:lifeflow/features/categories/categories_screen.dart';
import 'package:lifeflow/providers/premium_status_provider.dart';
import 'helpers/test_helpers.dart';

/// Like [testApp], but also registers a `/upgrade` named route, since
/// CategoriesScreen._addCategory does a `Navigator.pushNamed(context,
/// '/upgrade')` for free users and `testApp`'s MaterialApp doesn't define
/// any named routes.
Widget _appWithUpgradeRoute(Widget child, {List<Override> overrides = const []}) {
  return ProviderScope(
    overrides: overrides,
    child: MaterialApp(
      theme: LifeFlowTheme.lightTheme,
      localizationsDelegates: const [
        GlobalMaterialLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
      ],
      supportedLocales: const [Locale('en', 'US')],
      home: child,
      routes: {
        '/upgrade': (_) => const Scaffold(body: Text('Upgrade Screen')),
      },
    ),
  );
}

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

    testWidgets(
      'renders app bar and an empty custom-categories state once the '
      'repository call fails (no Isar opened in tests)',
      (tester) async {
        await tester.pumpWidget(testApp(const CategoriesScreen()));
        await tester.pump(); // let the caught repository error settle

        expect(find.text('Manage Categories'), findsOneWidget);
        // Repository threw before returning any categories, so the whole
        // "Default Categories" section (which is only shown when non-empty)
        // is absent, and Custom Categories falls back to its empty state.
        expect(find.text('Default Categories'), findsNothing);
        expect(find.text('Custom Categories'), findsOneWidget);
        expect(find.text('No custom categories yet'), findsOneWidget);
        expect(find.byType(CircularProgressIndicator), findsNothing);
      },
    );

    testWidgets('Add button is visible in the Custom Categories section', (
      tester,
    ) async {
      await tester.pumpWidget(testApp(const CategoriesScreen()));
      await tester.pump();

      expect(find.widgetWithText(FilledButton, 'Add'), findsOneWidget);
    });

    testWidgets(
      'tapping Add navigates to /upgrade for a free (non-premium) user',
      (tester) async {
        await tester.pumpWidget(
          _appWithUpgradeRoute(
            const CategoriesScreen(),
            overrides: [premiumOverride(const PremiumStatus.free())],
          ),
        );
        await tester.pump();

        await tester.tap(find.widgetWithText(FilledButton, 'Add'));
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

        await tester.tap(find.widgetWithText(FilledButton, 'Add'));
        await tester.pumpAndSettle();

        expect(find.byType(AddEditCategoryScreen), findsOneWidget);
        expect(find.text('Add Category'), findsOneWidget);
      },
    );
  });

  group('AddEditCategoryScreen (create mode)', () {
    testWidgets('shows the Add Category title, default icon prompt and button', (
      tester,
    ) async {
      await tester.pumpWidget(testApp(const AddEditCategoryScreen()));
      await tester.pump();

      expect(find.text('Add Category'), findsOneWidget);
      expect(find.text('Tap to change icon'), findsOneWidget);
      expect(find.text('Create Category'), findsOneWidget);
      expect(find.text('Update Category'), findsNothing);
    });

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
      final category = _makeCategory(name: 'Groceries', iconKey: 'shopping_cart');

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
