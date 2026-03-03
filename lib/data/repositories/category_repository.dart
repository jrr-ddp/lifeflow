import 'package:isar/isar.dart';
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
      // Reassign all transactions using this category to "Other"
      final transactions = await isar.transactions
          .filter()
          .categoryIdEqualTo(id)
          .findAll();

      for (final transaction in transactions) {
        transaction.categoryId = otherCategory.id;
        await isar.transactions.put(transaction);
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

    final transactionCount = await isar.transactions
        .filter()
        .categoryIdEqualTo(categoryId)
        .count();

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

  // Seed default categories (only if not already seeded)
  Future<void> seedDefaultCategories() async {
    final isar = IsarService.db;
    final existing = await isar.categorys.count();

    if (existing > 0) return; // Already seeded

    final defaultCategories = [
      // Money categories
      Category()
        ..name = 'Food & Dining'
        ..iconKey = 'restaurant'
        ..type = CategoryType.money
        ..isCustom = false
        ..createdAt = DateTime.now()
        ..updatedAt = DateTime.now(),

      Category()
        ..name = 'Transportation'
        ..iconKey = 'directions_car'
        ..type = CategoryType.money
        ..isCustom = false
        ..createdAt = DateTime.now()
        ..updatedAt = DateTime.now(),

      Category()
        ..name = 'Shopping'
        ..iconKey = 'shopping_bag'
        ..type = CategoryType.money
        ..isCustom = false
        ..createdAt = DateTime.now()
        ..updatedAt = DateTime.now(),

      Category()
        ..name = 'Entertainment'
        ..iconKey = 'movie'
        ..type = CategoryType.money
        ..isCustom = false
        ..createdAt = DateTime.now()
        ..updatedAt = DateTime.now(),

      Category()
        ..name = 'Bills & Utilities'
        ..iconKey = 'receipt'
        ..type = CategoryType.money
        ..isCustom = false
        ..createdAt = DateTime.now()
        ..updatedAt = DateTime.now(),

      Category()
        ..name = 'Healthcare'
        ..iconKey = 'local_hospital'
        ..type = CategoryType.money
        ..isCustom = false
        ..createdAt = DateTime.now()
        ..updatedAt = DateTime.now(),

      Category()
        ..name = 'Education'
        ..iconKey = 'school'
        ..type = CategoryType.money
        ..isCustom = false
        ..createdAt = DateTime.now()
        ..updatedAt = DateTime.now(),

      Category()
        ..name = 'Personal Care'
        ..iconKey = 'spa'
        ..type = CategoryType.money
        ..isCustom = false
        ..createdAt = DateTime.now()
        ..updatedAt = DateTime.now(),

      Category()
        ..name = 'Salary'
        ..iconKey = 'work'
        ..type = CategoryType.money
        ..isCustom = false
        ..createdAt = DateTime.now()
        ..updatedAt = DateTime.now(),

      Category()
        ..name = 'Other'
        ..iconKey = 'more_horiz'
        ..type = CategoryType.money
        ..isCustom = false
        ..createdAt = DateTime.now()
        ..updatedAt = DateTime.now(),
    ];

    await isar.writeTxn(() async {
      await isar.categorys.putAll(defaultCategories);
    });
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
      print('⚠️ Warning: No "Other" category found. Cannot fix orphaned data.');
      return;
    }

    // Get all valid category IDs
    final validCategoryIds = await isar.categorys
        .where()
        .idProperty()
        .findAll();

    int fixedTransactions = 0;
    int fixedBills = 0;

    await isar.writeTxn(() async {
      // Fix transactions with invalid categories
      final transactions = await isar.transactions.where().findAll();
      for (final transaction in transactions) {
        if (!validCategoryIds.contains(transaction.categoryId)) {
          transaction.categoryId = otherCategory.id;
          await isar.transactions.put(transaction);
          fixedTransactions++;
        }
      }

      // Fix bills with invalid categories
      final bills = await isar.bills.where().findAll();
      for (final bill in bills) {
        if (!validCategoryIds.contains(bill.categoryId)) {
          bill.categoryId = otherCategory.id;
          await isar.bills.put(bill);
          fixedBills++;
        }
      }
    });

    // if (fixedTransactions > 0 || fixedBills > 0) {
    //   print(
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
