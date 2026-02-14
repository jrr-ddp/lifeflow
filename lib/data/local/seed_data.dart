import 'package:isar/isar.dart';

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
      final count = await isar.categories.count();
      if (count == 0) {
        final categories = <Category>[
          // Money (expenses)
          Category()
            ..name = 'Food'
            ..type = CategoryType.money
            ..iconKey = 'food'
            ..isDefault = true,
          Category()
            ..name = 'Rent'
            ..type = CategoryType.money
            ..iconKey = 'home'
            ..isDefault = true,
          Category()
            ..name = 'Fuel'
            ..type = CategoryType.money
            ..iconKey = 'fuel'
            ..isDefault = true,
          Category()
            ..name = 'Office'
            ..type = CategoryType.money
            ..iconKey = 'office'
            ..isDefault = true,

          // Bills
          Category()
            ..name = 'Utilities'
            ..type = CategoryType.bill
            ..iconKey = 'bolt'
            ..isDefault = true,
          Category()
            ..name = 'Internet'
            ..type = CategoryType.bill
            ..iconKey = 'wifi'
            ..isDefault = true,
          Category()
            ..name = 'Subscriptions'
            ..type = CategoryType.bill
            ..iconKey = 'repeat'
            ..isDefault = true,

          // Services
          Category()
            ..name = 'Car'
            ..type = CategoryType.service
            ..iconKey = 'car'
            ..isDefault = true,
          Category()
            ..name = 'Insurance'
            ..type = CategoryType.service
            ..iconKey = 'shield'
            ..isDefault = true,
          Category()
            ..name = 'Maintenance'
            ..type = CategoryType.service
            ..iconKey = 'wrench'
            ..isDefault = true,
        ];

        await isar.categories.putAll(categories);
      }
    });
  }
}
