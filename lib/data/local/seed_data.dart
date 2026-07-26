import 'package:isar_community/isar.dart';
import '../../core/constants/defaults.dart';
import '../models/app_settings.dart';
import '../models/category.dart';

class SeedData {
  static Future<void> ensureSeeded(Isar isar) async {
    await isar.writeTxn(() async {
      // 1) App settings (single row with id=1)
      final existingSettings = await isar.appSettings.get(1);
      if (existingSettings == null) {
        final settings = AppSettings()
          ..id = 1
          ..currency = Defaults.currency
          ..languageCode = Defaults.languageCode
          ..themePreference = ThemePreference.system
          ..appLockEnabled = Defaults.appLockEnabled
          ..lockTimeoutSeconds = Defaults.lockTimeoutSeconds
          ..defaultReminderTimeMinutes = Defaults.defaultReminderTimeMinutes
          ..firstDayOfWeek = Defaults.firstDayOfWeek;

        await isar.appSettings.put(settings);
      }

      // 2) Categories (seed only if none exist)
      final count = await isar.categorys.count();
      if (count == 0) {
        final now = DateTime.now();
        final categories = <Category>[
          // Default Money categories (these are built-in)
          Category()
            ..name = 'Food & Dining'
            ..type = CategoryType.money
            ..iconKey = 'restaurant'
            ..isCustom = false
            ..isFavorite = false
            ..createdAt = now
            ..updatedAt = now,

          Category()
            ..name = 'Transportation'
            ..type = CategoryType.money
            ..iconKey = 'directions_car'
            ..isCustom = false
            ..isFavorite = false
            ..createdAt = now
            ..updatedAt = now,

          Category()
            ..name = 'Shopping'
            ..type = CategoryType.money
            ..iconKey = 'shopping_bag'
            ..isCustom = false
            ..isFavorite = false
            ..createdAt = now
            ..updatedAt = now,

          Category()
            ..name = 'Entertainment'
            ..type = CategoryType.money
            ..iconKey = 'movie'
            ..isCustom = false
            ..isFavorite = false
            ..createdAt = now
            ..updatedAt = now,

          Category()
            ..name = 'Bills & Utilities'
            ..type = CategoryType.money
            ..iconKey = 'receipt'
            ..isCustom = false
            ..isFavorite = false
            ..createdAt = now
            ..updatedAt = now,

          Category()
            ..name = 'Healthcare'
            ..type = CategoryType.money
            ..iconKey = 'local_hospital'
            ..isCustom = false
            ..isFavorite = false
            ..createdAt = now
            ..updatedAt = now,

          Category()
            ..name = 'Education'
            ..type = CategoryType.money
            ..iconKey = 'school'
            ..isCustom = false
            ..isFavorite = false
            ..createdAt = now
            ..updatedAt = now,

          Category()
            ..name = 'Personal Care'
            ..type = CategoryType.money
            ..iconKey = 'spa'
            ..isCustom = false
            ..isFavorite = false
            ..createdAt = now
            ..updatedAt = now,

          Category()
            ..name = 'Salary'
            ..type = CategoryType.money
            ..iconKey = 'work'
            ..isCustom = false
            ..isFavorite = false
            ..createdAt = now
            ..updatedAt = now,

          Category()
            ..name = 'Other'
            ..type = CategoryType.money
            ..iconKey = 'more_horiz'
            ..isCustom = false
            ..isFavorite = false
            ..createdAt = now
            ..updatedAt = now,
        ];

        await isar.categorys.putAll(categories);
      }
    });
  }
}
