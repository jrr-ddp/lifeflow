import 'package:flutter_test/flutter_test.dart';
import 'package:lifeflow/data/models/category.dart';
import 'package:lifeflow/features/money/quick_add_screen.dart';

Category _makeCategory(int id, {bool isFavorite = false}) {
  final now = DateTime.now();
  return Category()
    ..id = id
    ..name = 'Category $id'
    ..iconKey = 'category'
    ..type = CategoryType.money
    ..isCustom = false
    ..isFavorite = isFavorite
    ..createdAt = now
    ..updatedAt = now;
}

void main() {
  group('quickAddEndOfDay', () {
    test('sets time to 23:59 on the same calendar day', () {
      final result = quickAddEndOfDay(DateTime(2026, 3, 5, 8, 30));
      expect(result, DateTime(2026, 3, 5, 23, 59));
    });

    test('does not roll over into the next day', () {
      final result = quickAddEndOfDay(DateTime(2026, 1, 31, 23, 58));
      expect(result.day, 31);
      expect(result.month, 1);
    });
  });

  group('isSameCalendarDay', () {
    test('true for same date, different times', () {
      final a = DateTime(2026, 6, 1, 9, 0);
      final b = DateTime(2026, 6, 1, 23, 59);
      expect(isSameCalendarDay(a, b), isTrue);
    });

    test('false for different days', () {
      final a = DateTime(2026, 6, 1);
      final b = DateTime(2026, 6, 2);
      expect(isSameCalendarDay(a, b), isFalse);
    });

    test('false for same day/month but different year', () {
      final a = DateTime(2025, 6, 1);
      final b = DateTime(2026, 6, 1);
      expect(isSameCalendarDay(a, b), isFalse);
    });

    test('false when a is null', () {
      expect(isSameCalendarDay(null, DateTime(2026, 6, 1)), isFalse);
    });
  });

  group('capQuickAddCategories', () {
    test('returns all categories unchanged when under the cap', () {
      final categories = List.generate(4, (i) => _makeCategory(i));
      final result = capQuickAddCategories(categories, cap: 6);
      expect(result, categories);
    });

    test('caps to the first N categories when over the limit', () {
      final categories = List.generate(10, (i) => _makeCategory(i));
      final result = capQuickAddCategories(categories, cap: 6);
      expect(result.length, 6);
      expect(result.map((c) => c.id), [0, 1, 2, 3, 4, 5]);
    });

    test('leaves the row untouched when the selection is already inline', () {
      final categories = List.generate(10, (i) => _makeCategory(i));
      final result = capQuickAddCategories(
        categories,
        cap: 6,
        selected: categories[2],
      );
      expect(result.map((c) => c.id), [0, 1, 2, 3, 4, 5]);
    });

    test('swaps an off-screen selection into the front of the row', () {
      final categories = List.generate(10, (i) => _makeCategory(i));
      final result = capQuickAddCategories(
        categories,
        cap: 6,
        selected: categories[8],
      );
      expect(result.length, 6);
      expect(result.first.id, 8);
      // The last of the original top-6 is bumped out to make room.
      expect(result.map((c) => c.id), contains(8));
      expect(result.map((c) => c.id), isNot(contains(5)));
    });

    test('no selection provided leaves the row at the plain cap', () {
      final categories = List.generate(8, (i) => _makeCategory(i));
      final result = capQuickAddCategories(categories, cap: 6);
      expect(result.map((c) => c.id), [0, 1, 2, 3, 4, 5]);
    });
  });
}
