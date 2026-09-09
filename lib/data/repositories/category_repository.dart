import 'package:flutter/foundation.dart' show debugPrint;
import 'package:isar_community/isar.dart';
import 'package:lifeflow/data/models/bill.dart';
import 'package:lifeflow/data/models/transaction.dart';
import '../local/isar_service.dart';
import '../models/category.dart';

class CategoryRepository {
  // Get all categories by type
  Future<List<Category>> getByType(CategoryType type) async {
    final isar = IsarService.db;
    return await isar.categorys
        .filter()
        .typeEqualTo(type)
        .sortByName()
        .findAll();
  }

  // Get default categories only
  Future<List<Category>> getDefaultCategories(CategoryType type) async {
    final isar = IsarService.db;
    return await isar.categorys
        .filter()
        .typeEqualTo(type)
        .isCustomEqualTo(false)
        .sortByName()
        .findAll();
  }

  // Get custom categories only
  Future<List<Category>> getCustomCategories(CategoryType type) async {
    final isar = IsarService.db;
    return await isar.categorys
        .filter()
        .typeEqualTo(type)
        .isCustomEqualTo(true)
        .sortByName()
        .findAll();
  }

  // Get all categories (default + custom)
  Future<List<Category>> getAll() async {
    final isar = IsarService.db;
    return await isar.categorys.where().sortByName().findAll();
  }

  // Get category by ID
  Future<Category?> getById(int id) async {
    final isar = IsarService.db;
    return await isar.categorys.get(id);
  }

  // Create custom category
  Future<Category> createCustomCategory(Category category) async {
    final isar = IsarService.db;
    category.isCustom = true;
    category.createdAt = DateTime.now();
    category.updatedAt = DateTime.now();

    await isar.writeTxn(() async {
      await isar.categorys.put(category);
    });

    return category;
  }

  // Update category
  Future<Category> updateCategory(Category category) async {
    final isar = IsarService.db;
    category.updatedAt = DateTime.now();

    await isar.writeTxn(() async {
      await isar.categorys.put(category);
    });

    return category;
  }

  // Delete custom category with proper cleanup
  Future<bool> deleteCategory(int id) async {
    final isar = IsarService.db;
    final category = await isar.categorys.get(id);

    if (category == null || !category.isCustom) {
      return false; // Can't delete default categories or non-existent ones
    }

    // Find "Other" category as fallback
    final otherCategory = await isar.categorys
        .filter()
        .nameEqualTo('Other')
        .isCustomEqualTo(false)
        .findFirst();

    if (otherCategory == null) {
      throw Exception('Cannot delete: No fallback "Other" category exists');
    }

    await isar.writeTxn(() async {
      // Reassign all transactions using this category (as the primary
      // category, or inside a split) to "Other"
      final allTransactions = await isar.transactions.where().findAll();
      final transactionsToUpdate = <Transaction>[];
      for (final transaction in allTransactions) {
        var changed = false;
        if (transaction.categoryId == id) {
          transaction.categoryId = otherCategory.id;
          changed = true;
        }
        for (final split in transaction.categorySplits ?? const []) {
          if (split.categoryId == id) {
            split.categoryId = otherCategory.id;
            changed = true;
          }
        }
        if (changed) transactionsToUpdate.add(transaction);
      }
      if (transactionsToUpdate.isNotEmpty) {
        await isar.transactions.putAll(transactionsToUpdate);
      }

      // Reassign all bills using this category to "Other"
      final bills = await isar.bills.filter().categoryIdEqualTo(id).findAll();

      for (final bill in bills) {
        bill.categoryId = otherCategory.id;
        await isar.bills.put(bill);
      }

      // Now safe to delete the category
      await isar.categorys.delete(id);
    });

    return true;
  }

  // Check if category can be deleted (has transactions/bills using it)
  Future<Map<String, int>> getCategoryUsage(int categoryId) async {
    final isar = IsarService.db;

    final directTransactionCount = await isar.transactions
        .filter()
        .categoryIdEqualTo(categoryId)
        .count();
    final allTransactions = await isar.transactions.where().findAll();
    final splitOnlyCount = allTransactions
        .where(
          (t) =>
              t.categoryId != categoryId &&
              (t.categorySplits?.any((s) => s.categoryId == categoryId) ??
                  false),
        )
        .length;
    final transactionCount = directTransactionCount + splitOnlyCount;

    final billCount = await isar.bills
        .filter()
        .categoryIdEqualTo(categoryId)
        .count();

    return {
      'transactions': transactionCount,
      'bills': billCount,
      'total': transactionCount + billCount,
    };
  }

  Future<void> seedDefaultCategories() async {
    final isar = IsarService.db;

    // Define ALL default categories with unique identifiers
    final defaultCategories = {
      'food_dining': Category()
        ..name = 'Food & Dining'
        ..iconKey = 'restaurant'
        ..type = CategoryType.money
        ..isCustom = false
        ..isFavorite = false
        ..createdAt = DateTime.now()
        ..updatedAt = DateTime.now(),

      'transportation': Category()
        ..name = 'Transportation'
        ..iconKey = 'directions_car'
        ..type = CategoryType.money
        ..isCustom = false
        ..isFavorite = false
        ..createdAt = DateTime.now()
        ..updatedAt = DateTime.now(),

      'shopping': Category()
        ..name = 'Shopping'
        ..iconKey = 'shopping_bag'
        ..type = CategoryType.money
        ..isCustom = false
        ..isFavorite = false
        ..createdAt = DateTime.now()
        ..updatedAt = DateTime.now(),

      'entertainment': Category()
        ..name = 'Entertainment'
        ..iconKey = 'movie'
        ..type = CategoryType.money
        ..isCustom = false
        ..isFavorite = false
        ..createdAt = DateTime.now()
        ..updatedAt = DateTime.now(),

      'bills_utilities': Category()
        ..name = 'Bills & Utilities'
        ..iconKey = 'receipt'
        ..type = CategoryType.money
        ..isCustom = false
        ..isFavorite = false
        ..createdAt = DateTime.now()
        ..updatedAt = DateTime.now(),

      'healthcare': Category()
        ..name = 'Healthcare'
        ..iconKey = 'local_hospital'
        ..type = CategoryType.money
        ..isCustom = false
        ..isFavorite = false
        ..createdAt = DateTime.now()
        ..updatedAt = DateTime.now(),

      'education': Category()
        ..name = 'Education'
        ..iconKey = 'school'
        ..type = CategoryType.money
        ..isCustom = false
        ..isFavorite = false
        ..createdAt = DateTime.now()
        ..updatedAt = DateTime.now(),

      'personal_care': Category()
        ..name = 'Personal Care'
        ..iconKey = 'spa'
        ..type = CategoryType.money
        ..isCustom = false
        ..isFavorite = false
        ..createdAt = DateTime.now()
        ..updatedAt = DateTime.now(),

      'salary': Category()
        ..name = 'Salary'
        ..iconKey = 'work'
        ..type = CategoryType.money
        ..isCustom = false
        ..isFavorite = false
        ..createdAt = DateTime.now()
        ..updatedAt = DateTime.now(),

      'other': Category()
        ..name = 'Other'
        ..iconKey = 'more_horiz'
        ..type = CategoryType.money
        ..isCustom = false
        ..isFavorite = false
        ..createdAt = DateTime.now()
        ..updatedAt = DateTime.now(),

      'rent_housing': Category()
        ..name = 'Rent & Housing'
        ..iconKey = 'home'
        ..type = CategoryType.money
        ..isCustom = false
        ..isFavorite = false
        ..createdAt = DateTime.now()
        ..updatedAt = DateTime.now(),

      'mortgage': Category()
        ..name = 'Mortgage'
        ..iconKey = 'account_balance'
        ..type = CategoryType.money
        ..isCustom = false
        ..isFavorite = false
        ..createdAt = DateTime.now()
        ..updatedAt = DateTime.now(),

      'groceries': Category()
        ..name = 'Groceries'
        ..iconKey = 'shopping_cart'
        ..type = CategoryType.money
        ..isCustom = false
        ..isFavorite = false
        ..createdAt = DateTime.now()
        ..updatedAt = DateTime.now(),

      'fuel': Category()
        ..name = 'Fuel'
        ..iconKey = 'local_gas_station'
        ..type = CategoryType.money
        ..isCustom = false
        ..isFavorite = false
        ..createdAt = DateTime.now()
        ..updatedAt = DateTime.now(),

      'utilities': Category()
        ..name = 'Utilities'
        ..iconKey = 'electrical_services'
        ..type = CategoryType.money
        ..isCustom = false
        ..isFavorite = false
        ..createdAt = DateTime.now()
        ..updatedAt = DateTime.now(),

      'laundry': Category()
        ..name = 'Laundry'
        ..iconKey = 'dry_cleaning'
        ..type = CategoryType.money
        ..isCustom = false
        ..isFavorite = false
        ..createdAt = DateTime.now()
        ..updatedAt = DateTime.now(),

      'electricity': Category()
        ..name = 'Electricity'
        ..iconKey = 'lightbulb'
        ..type = CategoryType.money
        ..isCustom = false
        ..isFavorite = false
        ..createdAt = DateTime.now()
        ..updatedAt = DateTime.now(),

      'gas': Category()
        ..name = 'Gas'
        ..iconKey = 'whatshot'
        ..type = CategoryType.money
        ..isCustom = false
        ..isFavorite = false
        ..createdAt = DateTime.now()
        ..updatedAt = DateTime.now(),

      'internet': Category()
        ..name = 'Internet'
        ..iconKey = 'wifi'
        ..type = CategoryType.money
        ..isCustom = false
        ..isFavorite = false
        ..createdAt = DateTime.now()
        ..updatedAt = DateTime.now(),
    };

    // Get existing default categories
    final existingDefaults = await isar.categorys
        .filter()
        .isCustomEqualTo(false)
        .findAll();

    // Create a map of existing category names for quick lookup
    final existingNames = {for (var cat in existingDefaults) cat.name: cat};

    await isar.writeTxn(() async {
      for (var entry in defaultCategories.entries) {
        final categoryName = entry.value.name;
        final newCategory = entry.value;

        if (existingNames.containsKey(categoryName)) {
          // Category exists - UPDATE icon if changed
          final existing = existingNames[categoryName]!;

          // Update icon if different
          if (existing.iconKey != newCategory.iconKey) {
            existing.iconKey = newCategory.iconKey;
            existing.updatedAt = DateTime.now();
            await isar.categorys.put(existing);
            debugPrint('✅ Updated icon for: $categoryName');
          }
        } else {
          // Category doesn't exist - ADD it
          await isar.categorys.put(newCategory);
          debugPrint('✅ Added new default category: $categoryName');
        }
      }
    });

    final finalCount = await isar.categorys
        .filter()
        .isCustomEqualTo(false)
        .count();
    debugPrint('✅ Default categories: $finalCount total');
  }

  // Fix orphaned categories (run once as migration)
  Future<void> fixOrphanedCategories() async {
    final isar = IsarService.db;

    // Find "Other" category as fallback
    final otherCategory = await isar.categorys
        .filter()
        .nameEqualTo('Other')
        .isCustomEqualTo(false)
        .findFirst();

    if (otherCategory == null) {
      debugPrint(
        '⚠️ Warning: No "Other" category found. Cannot fix orphaned data.',
      );
      return;
    }

    // Get all valid category IDs
    final validCategoryIds = await isar.categorys
        .where()
        .idProperty()
        .findAll();

    await isar.writeTxn(() async {
      // Fix transactions with invalid categories (primary or within a split)
      final transactions = await isar.transactions.where().findAll();
      for (final transaction in transactions) {
        var changed = false;
        if (!validCategoryIds.contains(transaction.categoryId)) {
          transaction.categoryId = otherCategory.id;
          changed = true;
        }
        for (final split in transaction.categorySplits ?? const []) {
          if (!validCategoryIds.contains(split.categoryId)) {
            split.categoryId = otherCategory.id;
            changed = true;
          }
        }
        if (changed) {
          await isar.transactions.put(transaction);
        }
      }

      // Fix bills with invalid categories
      final bills = await isar.bills.where().findAll();
      for (final bill in bills) {
        if (!validCategoryIds.contains(bill.categoryId)) {
          bill.categoryId = otherCategory.id;
          await isar.bills.put(bill);
        }
      }
    });

    // if (fixedTransactions > 0 || fixedBills > 0) {
    //   debugPrint(
    //     '✅ Fixed $fixedTransactions transactions and $fixedBills bills with orphaned categories',
    //   );
    // }
  }

  // Toggle favorite status
  Future<void> toggleFavorite(int id) async {
    final isar = IsarService.db;
    final category = await getById(id);

    if (category == null) return;

    category.isFavorite = !category.isFavorite;
    category.updatedAt = DateTime.now();

    await isar.writeTxn(() async {
      await isar.categorys.put(category);
    });
  }

  // Get favorite categories
  Future<List<Category>> getFavorites(CategoryType type) async {
    final isar = IsarService.db;
    return await isar.categorys
        .filter()
        .typeEqualTo(type)
        .isFavoriteEqualTo(true)
        .sortByName()
        .findAll();
  }
}
