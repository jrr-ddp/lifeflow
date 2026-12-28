import 'package:flutter/foundation.dart' show debugPrint, visibleForTesting;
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
import '../core/utils/record_signatures.dart' as sig;

enum RestoreMode { merge, replace }

/// Outcome of a restore: how many records were added, and how many were
/// recognised as already on the device and skipped.
class RestoreResult {
  const RestoreResult({required this.imported, required this.skippedDuplicates});
  final int imported;
  final int skippedDuplicates;
}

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

  /// Collect every record into the backup JSON structure. Shared by
  /// [createBackup] (user-facing export) and the safety snapshot that
  /// Replace-mode restore takes before deleting anything.
  Future<Map<String, dynamic>> _buildBackupMap() async {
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
      // Include archived accounts: their transactions/transfers are still in
      // the backup and need the account name to re-link on restore (the JSON
      // already carries an isArchived flag for exactly this).
      final accounts = await _accountRepo.getAllIncludingArchived();
      final transfers = await _transferRepo.getAll();

      // Build accounts cache for serializing accountId → accountName
      _accountsCache = {for (var a in accounts) a.id: a};

      // 2. Get app info
      final packageInfo = await PackageInfo.fromPlatform();

      // 3. Create backup structure
      return {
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
  }

  /// Create full backup and share it
  Future<void> createBackup() async {
    try {
      final backup = await _buildBackupMap();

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

  /// Restore from backup file.
  ///
  /// The whole file is read and its structure validated *before* anything is
  /// changed. In Replace mode a safety snapshot of the current data is saved
  /// first; if the import then fails part-way, the device is rolled back to
  /// that snapshot so the user never ends up with half their data.
  Future<RestoreResult> restoreBackup({
    required RestoreMode mode,
    required String filePath,
    void Function(String)? onProgress,
  }) async {
    try {
      // 1. Read, parse and validate — nothing is modified yet.
      onProgress?.call('Reading backup file...');
      final file = File(filePath);
      if (!await file.exists()) {
        throw Exception('Backup file not found');
      }
      final data = validateBackupJson(jsonDecode(await file.readAsString()));

      if (mode == RestoreMode.merge) {
        return await _importAll(data, onProgress);
      }

      // 2. Replace: snapshot current data so a failed import can be undone.
      onProgress?.call('Saving a safety copy of current data...');
      final snapshot = await _buildBackupMap();
      await _writeSafetySnapshot(snapshot);

      try {
        onProgress?.call('Clearing existing data...');
        await _clearAllData();
        return await _importAll(data, onProgress);
      } catch (e) {
        debugPrint('❌ Replace restore failed, rolling back: $e');
        onProgress?.call('Restore failed, putting your data back...');
        await _clearAllData();
        await _importAll(
          snapshot['data'] as Map<String, dynamic>,
          null,
        );
        throw Exception(
          'Restore failed and your previous data was put back. ($e)',
        );
      }
    } catch (e) {
      debugPrint('❌ Restore failed: $e');
      rethrow;
    }
  }

  /// Checks the decoded backup has the expected shape and returns its `data`
  /// section. Throws a readable error for anything malformed, so Replace mode
  /// never deletes data on the strength of a file it can't actually import.
  @visibleForTesting
  static Map<String, dynamic> validateBackupJson(dynamic json) {
    if (json is! Map || !json.containsKey('version') || json['data'] is! Map) {
      throw const FormatException('This is not a valid LifeFlow backup file.');
    }
    final data = Map<String, dynamic>.from(json['data'] as Map);
    for (final section in backupSections) {
      final value = data[section];
      if (value != null && value is! List) {
        throw FormatException(
          'The backup file is damaged ("$section" section is invalid).',
        );
      }
    }
    return data;
  }

  /// Every list section a backup's `data` map may contain.
  static const backupSections = [
    'categories',
    'assets',
    'accounts',
    'transactions',
    'bills',
    'tasks',
    'services',
    'recurring',
    'transfers',
  ];

  Future<void> _writeSafetySnapshot(Map<String, dynamic> snapshot) async {
    final directory = await getApplicationDocumentsDirectory();
    final file = File('${directory.path}/lifeflow_before_restore.json');
    await file.writeAsString(jsonEncode(snapshot));
  }

  /// Import every section of a validated backup `data` map, in dependency
  /// order (categories, assets and accounts before the records that use
  /// them).
  Future<RestoreResult> _importAll(
    Map<String, dynamic> data,
    void Function(String)? onProgress,
  ) async {
      _ledgers.clear();
      _categories = await _categoryRepo.getAll();
      List<dynamic> section(String name) => (data[name] as List?) ?? const [];

      int totalImported = 0;

      onProgress?.call('Importing categories...');
      totalImported += await _importCategories(section('categories'));

      // RELOAD categories after import
      _categories = await _categoryRepo.getAll();
      debugPrint(' Loaded ${_categories.length} categories (including custom)');

      onProgress?.call('Importing assets...');
      totalImported += await _importAssets(section('assets'));

      // RELOAD assets after import (for services)
      final assets = await _assetRepo.getAll();
      _assetsCache = {for (var a in assets) a.id: a};

      onProgress?.call('Importing accounts...');
      totalImported += await _importAccounts(section('accounts'));
      // _accountNameToId is rebuilt inside _importAccounts

      onProgress?.call('Importing transactions...');
      totalImported += await _importTransactions(section('transactions'));

      onProgress?.call('Importing bills...');
      totalImported += await _importBills(section('bills'));

      onProgress?.call('Importing tasks...');
      totalImported += await _importTasks(section('tasks'));

      onProgress?.call('Importing services...');
      totalImported += await _importServices(section('services'));

      onProgress?.call('Importing recurring transactions...');
      totalImported += await _importRecurring(section('recurring'));

      onProgress?.call('Importing transfers...');
      totalImported += await _importTransfers(section('transfers'));

      onProgress?.call('Done!');
      return RestoreResult(
        imported: totalImported,
        skippedDuplicates: _ledgers.fold(0, (sum, l) => sum + l.skipped),
      );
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
        final match = existing.where((c) => c.name == category.name);
        if (match.isEmpty) {
          await _categoryRepo.createCustomCategory(category);
          count++;
        } else {
          // Already here (e.g. a built-in category): keep it, but bring
          // back the user's colour and star if this device has none.
          final current = match.first;
          final colour = current.colorValue ?? category.colorValue;
          final star = current.isFavorite || category.isFavorite;
          if (colour != current.colorValue || star != current.isFavorite) {
            current
              ..colorValue = colour
              ..isFavorite = star;
            await _categoryRepo.updateCategory(current);
          }
        }
      } catch (e) {
        debugPrint('Skip category: $e');
      }
    }
    return count;
  }

  // Dedup signatures live in core/utils/record_signatures.dart, shared with
  // csv_import_service.dart's CSV/ZIP import, so re-running a Merge-mode
  // restore (e.g. the same backup imported twice, or restoring an older
  // backup after a reinstall already repopulated some data) doesn't
  // duplicate records that have no stable cross-device ID to key on.
  //
  // Every ledger created during an import run is tracked so the run can
  // report how many records were skipped as already present.
  final List<sig.SignatureLedger> _ledgers = [];
  sig.SignatureLedger _ledger(Iterable<String> existing) {
    final ledger = sig.SignatureLedger(existing);
    _ledgers.add(ledger);
    return ledger;
  }

  String _assetSignature(Asset a) => sig.assetSignature(a);
  String _transactionSignature(Transaction t) => sig.transactionSignature(t);
  String _billSignature(Bill b) => sig.billSignature(b);

  Future<int> _importAssets(List<dynamic> data) async {
    int count = 0;
    final existing = await _assetRepo.getAll();
    final ledger = _ledger(existing.map(_assetSignature));

    for (final item in data) {
      try {
        final asset = _jsonToAsset(item);
        final signature = _assetSignature(asset);
        if (ledger.isDuplicate(signature)) continue;
        await _assetRepo.create(asset);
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
    final ledger = _ledger(existing.map(_transactionSignature));

    for (final item in data) {
      try {
        final transaction = _jsonToTransaction(item);
        final signature = _transactionSignature(transaction);
        if (ledger.isDuplicate(signature)) continue;
        await _transactionRepo.create(transaction);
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
    final ledger = _ledger(existing.map(_billSignature));

    for (final item in data) {
      try {
        final bill = _jsonToBill(item);
        final signature = _billSignature(bill);
        if (ledger.isDuplicate(signature)) continue;
        await _billRepo.create(bill, isRestore: true);
        count++;
      } catch (e) {
        debugPrint('Skip bill: $e');
      }
    }
    return count;
  }

  /// Tasks, both recurring occurrences and one-off tasks, are deduped by
  /// sig.taskSignature. Before this, one-off tasks had no check at all, so
  /// merging the same backup twice duplicated every non-recurring task.
  Future<int> _importTasks(List<dynamic> data) async {
    int count = 0;
    final existing = await _taskRepo.getAll();
    final ledger = _ledger(existing.map(sig.taskSignature));

    for (final item in data) {
      try {
        final task = _jsonToTask(item);
        if (ledger.isDuplicate(sig.taskSignature(task))) continue;
        await _taskRepo.create(task, isRestore: true);
        count++;
      } catch (e) {
        debugPrint('Skip task: $e');
      }
    }
    return count;
  }

  String _serviceSignature(ServiceRecord s) => sig.serviceSignature(s);
  String _recurringSignature(RecurringTransaction r) => sig.recurringSignature(r);
  String _transferSignature(Transfer t) => sig.transferSignature(t);

  Future<int> _importServices(List<dynamic> data) async {
    int count = 0;
    final existing = await _serviceRepo.getAll();
    final ledger = _ledger(existing.map(_serviceSignature));

    for (final item in data) {
      try {
        final service = _jsonToService(item);
        final signature = _serviceSignature(service);
        if (ledger.isDuplicate(signature)) continue;
        await _serviceRepo.create(service);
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
    final ledger = _ledger(existing.map(_recurringSignature));

    for (final item in data) {
      try {
        final recurring = _jsonToRecurring(item);
        final signature = _recurringSignature(recurring);
        if (ledger.isDuplicate(signature)) continue;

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
    'colorValue': c.colorValue,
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
      'payments': [
        for (final p in b.payments)
          {
            'dueDate': p.dueDate?.toIso8601String(),
            'paidAt': p.paidAt?.toIso8601String(),
            'amount': p.amount,
          },
      ],
    };
  }

  /// Payment history from a backup; older backups have none.
  static List<BillPayment> _billPaymentsFromJson(dynamic raw) {
    if (raw is! List) return [];
    return [
      for (final p in raw.whereType<Map>())
        BillPayment(
          dueDate: DateTime.tryParse(p['dueDate']?.toString() ?? ''),
          paidAt: DateTime.tryParse(p['paidAt']?.toString() ?? ''),
          amount: (p['amount'] as num?)?.toDouble(),
        ),
    ];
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
    'skippedThrough': t.skippedThrough?.toIso8601String(),
    'skippedCount': t.skippedCount,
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
    'cardRemindersOff': a.cardRemindersOff,
    'color': a.color,
    'iconKey': a.iconKey,
    'notes': a.notes,
    'lastDigits': a.lastDigits,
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
      ..colorValue = json['colorValue'] as int?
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
      ..payments = _billPaymentsFromJson(json['payments'])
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
      ..skippedThrough = json['skippedThrough'] != null
          ? DateTime.tryParse(json['skippedThrough'])
          : null
      ..skippedCount = json['skippedCount'] as int?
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
      ..cardRemindersOff = json['cardRemindersOff'] as bool? ?? false
      ..color = json['color'] as int? ?? 0xFF2196F3
      ..iconKey = json['iconKey'] ?? 'bank'
      ..notes = json['notes'] as String?
      ..lastDigits = json['lastDigits'] as String?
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
    final ledger = _ledger(existing.map(_transferSignature));

    for (final item in data) {
      try {
        final transfer = _jsonToTransfer(item as Map<String, dynamic>);
        if (transfer.fromAccountId == 0 || transfer.toAccountId == 0) continue;
        if (transfer.fromAccountId == transfer.toAccountId) continue;
        final signature = _transferSignature(transfer);
        if (ledger.isDuplicate(signature)) continue;
        await _transferRepo.create(transfer);
        count++;
      } catch (e) {
        debugPrint('Skip transfer: $e');
      }
    }
    return count;
  }
}
