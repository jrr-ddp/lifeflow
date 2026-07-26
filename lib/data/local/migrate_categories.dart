import 'package:flutter/foundation.dart' show debugPrint;
import 'package:isar_community/isar.dart';
import '../models/category.dart';
import 'isar_service.dart';

class CategoryMigration {
  static Future<void> addDefaultCategories() async {
    final isar = IsarService.db;

    // Check if we already have default categories
    final defaultCount = await isar.categorys
        .filter()
        .isCustomEqualTo(false)
        .count();

    // Get all categories
    final categories = await isar.categorys.where().findAll();

    if (defaultCount > 0) {
      debugPrint('Default categories already exist, skipping migration');
      return;
    }

    debugPrint('Adding default categories...');

    final now = DateTime.now();
    final defaultCategories = <Category>[
      Category()
        ..name = 'Food & Dining'
        ..type = CategoryType.money
        ..iconKey = 'restaurant'
        ..isCustom = false
        ..createdAt = now
        ..updatedAt = now,

      Category()
        ..name = 'Transportation'
        ..type = CategoryType.money
        ..iconKey = 'directions_car'
        ..isCustom = false
        ..createdAt = now
        ..updatedAt = now,

      Category()
        ..name = 'Shopping'
        ..type = CategoryType.money
        ..iconKey = 'shopping_bag'
        ..isCustom = false
        ..createdAt = now
        ..updatedAt = now,

      Category()
        ..name = 'Entertainment'
        ..type = CategoryType.money
        ..iconKey = 'movie'
        ..isCustom = false
        ..createdAt = now
        ..updatedAt = now,

      Category()
        ..name = 'Bills & Utilities'
        ..type = CategoryType.money
        ..iconKey = 'receipt'
        ..isCustom = false
        ..createdAt = now
        ..updatedAt = now,

      Category()
        ..name = 'Healthcare'
        ..type = CategoryType.money
        ..iconKey = 'local_hospital'
        ..isCustom = false
        ..createdAt = now
        ..updatedAt = now,

      Category()
        ..name = 'Education'
        ..type = CategoryType.money
        ..iconKey = 'school'
        ..isCustom = false
        ..createdAt = now
        ..updatedAt = now,

      Category()
        ..name = 'Salary'
        ..type = CategoryType.money
        ..iconKey = 'work'
        ..isCustom = false
        ..createdAt = now
        ..updatedAt = now,

      Category()
        ..name = 'Other'
        ..type = CategoryType.money
        ..iconKey = 'more_horiz'
        ..isCustom = false
        ..createdAt = now
        ..updatedAt = now,
    ];

    await isar.writeTxn(() async {
      await isar.categorys.putAll(defaultCategories);
      for (final category in categories) {
        // This will set default value
        await isar.categorys.put(category);
      }
    });

    debugPrint('✅ Added ${defaultCategories.length} default categories');
    debugPrint('✅ Added isFavorite field to ${categories.length} categories');
  }
}
