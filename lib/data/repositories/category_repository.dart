import 'package:isar/isar.dart';

import '../local/isar_service.dart';
import '../models/category.dart';

class CategoryRepository {
  Future<List<Category>> getAll() async {
    final isar = IsarService.db;
    return await isar.categories.where().findAll();
  }

  Future<List<Category>> getByType(CategoryType type) async {
    final isar = IsarService.db;
    return await isar.categories.filter().typeEqualTo(type).findAll();
  }

  Future<Category?> getById(int id) async {
    final isar = IsarService.db;
    return await isar.categories.get(id);
  }

  Future<void> create(Category category) async {
    final isar = IsarService.db;
    await isar.writeTxn(() async {
      await isar.categories.put(category);
    });
  }

  Future<void> seedDefaultCategories() async {
    final isar = IsarService.db;
    final existing = await isar.categories.count();
    if (existing > 0) return; // Already seeded

    final defaults = [
      // Money categories
      Category()
        ..name = 'Food'
        ..type = CategoryType.money
        ..iconKey = 'restaurant'
        ..isDefault = true,
      Category()
        ..name = 'Transport'
        ..type = CategoryType.money
        ..iconKey = 'directions_car'
        ..isDefault = true,
      Category()
        ..name = 'Shopping'
        ..type = CategoryType.money
        ..iconKey = 'shopping_cart'
        ..isDefault = true,
      Category()
        ..name = 'Entertainment'
        ..type = CategoryType.money
        ..iconKey = 'movie'
        ..isDefault = true,
      Category()
        ..name = 'Health'
        ..type = CategoryType.money
        ..iconKey = 'local_hospital'
        ..isDefault = true,
      Category()
        ..name = 'Salary'
        ..type = CategoryType.money
        ..iconKey = 'account_balance_wallet'
        ..isDefault = true,

      // Bill categories
      Category()
        ..name = 'Rent'
        ..type = CategoryType.bill
        ..iconKey = 'home'
        ..isDefault = true,
      Category()
        ..name = 'Utilities'
        ..type = CategoryType.bill
        ..iconKey = 'electrical_services'
        ..isDefault = true,
      Category()
        ..name = 'Internet'
        ..type = CategoryType.bill
        ..iconKey = 'wifi'
        ..isDefault = true,
      Category()
        ..name = 'Subscription'
        ..type = CategoryType.bill
        ..iconKey = 'subscriptions'
        ..isDefault = true,

      // Service categories
      Category()
        ..name = 'Car Service'
        ..type = CategoryType.service
        ..iconKey = 'build'
        ..isDefault = true,
      Category()
        ..name = 'Insurance'
        ..type = CategoryType.service
        ..iconKey = 'shield'
        ..isDefault = true,
      Category()
        ..name = 'Visa/Legal'
        ..type = CategoryType.service
        ..iconKey = 'assignment'
        ..isDefault = true,
    ];

    await isar.writeTxn(() async {
      await isar.categories.putAll(defaults);
    });
  }
}
