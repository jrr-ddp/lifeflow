import 'package:flutter/foundation.dart' show debugPrint;
import 'dart:io';
import 'package:csv/csv.dart';
import 'package:file_picker/file_picker.dart';
import 'package:archive/archive_io.dart';
import '../data/repositories/transaction_repository.dart';
import '../data/repositories/bill_repository.dart';
import '../data/repositories/task_repository.dart';
import '../data/repositories/service_repository.dart';
// import '../data/repositories/asset_repository.dart';
import '../data/repositories/category_repository.dart';
import '../data/repositories/recurring_transaction_repository.dart';
import '../data/models/transaction.dart';
import '../data/models/bill.dart';
import '../data/models/task_item.dart';
import '../data/models/service_record.dart';
import '../data/models/asset.dart';
import '../data/models/category.dart';
import '../data/models/recurring_transaction.dart';
import '../core/utils/category_splits_csv.dart';

/// COMPLETE CSV IMPORT SERVICE
/// Handles importing all data types including categories, assets, and recurring
class CsvImportService {
  static final CsvImportService instance = CsvImportService._();
  CsvImportService._();

  final _transactionRepo = TransactionRepository();
  final _billRepo = BillRepository();
  final _taskRepo = TaskRepository();
  final _serviceRepo = ServiceRepository();
  final _categoryRepo = CategoryRepository();
  final _assetRepo = AssetRepository();
  final _recurringRepo = RecurringTransactionRepository();

  /// Import from CSV or ZIP file
  Future<Map<String, int>> importFromCsv({Function(String)? onProgress}) async {
    try {
      final result = await FilePicker.platform.pickFiles(
        type: FileType.custom,
        allowedExtensions: ['csv', 'zip'],
      );

      if (result == null || result.files.isEmpty) {
        return {};
      }

      final filePath = result.files.first.path!;
      final fileName = result.files.first.name.toLowerCase();

      if (fileName.endsWith('.zip')) {
        return await _importFromZip(filePath, onProgress);
      } else {
        return await _importFromSingleCsv(filePath, onProgress);
      }
    } catch (e) {
      debugPrint('❌ CSV Import Error: $e');
      rethrow;
    }
  }

  /// Import from ZIP file
  /// IMPORTANT: Import in correct order - categories and assets FIRST!
  Future<Map<String, int>> _importFromZip(
    String zipPath,
    Function(String)? onProgress,
  ) async {
    final imported = <String, int>{
      'categories': 0,
      'assets': 0,
      'transactions': 0,
      'bills': 0,
      'tasks': 0,
      'services': 0,
      'recurring': 0,
    };

    try {
      final bytes = File(zipPath).readAsBytesSync();
      final archive = ZipDecoder().decodeBytes(bytes);

      // Store file contents for ordered processing
      final fileContents = <String, String>{};

      for (final file in archive) {
        if (!file.isFile || !file.name.endsWith('.csv')) continue;
        if (file.name.contains('summary')) continue;

        final content = String.fromCharCodes(file.content as List<int>);
        final type = _detectFileType(file.name);

        if (type != null) {
          fileContents[type] = content;
        }
      }

      // CRITICAL: Import in correct order!
      // 1. Categories first (needed by transactions, bills, recurring)
      if (fileContents.containsKey('categories')) {
        onProgress?.call('Importing categories...');
        imported['categories'] = await _importCsvContent(
          fileContents['categories']!,
          'categories',
        );
      }

      // 2. Assets second (needed by services)
      if (fileContents.containsKey('assets')) {
        onProgress?.call('Importing assets...');
        imported['assets'] = await _importCsvContent(
          fileContents['assets']!,
          'assets',
        );
      }

      // 3. Now import everything else
      if (fileContents.containsKey('transactions')) {
        onProgress?.call('Importing transactions...');
        imported['transactions'] = await _importCsvContent(
          fileContents['transactions']!,
          'transactions',
        );
      }

      if (fileContents.containsKey('bills')) {
        onProgress?.call('Importing bills...');
        imported['bills'] = await _importCsvContent(
          fileContents['bills']!,
          'bills',
        );
      }

      if (fileContents.containsKey('tasks')) {
        onProgress?.call('Importing tasks...');
        imported['tasks'] = await _importCsvContent(
          fileContents['tasks']!,
          'tasks',
        );
      }

      if (fileContents.containsKey('services')) {
        onProgress?.call('Importing services...');
        imported['services'] = await _importCsvContent(
          fileContents['services']!,
          'services',
        );
      }

      if (fileContents.containsKey('recurring')) {
        onProgress?.call('Importing recurring...');
        imported['recurring'] = await _importCsvContent(
          fileContents['recurring']!,
          'recurring',
        );
      }

      return imported;
    } catch (e) {
      debugPrint('❌ ZIP Import Error: $e');
      rethrow;
    }
  }

  /// Import from single CSV file
  Future<Map<String, int>> _importFromSingleCsv(
    String csvPath,
    Function(String)? onProgress,
  ) async {
    final content = await File(csvPath).readAsString();
    final fileName = csvPath.split('/').last.toLowerCase();
    final type = _detectFileType(fileName);

    if (type == null) {
      throw Exception('Unknown CSV type');
    }

    onProgress?.call('Importing $type...');
    final count = await _importCsvContent(content, type);

    return {type: count};
  }

  /// Detect file type from filename
  String? _detectFileType(String fileName) {
    final lower = fileName.toLowerCase();
    if (lower.contains('transaction')) return 'transactions';
    if (lower.contains('bill')) return 'bills';
    if (lower.contains('task')) return 'tasks';
    if (lower.contains('service')) return 'services';
    if (lower.contains('categor')) return 'categories';
    if (lower.contains('asset')) return 'assets';
    if (lower.contains('recurring')) return 'recurring';
    return null;
  }

  /// Import CSV content based on type
  Future<int> _importCsvContent(String csvContent, String type) async {
    final rows = const CsvToListConverter().convert(csvContent);

    if (rows.isEmpty) return 0;

    final headerRowIndex = _findHeaderRow(rows, type);
    if (headerRowIndex == -1) {
      debugPrint('❌ Could not find headers for $type');
      return 0;
    }

    final headers = rows[headerRowIndex]
        .map((h) => h.toString().trim().toLowerCase())
        .toList();

    final dataRows = rows.skip(headerRowIndex + 1).where((row) {
      return row.isNotEmpty &&
          row.any((cell) => cell.toString().trim().isNotEmpty);
    }).toList();

    debugPrint('📊 Importing $type: ${dataRows.length} rows');

    switch (type) {
      case 'categories':
        return await _importCategories(headers, dataRows);
      case 'assets':
        return await _importAssets(headers, dataRows);
      case 'transactions':
        return await _importTransactions(headers, dataRows);
      case 'bills':
        return await _importBills(headers, dataRows);
      case 'tasks':
        return await _importTasks(headers, dataRows);
      case 'services':
        return await _importServices(headers, dataRows);
      case 'recurring':
        return await _importRecurring(headers, dataRows);
      default:
        return 0;
    }
  }

  /// Find header row
  int _findHeaderRow(List<List<dynamic>> rows, String type) {
    final headerPatterns = {
      'categories': ['name', 'icon', 'type'],
      'assets': ['name', 'group'],
      'transactions': ['date', 'type', 'amount'],
      'bills': ['name', 'amount', 'due'],
      'tasks': ['title', 'priority'],
      'services': ['asset', 'service', 'last'],
      'recurring': ['title', 'frequency', 'amount'],
    };

    final patterns = headerPatterns[type] ?? [];

    for (int i = 0; i < rows.length; i++) {
      final row = rows[i].map((c) => c.toString().toLowerCase()).join(' ');
      int matchCount = 0;
      for (final pattern in patterns) {
        if (row.contains(pattern)) matchCount++;
      }
      if (matchCount >= 2) return i;
    }

    return -1;
  }

  /// Import categories
  Future<int> _importCategories(
    List<String> headers,
    List<List<dynamic>> rows,
  ) async {
    int count = 0;

    final nameIdx = _findColumn(headers, ['name']);
    final iconIdx = _findColumn(headers, ['icon']);
    final typeIdx = _findColumn(headers, ['type']);
    final isCustomIdx = _findColumn(headers, ['custom']);

    if (nameIdx == -1) return 0;

    // Get existing categories to avoid duplicates
    final existing = await _categoryRepo.getAll();
    final existingNames = existing.map((c) => c.name.toLowerCase()).toSet();

    for (final row in rows) {
      if (row.length <= nameIdx) continue;

      try {
        final name = row[nameIdx].toString();

        // Skip if already exists
        if (existingNames.contains(name.toLowerCase())) {
          debugPrint('⚠️ Category already exists: $name');
          continue;
        }

        final category = Category()
          ..name = name
          ..iconKey = iconIdx != -1 ? row[iconIdx].toString() : 'category'
          ..type = typeIdx != -1
              ? _parseCategoryType(row[typeIdx].toString())
              : CategoryType.money
          ..isCustom = isCustomIdx != -1
              ? row[isCustomIdx].toString().toUpperCase() == 'YES'
              : true
          ..isFavorite = false
          ..createdAt = DateTime.now();

        await _categoryRepo.createCustomCategory(category);
        count++;
        debugPrint('✅ Imported category: ${category.name}');
      } catch (e) {
        debugPrint('⚠️ Skip category row: $e');
      }
    }

    return count;
  }

  /// Import assets
  Future<int> _importAssets(
    List<String> headers,
    List<List<dynamic>> rows,
  ) async {
    int count = 0;

    final nameIdx = _findColumn(headers, ['name']);
    final groupIdx = _findColumn(headers, ['group']);

    if (nameIdx == -1) return 0;

    // Get existing assets to avoid duplicates
    final existing = await _assetRepo.getAll();
    final existingNames = existing.map((a) => a.name.toLowerCase()).toSet();

    for (final row in rows) {
      if (row.length <= nameIdx) continue;

      try {
        final name = row[nameIdx].toString();

        // Skip if already exists
        if (existingNames.contains(name.toLowerCase())) {
          debugPrint('⚠️ Asset already exists: $name');
          continue;
        }

        final asset = Asset()
          ..name = name
          ..group = groupIdx != -1
              ? _parseAssetGroup(row[groupIdx].toString())
              : AssetGroup.other
          ..createdAt = DateTime.now();

        await _assetRepo.create(asset);
        count++;
        debugPrint('✅ Imported asset: ${asset.name}');
      } catch (e) {
        debugPrint('⚠️ Skip asset row: $e');
      }
    }

    return count;
  }

  /// Import transactions (existing code - no changes)
  Future<int> _importTransactions(
    List<String> headers,
    List<List<dynamic>> rows,
  ) async {
    int count = 0;
    final categories = await _categoryRepo.getAll();
    final categoryMap = {for (var c in categories) c.name.toLowerCase(): c.id};

    final dateIdx = _findColumn(headers, ['date']);
    final typeIdx = _findColumn(headers, ['type']);
    final amountIdx = _findColumn(headers, ['amount']);
    final currencyIdx = _findColumn(headers, ['currency']);
    final categoryIdx = _findColumn(headers, ['category']);
    final categorySplitsIdx = _findColumn(headers, ['categorysplits']);
    final noteIdx = _findColumn(headers, ['note', 'notes']);

    if (dateIdx == -1 || typeIdx == -1 || amountIdx == -1) {
      throw Exception('Missing required columns: date, type, amount');
    }

    for (final row in rows) {
      if (row.length <= amountIdx) continue;

      try {
        List<CategorySplit>? categorySplits;
        if (categorySplitsIdx != -1 && categorySplitsIdx < row.length) {
          final decoded = decodeCategorySplitsCsv(
            row[categorySplitsIdx].toString(),
            (name) => _findCategoryId(name, categoryMap),
          );
          if (decoded.isNotEmpty) categorySplits = decoded;
        }

        final transaction = Transaction()
          ..date = DateTime.parse(row[dateIdx].toString())
          ..type = _parseTransactionType(row[typeIdx].toString())
          ..amount = double.parse(row[amountIdx].toString())
          ..currency = currencyIdx != -1 ? row[currencyIdx].toString() : 'AED'
          ..categoryId = categorySplits != null && categorySplits.isNotEmpty
              ? categorySplits.first.categoryId
              : (categoryIdx != -1 && categoryIdx < row.length
                  ? _findCategoryId(row[categoryIdx].toString(), categoryMap)
                  : 1)
          ..categorySplits = categorySplits
          ..scope = TransactionScope.personal
          ..isPersonal = true
          ..note = noteIdx != -1 && noteIdx < row.length
              ? row[noteIdx].toString()
              : ''
          ..createdAt = DateTime.now()
          ..updatedAt = DateTime.now();

        await _transactionRepo.create(transaction);
        count++;
      } catch (e) {
        debugPrint('⚠️ Skip transaction: $e');
      }
    }

    return count;
  }

  /// Import bills (existing code - no changes needed if categories imported first)
  Future<int> _importBills(
    List<String> headers,
    List<List<dynamic>> rows,
  ) async {
    int count = 0;
    final categories = await _categoryRepo.getAll();
    final categoryMap = {for (var c in categories) c.name.toLowerCase(): c.id};

    final nameIdx = _findColumn(headers, ['name']);
    final amountIdx = _findColumn(headers, ['amount']);
    final dueDateIdx = _findColumn(headers, ['due date', 'duedate']);
    final recurrenceIdx = _findColumn(headers, ['recurrence']);
    final categoryIdx = _findColumn(headers, ['category']);

    if (nameIdx == -1 || amountIdx == -1 || dueDateIdx == -1) {
      throw Exception('Missing required columns for bills');
    }

    for (final row in rows) {
      if (row.length <= dueDateIdx) continue;

      try {
        final bill = Bill()
          ..name = row[nameIdx].toString()
          ..amount = double.parse(row[amountIdx].toString())
          ..currency = 'AED'
          ..categoryId = categoryIdx != -1 && categoryIdx < row.length
              ? _findCategoryId(row[categoryIdx].toString(), categoryMap)
              : 1
          ..dueDate = DateTime.parse(row[dueDateIdx].toString())
          ..nextDueDate = DateTime.parse(row[dueDateIdx].toString())
          ..recurrence = recurrenceIdx != -1 && recurrenceIdx < row.length
              ? _parseBillRecurrence(row[recurrenceIdx].toString())
              : BillRecurrence.oneTime
          ..status = BillStatus.pending
          ..createdAt = DateTime.now()
          ..updatedAt = DateTime.now();

        await _billRepo.create(bill, isRestore: true);
        count++;
      } catch (e) {
        debugPrint('⚠️ Skip bill: $e');
      }
    }

    return count;
  }

  /// Import tasks (existing code - no changes)
  Future<int> _importTasks(
    List<String> headers,
    List<List<dynamic>> rows,
  ) async {
    int count = 0;

    final titleIdx        = _findColumn(headers, ['title']);
    final descIdx         = _findColumn(headers, ['description', 'desc']);
    final dueDateIdx      = _findColumn(headers, ['due date', 'duedate']);
    final priorityIdx     = _findColumn(headers, ['priority']);
    final taskTypeIdx     = _findColumn(headers, ['task type', 'tasktype', 'type']);
    final reminderOnlyIdx = _findColumn(headers, ['reminder only', 'reminderonly']);
    final isRecurringIdx  = _findColumn(headers, ['is recurring', 'recurring']);
    final recTypeIdx      = _findColumn(headers, ['recurrence type', 'recurrencetype']);
    final recIntervalIdx  = _findColumn(headers, ['recurrence interval', 'recurrenceinterval']);
    final reminderTimesIdx= _findColumn(headers, ['reminder times', 'remindertimes']);
    final subTasksIdx     = _findColumn(headers, ['sub tasks', 'subtasks']);
    final isCompletedIdx  = _findColumn(headers, ['completed', 'is completed']);
    final completedAtIdx  = _findColumn(headers, ['completed at']);

    if (titleIdx == -1) {
      throw Exception('Missing required column: title');
    }

    String cell(List<dynamic> row, int idx) =>
        (idx != -1 && idx < row.length) ? row[idx].toString() : '';

    // CSV has no seriesId column, so dedupe recurring rows by
    // title+schedule+dueDate — prevents re-importing the same export from
    // forking a brand-new duplicate series each time (same root cause as the
    // JSON backup-restore duplication bug).
    String? recurringSignature(TaskItem t) {
      if (!t.isRecurring || t.dueDate == null) return null;
      return '${t.title}_${t.recurrenceType.index}_${t.recurrenceInterval}_'
          '${t.dueDate!.millisecondsSinceEpoch}';
    }

    final existingTasks = await _taskRepo.getAll();
    final seenSignatures =
        existingTasks.map(recurringSignature).whereType<String>().toSet();

    for (final row in rows) {
      if (row.length <= titleIdx) continue;

      try {
        final isCompleted = cell(row, isCompletedIdx).toUpperCase() == 'YES';
        final completedAtStr = cell(row, completedAtIdx);
        final completedAt = completedAtStr.isNotEmpty
            ? DateTime.tryParse(completedAtStr)
            : null;

        // Parse pipe-separated reminder times
        final rtStr = cell(row, reminderTimesIdx);
        final reminderTimes = rtStr.isEmpty
            ? <DateTime>[]
            : rtStr
                .split('|')
                .map((s) => DateTime.tryParse(s.trim()))
                .whereType<DateTime>()
                .toList();

        // Parse pipe-separated sub-tasks "[x] title" or "[ ] title"
        final stStr = cell(row, subTasksIdx);
        final subTasks = stStr.isEmpty
            ? <SubTask>[]
            : stStr.split('|').map((s) {
                final done = s.trimLeft().startsWith('[x]');
                final title = s
                    .replaceFirst(RegExp(r'^\[.\]\s*'), '')
                    .trim();
                return SubTask()
                  ..uid = ''
                  ..title = title
                  ..isCompleted = done;
              }).toList();

        final isRecurring = cell(row, isRecurringIdx).toUpperCase() == 'YES';
        final recType = isRecurring
            ? _parseRecurrenceType(cell(row, recTypeIdx))
            : RecurrenceType.weekly;
        final recInterval =
            int.tryParse(cell(row, recIntervalIdx)) ?? 1;

        final task = TaskItem()
          ..title = row[titleIdx].toString()
          ..description = cell(row, descIdx).isEmpty ? null : cell(row, descIdx)
          ..dueDate = cell(row, dueDateIdx).isEmpty
              ? null
              : DateTime.tryParse(cell(row, dueDateIdx))
          ..priority = _parseTaskPriority(cell(row, priorityIdx))
          ..taskType = _parseTaskType(cell(row, taskTypeIdx))
          ..isReminderOnly = cell(row, reminderOnlyIdx).toUpperCase() == 'YES'
          ..isRecurring = isRecurring
          ..recurrenceType = recType
          ..recurrenceInterval = recInterval
          ..reminderTimes = reminderTimes
          ..subTasks = subTasks
          ..isCompleted = isCompleted
          ..completedAt = completedAt
          ..createdAt = DateTime.now()
          ..updatedAt = DateTime.now();

        final signature = recurringSignature(task);
        if (signature != null && seenSignatures.contains(signature)) {
          continue; // already have this occurrence of this recurring task
        }

        await _taskRepo.create(task, isRestore: true);
        if (signature != null) seenSignatures.add(signature);
        count++;
      } catch (e) {
        debugPrint('⚠️ Skip task: $e');
      }
    }

    return count;
  }

  /// Import services (now assets exist!)
  Future<int> _importServices(
    List<String> headers,
    List<List<dynamic>> rows,
  ) async {
    int count = 0;
    final assets = await _assetRepo.getAll();
    final assetMap = {for (var a in assets) a.name.toLowerCase(): a.id};

    final assetIdx = _findColumn(headers, ['asset name', 'asset']);
    final serviceTypeIdx = _findColumn(headers, ['service type', 'type']);
    final lastServiceIdx = _findColumn(headers, [
      'last service date',
      'last service',
    ]);
    final intervalIdx = _findColumn(headers, ['interval', 'days']);
    final costIdx = _findColumn(headers, ['cost']);
    final notesIdx = _findColumn(headers, ['notes', 'note']);

    if (assetIdx == -1 || serviceTypeIdx == -1 || lastServiceIdx == -1) {
      throw Exception('Missing required columns for services');
    }

    for (final row in rows) {
      if (row.length <= lastServiceIdx) continue;

      try {
        final assetName = row[assetIdx].toString().toLowerCase().trim();
        final assetId = assetMap[assetName];

        if (assetId == null) {
          debugPrint('⚠️ Asset not found: "$assetName" - skipping service');
          continue;
        }

        final service = ServiceRecord()
          ..assetId = assetId
          ..serviceType = row[serviceTypeIdx].toString()
          ..lastServiceDate = DateTime.parse(row[lastServiceIdx].toString())
          ..intervalDays = intervalIdx != -1 && intervalIdx < row.length
              ? int.tryParse(row[intervalIdx].toString()) ?? 0
              : 0
          ..nextDueDate = null
          ..cost =
              costIdx != -1 &&
                  costIdx < row.length &&
                  row[costIdx].toString().isNotEmpty
              ? double.tryParse(row[costIdx].toString())
              : null
          ..notes = notesIdx != -1 && notesIdx < row.length
              ? row[notesIdx].toString()
              : ''
          ..createdAt = DateTime.now()
          ..updatedAt = DateTime.now();

        await _serviceRepo.create(service);
        count++;
      } catch (e) {
        debugPrint('⚠️ Skip service: $e');
      }
    }

    return count;
  }

  /// Import recurring transactions
  Future<int> _importRecurring(
    List<String> headers,
    List<List<dynamic>> rows,
  ) async {
    int count = 0;
    final categories = await _categoryRepo.getAll();
    final categoryMap = {for (var c in categories) c.name.toLowerCase(): c.id};

    final titleIdx = _findColumn(headers, ['title']);
    final typeIdx = _findColumn(headers, ['type']);
    final amountIdx = _findColumn(headers, ['amount']);
    final categoryIdx = _findColumn(headers, ['category']);
    final frequencyIdx = _findColumn(headers, ['frequency']);
    final startDateIdx = _findColumn(headers, ['start date']);
    final notesIdx = _findColumn(headers, ['notes', 'note']);

    if (titleIdx == -1 || typeIdx == -1 || amountIdx == -1) {
      throw Exception('Missing required columns for recurring');
    }

    for (final row in rows) {
      if (row.length <= amountIdx) continue;

      try {
        final recurring = RecurringTransaction()
          ..title = row[titleIdx].toString()
          ..type = _parseTransactionType(row[typeIdx].toString())
          ..amount = double.parse(row[amountIdx].toString())
          ..currency = 'AED'
          ..categoryId = categoryIdx != -1 && categoryIdx < row.length
              ? _findCategoryId(row[categoryIdx].toString(), categoryMap)
              : 1
          ..frequency = frequencyIdx != -1 && frequencyIdx < row.length
              ? _parseRecurringFrequency(row[frequencyIdx].toString())
              : RecurringFrequency.monthly
          ..startDate = startDateIdx != -1 && startDateIdx < row.length
              ? DateTime.parse(row[startDateIdx].toString())
              : DateTime.now()
          ..nextDueDate = DateTime.now()
          ..isActive = true
          ..lastGeneratedDate = DateTime.now()
          ..note = notesIdx != -1 && notesIdx < row.length
              ? row[notesIdx].toString()
              : ''
          ..createdAt = DateTime.now()
          ..updatedAt = DateTime.now();

        await _recurringRepo.create(recurring);
        count++;
        debugPrint('✅ Imported recurring: ${recurring.title}');
      } catch (e) {
        debugPrint('⚠️ Skip recurring: $e');
      }
    }

    return count;
  }

  // Helper methods
  int _findColumn(List<String> headers, List<String> possibleNames) {
    for (final name in possibleNames) {
      final idx = headers.indexWhere((h) => h.contains(name));
      if (idx != -1) return idx;
    }
    return -1;
  }

  int _findCategoryId(String categoryName, Map<String, int> categoryMap) {
    final key = categoryName.toLowerCase().trim();
    return categoryMap[key] ?? 1;
  }

  TransactionType _parseTransactionType(String type) {
    final lower = type.toLowerCase();
    if (lower.contains('income')) return TransactionType.income;
    return TransactionType.expense;
  }

  BillRecurrence _parseBillRecurrence(String recurrence) {
    final lower = recurrence.toLowerCase();
    if (lower.contains('monthly')) return BillRecurrence.monthly;
    if (lower.contains('yearly')) return BillRecurrence.yearly;
    return BillRecurrence.oneTime;
  }

  TaskPriority _parseTaskPriority(String priority) {
    final lower = priority.toLowerCase();
    if (lower.contains('high')) return TaskPriority.high;
    if (lower.contains('low')) return TaskPriority.low;
    return TaskPriority.medium;
  }

  TaskType _parseTaskType(String type) {
    final lower = type.toLowerCase();
    if (lower.contains('work')) return TaskType.work;
    if (lower.contains('shopping')) return TaskType.shopping;
    if (lower.contains('health')) return TaskType.health;
    if (lower.contains('birthday')) return TaskType.birthday;
    if (lower.contains('appointment')) return TaskType.appointment;
    if (lower.contains('financial')) return TaskType.financial;
    if (lower.contains('custom')) return TaskType.custom;
    return TaskType.personal;
  }

  RecurrenceType _parseRecurrenceType(String value) {
    final lower = value.toLowerCase();
    if (lower.contains('daily')) return RecurrenceType.daily;
    if (lower.contains('biweekly') || lower.contains('bi-weekly')) {
      return RecurrenceType.biweekly;
    }
    if (lower.contains('weekly')) return RecurrenceType.weekly;
    if (lower.contains('monthly')) return RecurrenceType.monthly;
    if (lower.contains('yearly') || lower.contains('annual')) {
      return RecurrenceType.yearly;
    }
    return RecurrenceType.weekly;
  }

  CategoryType _parseCategoryType(String type) {
    final lower = type.toLowerCase();
    if (lower.contains('money')) return CategoryType.money;
    if (lower.contains('task')) return CategoryType.tasks;
    return CategoryType.money;
  }

  AssetGroup _parseAssetGroup(String group) {
    final lower = group.toLowerCase();
    if (lower.contains('vehicle')) return AssetGroup.vehicle;
    if (lower.contains('home')) return AssetGroup.home;
    if (lower.contains('office')) return AssetGroup.office;
    if (lower.contains('electronic')) return AssetGroup.other;
    return AssetGroup.other;
  }

  RecurringFrequency _parseRecurringFrequency(String frequency) {
    final lower = frequency.toLowerCase();
    if (lower.contains('daily')) return RecurringFrequency.daily;
    if (lower.contains('weekly')) return RecurringFrequency.weekly;
    if (lower.contains('monthly')) return RecurringFrequency.monthly;
    if (lower.contains('yearly')) return RecurringFrequency.yearly;
    return RecurringFrequency.monthly;
  }
}
