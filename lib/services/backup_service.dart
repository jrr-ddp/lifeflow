import 'package:flutter/foundation.dart' show debugPrint;
import 'dart:convert';
import 'dart:io';
import 'package:uuid/uuid.dart';
import 'package:lifeflow/services/backup_reminder_service.dart';
import 'package:path_provider/path_provider.dart';
import 'package:share_plus/share_plus.dart';
import 'package:file_picker/file_picker.dart';
import 'package:package_info_plus/package_info_plus.dart';
import '../data/repositories/account_repository.dart';
import '../data/repositories/transaction_repository.dart';
import '../data/repositories/bill_repository.dart';
import '../data/repositories/task_repository.dart';
import '../data/repositories/service_repository.dart';
// import '../../data/repositories/asset_repository.dart';
import '../data/repositories/category_repository.dart';
import '../data/repositories/recurring_transaction_repository.dart';
import '../data/repositories/transfer_repository.dart';
import '../data/models/account.dart';
import '../data/models/transaction.dart';
import '../core/utils/category_splits_json.dart';
import '../data/models/bill.dart';
import '../data/models/task_item.dart';
import '../data/models/service_record.dart';
import '../data/models/asset.dart';
import '../data/models/category.dart';
import '../data/models/recurring_transaction.dart';
import '../data/models/transfer.dart';

enum RestoreMode { merge, replace }

class BackupData {
  final int transactions;
  final int bills;
  final int tasks;
  final int services;
  final int assets;
  final int categories;
  final int recurring;
  final int accounts;
  final int transfers;
  final String exportDate;
  final String appVersion;

  BackupData({
    required this.transactions,
    required this.bills,
    required this.tasks,
    required this.services,
    required this.assets,
    required this.categories,
    required this.recurring,
    required this.accounts,
    required this.transfers,
    required this.exportDate,
    required this.appVersion,
  });

  factory BackupData.fromJson(Map<String, dynamic> json) {
    final stats = json['stats'] as Map<String, dynamic>;
    return BackupData(
      transactions: stats['transactions'] ?? 0,
      bills: stats['bills'] ?? 0,
      tasks: stats['tasks'] ?? 0,
      services: stats['services'] ?? 0,
      assets: stats['assets'] ?? 0,
      categories: stats['categories'] ?? 0,
      recurring: stats['recurring'] ?? 0,
      accounts: stats['accounts'] ?? 0,
      transfers: stats['transfers'] ?? 0,
      exportDate: json['exported_at'] ?? '',
      appVersion: json['version'] ?? 'Unknown',
    );
  }
}

class BackupService {
  static final BackupService instance = BackupService._();
  BackupService._();

  final _transactionRepo = TransactionRepository();
  final _billRepo = BillRepository();
  final _taskRepo = TaskRepository();
  final _serviceRepo = ServiceRepository();
  final _assetRepo = AssetRepository();
  final _categoryRepo = CategoryRepository();
  final _recurringRepo = RecurringTransactionRepository();
  final _accountRepo = AccountRepository();
  final _transferRepo = TransferRepository();

  List<Category> _categories = [];
  Map<int, Asset> _assetsCache = {};
  Map<int, Account> _accountsCache = {};
  Map<String, int> _accountNameToId = {};

  /// Create full backup and share it
  Future<void> createBackup() async {
    try {
      _categories = await _categoryRepo.getAll();
      debugPrint(' Loaded ${_categories.length} categories for backup');
      // 1. Collect all data
      final assetsForCache = await _assetRepo.getAll();
      _assetsCache = {for (var a in assetsForCache) a.id: a};
      debugPrint(' Loaded ${_assetsCache.length} assets for backup');

      final transactions = await _transactionRepo.getAll();
      final bills = await _billRepo.getAll();
      final tasks = await _taskRepo.getAll();
      final services = await _serviceRepo.getAll();
      final assets = await _assetRepo.getAll();
      final categories = await _categoryRepo.getAll();
      final recurring = await _recurringRepo.getAll();
      final accounts = await _accountRepo.getAll();
      final transfers = await _transferRepo.getAll();

      // Build accounts cache for serializing accountId → accountName
      _accountsCache = {for (var a in accounts) a.id: a};

      // 2. Get app info
      final packageInfo = await PackageInfo.fromPlatform();

      // 3. Create backup structure
      final backup = {
        'version': packageInfo.version,
        'exported_at': DateTime.now().toIso8601String(),
        'app_name': 'LifeFlow',
        'stats': {
          'transactions': transactions.length,
          'bills': bills.length,
          'tasks': tasks.length,
          'services': services.length,
          'assets': assets.length,
          'categories': categories.length,
          'recurring': recurring.length,
          'accounts': accounts.length,
          'transfers': transfers.length,
        },
        'data': {
          'categories': categories.map((c) => _categoryToJson(c)).toList(),
          'assets': assets.map((a) => _assetToJson(a)).toList(),
          'accounts': accounts.map((a) => _accountToJson(a)).toList(),
          'transactions': transactions
              .map((t) => _transactionToJson(t))
              .toList(),
          'bills': bills.map((b) => _billToJson(b)).toList(),
          'tasks': tasks.map((t) => _taskToJson(t)).toList(),
          'services': services.map((s) => _serviceToJson(s)).toList(),
          'recurring': recurring.map((r) => _recurringToJson(r)).toList(),
          'transfers': transfers.map((t) => _transferToJson(t)).toList(),
        },
      };

      // 4. Convert to JSON
      final jsonString = JsonEncoder.withIndent('  ').convert(backup);

      // 5. Save to file
      final directory = await getApplicationDocumentsDirectory();
      final timestamp = DateTime.now()
          .toString()
          .replaceAll(':', '-')
          .split('.')[0];
      final filename = 'lifeflow_backup_$timestamp.json';
      final file = File('${directory.path}/$filename');
      await file.writeAsString(jsonString);

      // 6. Share the file
      await Share.shareXFiles(
        [XFile(file.path)],
        subject: 'LifeFlow Backup',
        text:
            'LifeFlow backup created on ${DateTime.now().toString().split(' ')[0]}',
      );
      // Record backup creation
      await BackupReminderService.instance.recordBackup();

      debugPrint('✅ Backup created: $filename');
    } catch (e) {
      debugPrint('❌ Backup failed: $e');
      rethrow;
    }
  }

  /// Pick and preview backup file
  Future<(BackupData?, String?)> previewBackup() async {
    try {
      final result = await FilePicker.platform.pickFiles(
        type: FileType.custom,
        allowedExtensions: ['json'],
      );

      if (result == null || result.files.isEmpty) return (null, null);

      final filePath = result.files.first.path!;
      final file = File(filePath);
      final jsonString = await file.readAsString();
      final json = jsonDecode(jsonString);

      //  Return BOTH data and file path
      return (BackupData.fromJson(json), filePath);
    } catch (e) {
      debugPrint('❌ Preview failed: $e');
      rethrow;
    }
  }

  /// Clear all user data — used by Settings → Clear All Data.
  Future<void> clearAllData() => _clearAllData();

  /// Restore from backup file
  Future<int> restoreBackup({
    required RestoreMode mode,
    required String filePath,
    void Function(String)? onProgress,
  }) async {
    try {
      //onProgress?.call('Selecting backup file...');

      // 1. Pick file
      // final result = await FilePicker.platform.pickFiles(
      //   type: FileType.custom,
      //   allowedExtensions: ['json'],
      // );

      // if (result == null || result.files.isEmpty) {
      //   throw Exception('No file selected');
      // }

      // 2. Read and parse
      onProgress?.call('Reading backup file...');
      // final file = File(result.files.first.path!);
      final file = File(filePath);
      if (!await file.exists()) {
        throw Exception('Backup file not found');
      }
      final jsonString = await file.readAsString();
      final json = jsonDecode(jsonString);

      // 3. Validate
      if (!json.containsKey('version') || !json.containsKey('data')) {
        throw Exception('Invalid backup file format');
      }

      //Load existing categories first
      _categories = await _categoryRepo.getAll();
      debugPrint(' Reloaded ${_categories.length} categories');

      // 4. Clear data if replace mode
      if (mode == RestoreMode.replace) {
        onProgress?.call('Clearing existing data...');
        await _clearAllData();

        // RELOAD categories after clear
        _categories = await _categoryRepo.getAll();
        debugPrint(' Reloaded ${_categories.length} categories after clear');
      }

      // 5. Import data (order matters: categories & assets & accounts first!)
      int totalImported = 0;

      onProgress?.call('Importing categories...');
      totalImported += await _importCategories(json['data']['categories']);

      // RELOAD categories after import
      _categories = await _categoryRepo.getAll();
      debugPrint(' Loaded ${_categories.length} categories (including custom)');

      onProgress?.call('Importing assets...');
      totalImported += await _importAssets(json['data']['assets']);

      // RELOAD assets after import (for services)
      final assets = await _assetRepo.getAll();
      _assetsCache = {for (var a in assets) a.id: a};

      onProgress?.call('Importing accounts...');
      totalImported += await _importAccounts(json['data']['accounts'] ?? []);
      // _accountNameToId is rebuilt inside _importAccounts

      onProgress?.call('Importing transactions...');
      totalImported += await _importTransactions(json['data']['transactions']);

      onProgress?.call('Importing bills...');
      totalImported += await _importBills(json['data']['bills']);

      onProgress?.call('Importing tasks...');
      totalImported += await _importTasks(json['data']['tasks']);

      onProgress?.call('Importing services...');
      totalImported += await _importServices(json['data']['services']);

      onProgress?.call('Importing recurring transactions...');
      totalImported += await _importRecurring(json['data']['recurring']);

      onProgress?.call('Importing transfers...');
      totalImported += await _importTransfers(json['data']['transfers'] ?? []);

      onProgress?.call('Done!');
      return totalImported;
    } catch (e) {
      debugPrint('❌ Restore failed: $e');
      rethrow;
    }
  }

  // ========== HELPER METHODS ==========

  Future<void> _clearAllData() async {
    // Delete in reverse dependency order (transfers before accounts, etc.)
    final transfers = await _transferRepo.getAll();
    for (final t in transfers) {
      await _transferRepo.delete(t.id);
    }

    final transactions = await _transactionRepo.getAll();
    for (final t in transactions) {
      await _transactionRepo.delete(t.id);
    }

    final bills = await _billRepo.getAll();
    for (final b in bills) {
      await _billRepo.delete(b.id);
    }

    final tasks = await _taskRepo.getAll();
    for (final t in tasks) {
      await _taskRepo.delete(t.id);
    }

    final services = await _serviceRepo.getAll();
    for (final s in services) {
      await _serviceRepo.delete(s.id);
    }

    final recurring = await _recurringRepo.getAll();
    for (final r in recurring) {
      await _recurringRepo.delete(r.id);
    }

    final assets = await _assetRepo.getAll();
    for (final a in assets) {
      await _assetRepo.delete(a.id);
    }

    final accounts = await _accountRepo.getAllIncludingArchived();
    for (final a in accounts) {
      await _accountRepo.deleteIfEmpty(a.id);
    }

    // Don't delete categories - keep defaults
  }

  Future<int> _importCategories(List<dynamic> data) async {
    int count = 0;
    for (final item in data) {
      try {
        final category = _jsonToCategory(item);
        // Skip if already exists (by name)
        final existing = await _categoryRepo.getAll();
        if (!existing.any((c) => c.name == category.name)) {
          await _categoryRepo.createCustomCategory(category);
          count++;
        }
      } catch (e) {
        debugPrint('Skip category: $e');
      }
    }
    return count;
  }

  /// Content-based signature so re-running a Merge-mode restore (e.g. the
  /// same backup imported twice, or restoring an older backup after a
  /// reinstall already repopulated some data) doesn't duplicate records that
  /// have no stable cross-device ID to key on. Deliberately ignores
  /// createdAt/updatedAt, which are always rewritten to DateTime.now() on
  /// import. See docs/money-category-change-checklist.md if this signature
  /// needs to grow alongside a new Transaction/category field.
  String _assetSignature(Asset a) => '${a.name}_${a.group.index}';

  String _transactionSignature(Transaction t) =>
      '${t.type.index}_${t.date.millisecondsSinceEpoch}_${t.amount}_'
      '${t.currency}_${t.categoryId}_${t.note ?? ''}';

  String _billSignature(Bill b) =>
      '${b.name}_${b.amount}_${b.currency}_${b.dueDate.millisecondsSinceEpoch}';

  Future<int> _importAssets(List<dynamic> data) async {
    int count = 0;
    final existing = await _assetRepo.getAll();
    final seenSignatures = existing.map(_assetSignature).toSet();

    for (final item in data) {
      try {
        final asset = _jsonToAsset(item);
        final signature = _assetSignature(asset);
        if (seenSignatures.contains(signature)) continue;
        await _assetRepo.create(asset);
        seenSignatures.add(signature);
        count++;
      } catch (e) {
        debugPrint('Skip asset: $e');
      }
    }
    return count;
  }

  Future<int> _importTransactions(List<dynamic> data) async {
    int count = 0;
    final existing = await _transactionRepo.getAll();
    final seenSignatures = existing.map(_transactionSignature).toSet();

    for (final item in data) {
      try {
        final transaction = _jsonToTransaction(item);
        final signature = _transactionSignature(transaction);
        if (seenSignatures.contains(signature)) continue;
        await _transactionRepo.create(transaction);
        seenSignatures.add(signature);
        count++;
      } catch (e) {
        debugPrint('Skip transaction: $e');
      }
    }
    return count;
  }

  Future<int> _importBills(List<dynamic> data) async {
    int count = 0;
    final existing = await _billRepo.getAll();
    final seenSignatures = existing.map(_billSignature).toSet();

    for (final item in data) {
      try {
        final bill = _jsonToBill(item);
        final signature = _billSignature(bill);
        if (seenSignatures.contains(signature)) continue;
        await _billRepo.create(bill, isRestore: true);
        seenSignatures.add(signature);
        count++;
      } catch (e) {
        debugPrint('Skip bill: $e');
      }
    }
    return count;
  }

  /// Signature used to detect a recurring task already present, so re-running
  /// a Merge-mode restore (e.g. the same backup imported twice) doesn't fork
  /// a brand-new duplicate series each time. Prefers seriesId; legacy rows
  /// without one fall back to title+schedule+dueDate (same key shape as
  /// TaskRepository.cleanupDuplicateTasks' pass 2).
  String? _recurringTaskSignature(TaskItem t) {
    if (!t.isRecurring || t.dueDate == null) return null;
    final dateKey = t.dueDate!.millisecondsSinceEpoch;
    if (t.seriesId != null) return 'series_${t.seriesId}_$dateKey';
    return 'legacy_${t.title}_${t.recurrenceType.index}_${t.recurrenceInterval}_$dateKey';
  }

  Future<int> _importTasks(List<dynamic> data) async {
    int count = 0;
    final existing = await _taskRepo.getAll();
    final seenSignatures = existing
        .map(_recurringTaskSignature)
        .whereType<String>()
        .toSet();

    for (final item in data) {
      try {
        final task = _jsonToTask(item);
        final signature = _recurringTaskSignature(task);
        if (signature != null && seenSignatures.contains(signature)) {
          continue; // already have this occurrence of this series
        }
        await _taskRepo.create(task, isRestore: true);
        if (signature != null) seenSignatures.add(signature);
        count++;
      } catch (e) {
        debugPrint('Skip task: $e');
      }
    }
    return count;
  }

  String _serviceSignature(ServiceRecord s) =>
      '${s.assetId}_${s.serviceType}_${s.lastServiceDate.millisecondsSinceEpoch}';

  String _recurringSignature(RecurringTransaction r) =>
      '${r.title}_${r.amount}_${r.startDate.millisecondsSinceEpoch}_'
      '${r.frequency.index}';

  String _transferSignature(Transfer t) =>
      '${t.fromAccountId}_${t.toAccountId}_${t.amount}_'
      '${t.date.millisecondsSinceEpoch}';

  Future<int> _importServices(List<dynamic> data) async {
    int count = 0;
    final existing = await _serviceRepo.getAll();
    final seenSignatures = existing.map(_serviceSignature).toSet();

    for (final item in data) {
      try {
        final service = _jsonToService(item);
        final signature = _serviceSignature(service);
        if (seenSignatures.contains(signature)) continue;
        await _serviceRepo.create(service);
        seenSignatures.add(signature);
        count++;
      } catch (e) {
        debugPrint('Skip service: $e');
      }
    }
    return count;
  }

  Future<int> _importRecurring(List<dynamic> data) async {
    int count = 0;
    final existing = await _recurringRepo.getAll();
    final seenSignatures = existing.map(_recurringSignature).toSet();

    for (final item in data) {
      try {
        final recurring = _jsonToRecurring(item);
        final signature = _recurringSignature(recurring);
        if (seenSignatures.contains(signature)) continue;

        //  DEBUG: Check before setting
        debugPrint('🔍 Recurring: ${recurring.title}');
        debugPrint('   Start Date: ${recurring.startDate}');
        debugPrint(
          '   Before: lastGeneratedDate = ${recurring.lastGeneratedDate}',
        );

        // CRITICAL: Prevent re-generation!
        recurring.lastGeneratedDate = DateTime.now();

        //  DEBUG: Check after setting
        debugPrint(
          '   After: lastGeneratedDate = ${recurring.lastGeneratedDate}',
        );

        await _recurringRepo.create(recurring);
        seenSignatures.add(signature);
        count++;
      } catch (e) {
        debugPrint('Skip recurring: $e');
      }
    }
    return count;
  }

  //JSON SERIALIZATION

  Map<String, dynamic> _categoryToJson(Category c) => {
    'name': c.name,
    'iconKey': c.iconKey,
    'type': c.type.name,
    'isCustom': c.isCustom,
    'isFavorite': c.isFavorite,
  };

  Map<String, dynamic> _assetToJson(Asset a) => {
    'name': a.name,
    'group': a.group.name,
  };

  Map<String, dynamic> _transactionToJson(Transaction t) {
    // Get category name instead of ID
    String? categoryName;
    try {
      final category = _categories.firstWhere((c) => c.id == t.categoryId);
      categoryName = category.name;
    } catch (e) {
      categoryName = 'Other'; // Fallback
    }

    final accountName = t.accountId != null
        ? _accountsCache[t.accountId]?.name
        : null;

    final categorySplits = encodeCategorySplitsJson(t.categorySplits, (id) {
      try {
        return _categories.firstWhere((c) => c.id == id).name;
      } catch (e) {
        return 'Other';
      }
    });

    return {
      'type': t.type.name,
      'date': t.date.toIso8601String(),
      'amount': t.amount,
      'currency': t.currency,
      'categoryName': categoryName,
      'categorySplits': categorySplits,
      'isPersonal': t.isPersonal,
      'scope': t.scope.name,
      'note': t.note,
      'accountName': accountName,
    };
  }

  // Map<String, dynamic> _transactionToJson(Transaction t) => {
  //   'type': t.type.name,
  //   'date': t.date.toIso8601String(),
  //   'amount': t.amount,
  //   'currency': t.currency,
  //   'categoryId': t.categoryId,
  //   'isPersonal': t.isPersonal,
  //   'scope': t.scope.name,
  //   'note': t.note,
  // };

  Map<String, dynamic> _billToJson(Bill b) {
    // Get category name
    String? categoryName;
    try {
      final category = _categories.firstWhere((c) => c.id == b.categoryId);
      categoryName = category.name;
    } catch (e) {
      categoryName = 'Bills & Utilities';
    }

    final accountName = b.accountId != null
        ? _accountsCache[b.accountId]?.name
        : null;

    return {
      'name': b.name,
      'amount': b.amount,
      'currency': b.currency,
      'categoryName': categoryName,
      'dueDate': b.dueDate.toIso8601String(),
      'nextDueDate': b.nextDueDate.toIso8601String(),
      'recurrence': b.recurrence.name,
      'status': b.status.name,
      'lastPaidAt': b.lastPaidAt?.toIso8601String(),
      'accountName': accountName,
    };
  }

  // Map<String, dynamic> _billToJson(Bill b) => {
  //   'name': b.name,
  //   'amount': b.amount,
  //   'currency': b.currency,
  //   'categoryId': b.categoryId,
  //   'dueDate': b.dueDate.toIso8601String(),
  //   'nextDueDate': b.nextDueDate.toIso8601String(),
  //   'recurrence': b.recurrence.name,
  //   'status': b.status.name,
  //   'lastPaidAt': b.lastPaidAt?.toIso8601String(),
  // };

  Map<String, dynamic> _taskToJson(TaskItem t) => {
    'title': t.title,
    'description': t.description,
    'dueDate': t.dueDate?.toIso8601String(),
    'isCompleted': t.isCompleted,
    'isSkipped': t.isSkipped,
    'completedAt': t.completedAt?.toIso8601String(),
    'priority': t.priority.name,
    'taskType': t.taskType.name,
    'isReminderOnly': t.isReminderOnly,
    'isRecurring': t.isRecurring,
    'seriesId': t.seriesId,
    'isSeriesPaused': t.isSeriesPaused,
    'recurrenceType': t.recurrenceType.name,
    'recurrenceInterval': t.recurrenceInterval,
    'recurrenceEndDate': t.recurrenceEndDate?.toIso8601String(),
    'recurrenceMaxOccurrences': t.recurrenceMaxOccurrences,
    'recurrenceCount': t.recurrenceCount,
    'recurrenceDays': t.recurrenceDays,
    'reminderTimes': t.reminderTimes.map((d) => d.toIso8601String()).toList(),
    'subTasks': t.subTasks
        .map((s) => {'title': s.title, 'isCompleted': s.isCompleted})
        .toList(),
  };

  Map<String, dynamic> _serviceToJson(ServiceRecord s) {
    // Get asset name instead of ID
    String? assetName;
    String? assetGroup;

    try {
      final asset = _assetsCache[s.assetId];
      if (asset != null) {
        assetName = asset.name;
        assetGroup = asset.group.name;
        debugPrint(' Service: ${s.serviceType} → Asset: $assetName');
      } else {
        debugPrint(
          '⚠️ Asset ID ${s.assetId} not found in cache for service ${s.serviceType}',
        );
      }
    } catch (e) {
      debugPrint('Asset not found for service: ${s.serviceType}');
    }

    final accountName = s.accountId != null
        ? _accountsCache[s.accountId]?.name
        : null;

    return {
      'assetName': assetName ?? 'Unknown',
      'assetGroup': assetGroup ?? 'vehicle',
      'serviceType': s.serviceType,
      'lastServiceDate': s.lastServiceDate.toIso8601String(),
      'nextDueDate': s.nextDueDate?.toIso8601String(),
      'intervalDays': s.intervalDays,
      'cost': s.cost,
      'currency': s.currency,
      'notes': s.notes,
      'accountName': accountName,
    };
  }

  Map<String, dynamic> _recurringToJson(RecurringTransaction r) {
    String? categoryName;
    try {
      final category = _categories.firstWhere((c) => c.id == r.categoryId);
      categoryName = category.name;
    } catch (e) {
      categoryName = 'Other';
    }

    final accountName = r.accountId != null
        ? _accountsCache[r.accountId]?.name
        : null;

    return {
      'title': r.title,
      'amount': r.amount,
      'currency': r.currency,
      'categoryName': categoryName,
      'type': r.type.name,
      'scope': r.scope.name,
      'frequency': r.frequency.name,
      'startDate': r.startDate.toIso8601String(),
      'endDate': r.endDate?.toIso8601String(),
      'lastGenerated': r.lastGeneratedDate?.toIso8601String(),
      'note': r.note,
      'accountName': accountName,
    };
  }

  Map<String, dynamic> _accountToJson(Account a) => {
    'name': a.name,
    'type': a.type.name,
    'currency': a.currency,
    'initialBalance': a.initialBalance,
    'creditLimit': a.creditLimit,
    'statementClosingDay': a.statementClosingDay,
    'paymentDueDay': a.paymentDueDay,
    'color': a.color,
    'iconKey': a.iconKey,
    'notes': a.notes,
    'isArchived': a.isArchived,
  };

  Map<String, dynamic> _transferToJson(Transfer t) {
    final fromAccount = _accountsCache[t.fromAccountId];
    final toAccount = _accountsCache[t.toAccountId];
    return {
      'fromAccountName': fromAccount?.name ?? 'Unknown',
      'toAccountName': toAccount?.name ?? 'Unknown',
      'amount': t.amount,
      'currency': t.currency,
      'date': t.date.toIso8601String(),
      'note': t.note,
    };
  }

  // JSON DESERIALIZATION

  Category _jsonToCategory(Map<String, dynamic> json) {
    return Category()
      ..name = json['name']
      ..iconKey = json['iconKey']
      ..type = CategoryType.values.firstWhere((e) => e.name == json['type'])
      ..isCustom = json['isCustom']
      ..isFavorite = json['isFavorite'] ?? false
      ..createdAt = DateTime.now()
      ..updatedAt = DateTime.now();
  }

  Asset _jsonToAsset(Map<String, dynamic> json) {
    return Asset()
      ..name = json['name']
      ..group = AssetGroup.values.firstWhere((e) => e.name == json['group'])
      ..createdAt = DateTime.now()
      ..updatedAt = DateTime.now();
  }

  Transaction _jsonToTransaction(Map<String, dynamic> json) {
    // Look up category by name
    int categoryId = 1; // Default to first category
    try {
      final categoryName = json['categoryName'] ?? 'Other';
      final category = _categories.firstWhere(
        (c) => c.name == categoryName,
        orElse: () => _categories.first,
      );
      categoryId = category.id;
    } catch (e) {
      debugPrint('Category not found, using default');
    }

    final accountName = json['accountName'] as String?;

    final categorySplits = decodeCategorySplitsJson(json['categorySplits'], (
      name,
    ) {
      final category = _categories.firstWhere(
        (c) => c.name == name,
        orElse: () => _categories.first,
      );
      return category.id;
    });
    if (categorySplits != null && categorySplits.isNotEmpty) {
      categoryId = categorySplits.first.categoryId;
    }

    return Transaction()
      ..type = TransactionType.values.firstWhere((e) => e.name == json['type'])
      ..date = DateTime.parse(json['date'])
      ..amount = json['amount']
      ..currency = json['currency']
      ..categoryId = categoryId
      ..categorySplits = categorySplits
      ..isPersonal = json['isPersonal'] ?? true
      ..scope = TransactionScope.values.firstWhere(
        (e) => e.name == json['scope'],
      )
      ..accountId = accountName != null ? _accountNameToId[accountName] : null
      ..note = json['note']
      ..createdAt = DateTime.now()
      ..updatedAt = DateTime.now();
  }
  // Transaction _jsonToTransaction(Map<String, dynamic> json) {
  //   return Transaction()
  //     ..type = TransactionType.values.firstWhere((e) => e.name == json['type'])
  //     ..date = DateTime.parse(json['date'])
  //     ..amount = json['amount']
  //     ..currency = json['currency']
  //     ..categoryId = json['categoryId']
  //     ..isPersonal = json['isPersonal'] ?? true
  //     ..scope = TransactionScope.values.firstWhere(
  //       (e) => e.name == json['scope'],
  //     )
  //     ..note = json['note']
  //     ..createdAt = DateTime.now()
  //     ..updatedAt = DateTime.now();
  // }

  Bill _jsonToBill(Map<String, dynamic> json) {
    // Look up category by name
    int categoryId = 1;
    try {
      final categoryName = json['categoryName'] ?? 'Bills & Utilities';
      final category = _categories.firstWhere(
        (c) => c.name == categoryName,
        orElse: () => _categories.first,
      );
      categoryId = category.id;
    } catch (e) {
      debugPrint('Category not found for bill, using default');
    }

    final accountName = json['accountName'] as String?;

    return Bill()
      ..name = json['name']
      ..amount = json['amount']
      ..currency = json['currency']
      ..categoryId = categoryId
      ..dueDate = DateTime.parse(json['dueDate'])
      ..nextDueDate = DateTime.parse(json['nextDueDate'])
      ..recurrence = BillRecurrence.values.firstWhere(
        (e) => e.name == json['recurrence'],
      )
      ..status = BillStatus.values.firstWhere((e) => e.name == json['status'])
      ..lastPaidAt = json['lastPaidAt'] != null
          ? DateTime.parse(json['lastPaidAt'])
          : null
      ..accountId = accountName != null ? _accountNameToId[accountName] : null
      ..createdAt = DateTime.now()
      ..updatedAt = DateTime.now();
  }

  // Bill _jsonToBill(Map<String, dynamic> json) {
  //   return Bill()
  //     ..name = json['name']
  //     ..amount = json['amount']
  //     ..currency = json['currency']
  //     ..categoryId = json['categoryId']
  //     ..dueDate = DateTime.parse(json['dueDate'])
  //     ..nextDueDate = DateTime.parse(json['nextDueDate'])
  //     ..recurrence = BillRecurrence.values.firstWhere(
  //       (e) => e.name == json['recurrence'],
  //     )
  //     ..status = BillStatus.values.firstWhere((e) => e.name == json['status'])
  //     ..lastPaidAt = json['lastPaidAt'] != null
  //         ? DateTime.parse(json['lastPaidAt'])
  //         : null
  //     ..createdAt = DateTime.now()
  //     ..updatedAt = DateTime.now();
  // }

  TaskItem _jsonToTask(Map<String, dynamic> json) {
    final subTasksJson = (json['subTasks'] as List<dynamic>?) ?? [];
    return TaskItem()
      ..title = json['title']
      ..description = json['description']
      ..dueDate = json['dueDate'] != null
          ? DateTime.parse(json['dueDate'])
          : null
      ..isCompleted = json['isCompleted'] ?? false
      ..isSkipped = json['isSkipped'] ?? false
      ..completedAt = json['completedAt'] != null
          ? DateTime.parse(json['completedAt'])
          : null
      ..priority = TaskPriority.values.firstWhere(
        (e) => e.name == json['priority'],
        orElse: () => TaskPriority.low,
      )
      ..taskType = TaskType.values.firstWhere(
        (e) => e.name == (json['taskType'] ?? 'personal'),
        orElse: () => TaskType.personal,
      )
      ..isReminderOnly = json['isReminderOnly'] ?? false
      ..isRecurring = json['isRecurring'] ?? false
      ..seriesId = json['seriesId']
      ..isSeriesPaused = json['isSeriesPaused'] ?? false
      ..recurrenceType = RecurrenceType.values.firstWhere(
        (e) => e.name == (json['recurrenceType'] ?? 'weekly'),
        orElse: () => RecurrenceType.weekly,
      )
      ..recurrenceInterval = _safeInt(json['recurrenceInterval'], 1)
      ..recurrenceEndDate = json['recurrenceEndDate'] != null
          ? DateTime.parse(json['recurrenceEndDate'])
          : null
      ..recurrenceMaxOccurrences = json['recurrenceMaxOccurrences']
      ..recurrenceCount = _safeInt(json['recurrenceCount'], 0)
      ..recurrenceDays = List<int>.from(json['recurrenceDays'] ?? [])
      ..reminderTimes =
          (json['reminderTimes'] as List<dynamic>?)
              ?.map((d) => DateTime.parse(d as String))
              .toList() ??
          []
      ..subTasks = subTasksJson.map((s) {
        final sub = SubTask();
        sub.uid = const Uuid().v4();
        sub.title = s['title'] ?? '';
        sub.isCompleted = s['isCompleted'] ?? false;
        return sub;
      }).toList()
      ..createdAt = DateTime.now()
      ..updatedAt = DateTime.now();
  }

  /// Returns [defaultValue] if [value] is null, negative, or an Isar sentinel
  /// (Int64.MIN_VALUE = -9223372036854775808) meaning the field was never set.
  int _safeInt(dynamic value, int defaultValue) {
    if (value == null) return defaultValue;
    final v = value as int;
    if (v < 0) return defaultValue;
    return v;
  }

  ServiceRecord _jsonToService(Map<String, dynamic> json) {
    // Look up asset by name
    int assetId = 1; // Default fallback

    try {
      final assetName = json['assetName'];
      final assetGroup = json['assetGroup'];

      if (assetName != null) {
        // Find asset by name and group (composite key)
        final assets = _assetsCache.values.toList();
        final asset = assets.firstWhere(
          (a) => a.name == assetName && a.group.name == assetGroup,
          orElse: () => assets.firstWhere(
            (a) => a.name == assetName, // Fallback: just match name
            orElse: () => assets.first,
          ),
        );
        assetId = asset.id;
        debugPrint(' Found asset: $assetName (ID: $assetId)');
      }
    } catch (e) {
      debugPrint('⚠️ Asset not found for service, using default: $e');
    }

    final accountName = json['accountName'] as String?;

    return ServiceRecord()
      ..assetId = assetId
      ..serviceType = json['serviceType']
      ..lastServiceDate = DateTime.parse(json['lastServiceDate'])
      ..nextDueDate = json['nextDueDate'] != null
          ? DateTime.parse(json['nextDueDate'])
          : null
      ..intervalDays = json['intervalDays'] ?? 0
      ..cost = json['cost']
      ..currency = json['currency'] as String?
      ..accountId = accountName != null ? _accountNameToId[accountName] : null
      ..notes = json['notes']
      ..createdAt = DateTime.now()
      ..updatedAt = DateTime.now();
  }

  RecurringTransaction _jsonToRecurring(Map<String, dynamic> json) {
    // Look up category by name
    int categoryId = 1;
    try {
      final categoryName = json['categoryName'] ?? 'Other';
      final category = _categories.firstWhere(
        (c) => c.name == categoryName,
        orElse: () => _categories.first,
      );
      categoryId = category.id;
    } catch (e) {
      debugPrint('Category not found for recurring, using default');
    }

    final accountName = json['accountName'] as String?;

    return RecurringTransaction()
      ..title = json['title']
      ..amount = json['amount']
      ..currency = json['currency']
      ..categoryId = categoryId
      ..type = TransactionType.values.firstWhere((e) => e.name == json['type'])
      ..scope = TransactionScope.values.firstWhere(
        (e) => e.name == json['scope'],
      )
      ..frequency = RecurringFrequency.values.firstWhere(
        (e) => e.name == json['frequency'],
      )
      ..startDate = DateTime.parse(json['startDate'])
      ..endDate = json['endDate'] != null
          ? DateTime.parse(json['endDate'])
          : null
      ..lastGeneratedDate = json['lastGenerated'] != null
          ? DateTime.parse(json['lastGenerated'])
          : DateTime.now()
      ..accountId = accountName != null ? _accountNameToId[accountName] : null
      ..note = json['note']
      ..createdAt = DateTime.now()
      ..updatedAt = DateTime.now();
  }

  Account _jsonToAccount(Map<String, dynamic> json) {
    return Account()
      ..name = json['name'] ?? 'Restored Account'
      ..type = AccountType.values.firstWhere(
        (e) => e.name == json['type'],
        orElse: () => AccountType.bankAccount,
      )
      ..currency = json['currency'] ?? 'AED'
      ..initialBalance = (json['initialBalance'] as num?)?.toDouble() ?? 0.0
      ..creditLimit = (json['creditLimit'] as num?)?.toDouble()
      ..statementClosingDay = json['statementClosingDay'] as int?
      ..paymentDueDay = json['paymentDueDay'] as int?
      ..color = json['color'] as int? ?? 0xFF2196F3
      ..iconKey = json['iconKey'] ?? 'bank'
      ..notes = json['notes'] as String?
      ..isArchived = json['isArchived'] as bool? ?? false
      ..createdAt = DateTime.now()
      ..updatedAt = DateTime.now();
  }

  Transfer _jsonToTransfer(Map<String, dynamic> json) {
    final fromId = _accountNameToId[json['fromAccountName'] as String?] ?? 0;
    final toId = _accountNameToId[json['toAccountName'] as String?] ?? 0;
    return Transfer()
      ..fromAccountId = fromId
      ..toAccountId = toId
      ..amount = (json['amount'] as num).toDouble()
      ..currency = json['currency'] ?? 'AED'
      ..date = DateTime.parse(json['date'])
      ..note = json['note'] as String?
      ..createdAt = DateTime.now();
  }

  Future<int> _importAccounts(List<dynamic> data) async {
    int count = 0;
    final existing = await _accountRepo.getAllIncludingArchived();
    for (final item in data) {
      try {
        final account = _jsonToAccount(item as Map<String, dynamic>);
        if (!existing.any((a) => a.name == account.name)) {
          await _accountRepo.create(account);
          count++;
        }
      } catch (e) {
        debugPrint('Skip account: $e');
      }
    }
    // Rebuild name→id map used by all subsequent imports
    final all = await _accountRepo.getAllIncludingArchived();
    _accountNameToId = {for (var a in all) a.name: a.id};
    return count;
  }

  Future<int> _importTransfers(List<dynamic> data) async {
    int count = 0;
    final existing = await _transferRepo.getAll();
    final seenSignatures = existing.map(_transferSignature).toSet();

    for (final item in data) {
      try {
        final transfer = _jsonToTransfer(item as Map<String, dynamic>);
        if (transfer.fromAccountId == 0 || transfer.toAccountId == 0) continue;
        if (transfer.fromAccountId == transfer.toAccountId) continue;
        final signature = _transferSignature(transfer);
        if (seenSignatures.contains(signature)) continue;
        await _transferRepo.create(transfer);
        seenSignatures.add(signature);
        count++;
      } catch (e) {
        debugPrint('Skip transfer: $e');
      }
    }
    return count;
  }
}
