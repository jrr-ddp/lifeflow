import 'package:flutter/foundation.dart';
import 'dart:io';
import 'package:csv/csv.dart';
import 'package:archive/archive_io.dart';
import 'package:lifeflow/data/repositories/recurring_transaction_repository.dart';
import 'package:path_provider/path_provider.dart';
import 'package:share_plus/share_plus.dart';
import 'package:intl/intl.dart';
import '../data/repositories/transaction_repository.dart';
import '../data/repositories/bill_repository.dart';
import '../data/repositories/task_repository.dart';
import '../data/repositories/service_repository.dart';
import '../data/repositories/category_repository.dart';
import '../data/repositories/account_repository.dart';
import '../data/repositories/transfer_repository.dart';
import '../data/models/transaction.dart';
import '../data/models/bill.dart';
import '../core/utils/category_splits_csv.dart';
import '../core/utils/csv_safety.dart';

/// Export Data Types
enum ExportDataType { transactions, bills, tasks, services }

/// Date Filter Options
enum DateFilterType { allTime, thisMonth, thisYear, customRange }

/// Export Configuration
class ExportConfig {
  final Set<ExportDataType> dataTypes;
  final DateFilterType dateFilter;
  final DateTime? startDate;
  final DateTime? endDate;

  ExportConfig({
    required this.dataTypes,
    this.dateFilter = DateFilterType.allTime,
    this.startDate,
    this.endDate,
  });

  /// Check if date is in range
  bool isDateInRange(DateTime date) {
    switch (dateFilter) {
      case DateFilterType.allTime:
        return true;
      case DateFilterType.thisMonth:
        final now = DateTime.now();
        return date.year == now.year && date.month == now.month;
      case DateFilterType.thisYear:
        final now = DateTime.now();
        return date.year == now.year;
      case DateFilterType.customRange:
        if (startDate == null || endDate == null) return true;
        // Whole days: from the start of [startDate] up to the end of
        // [endDate] (an entry later on the last day is still included).
        final from = DateTime(startDate!.year, startDate!.month, startDate!.day);
        final to = DateTime(endDate!.year, endDate!.month, endDate!.day + 1);
        return !date.isBefore(from) && date.isBefore(to);
    }
  }

  String get filterDescription {
    switch (dateFilter) {
      case DateFilterType.allTime:
        return 'All Time';
      case DateFilterType.thisMonth:
        return DateFormat('MMMM yyyy').format(DateTime.now());
      case DateFilterType.thisYear:
        return DateTime.now().year.toString();
      case DateFilterType.customRange:
        if (startDate != null && endDate != null) {
          return '${DateFormat('MMM dd, yyyy').format(startDate!)} - ${DateFormat('MMM dd, yyyy').format(endDate!)}';
        }
        return 'Custom Range';
    }
  }
}

/// CSV Export Service - ENHANCED VERSION
/// Supports individual exports and date filters!
class CsvExportService {
  static final CsvExportService _instance = CsvExportService._internal();
  factory CsvExportService() => _instance;
  CsvExportService._internal();

  final _dateFormat = DateFormat('yyyy-MM-dd');
  final _dateTimeFormat = DateFormat('yyyy-MM-dd HH:mm:ss');

  static String _csvSafe(String value) => csvSafe(value);

  /// Keeps the time when there is one, so re-importing matches the original
  /// record exactly (date-only rows never matched the same item restored
  /// from a backup, which keeps the time).
  String _dateKeepTime(DateTime d) => (d.hour == 0 && d.minute == 0)
      ? _dateFormat.format(d)
      : _dateTimeFormat.format(d);

  static const _dayNames = ['MON', 'TUE', 'WED', 'THU', 'FRI', 'SAT', 'SUN'];

  /// 1..7 (Mon..Sun) → "MON|WED|FRI".
  static String _weekdayNames(List<int> days) => ([...days]..sort())
      .where((d) => d >= 1 && d <= 7)
      .map((d) => _dayNames[d - 1])
      .join('|');

  /// Export all data (original functionality - unchanged)
  Future<void> exportAllData() async {
    await exportData(
      ExportConfig(
        dataTypes: {
          ExportDataType.transactions,
          ExportDataType.bills,
          ExportDataType.tasks,
          ExportDataType.services,
        },
      ),
    );
  }

  /// Export data with custom configuration
  Future<void> exportData(ExportConfig config) async {
    try {
      // Get temporary directory
      final tempDir = await getTemporaryDirectory();
      final exportDir = Directory('${tempDir.path}/lifeflow_export');

      // Create export directory
      if (await exportDir.exists()) {
        await exportDir.delete(recursive: true);
      }
      await exportDir.create(recursive: true);

      // Export selected data types
      if (config.dataTypes.contains(ExportDataType.transactions)) {
        await _exportTransactions(exportDir.path, config);
      }
      if (config.dataTypes.contains(ExportDataType.bills)) {
        await _exportBills(exportDir.path, config);
      }
      if (config.dataTypes.contains(ExportDataType.tasks)) {
        await _exportTasks(exportDir.path, config);
      }
      if (config.dataTypes.contains(ExportDataType.services)) {
        await _exportServices(exportDir.path, config);
      }
      await _exportCategories(exportDir.path, config);
      await _exportAssets(exportDir.path, config);
      await _exportRecurring(exportDir.path, config);
      await _exportAccounts(exportDir.path);
      await _exportTransfers(exportDir.path);
      // Create summary
      await _exportSummary(exportDir.path, config);

      // Share files
      if (config.dataTypes.length == 1) {
        // Single file export - share CSV directly
        await _shareSingleFile(exportDir.path, config);
      } else {
        // Multiple files - create ZIP
        await _shareZipFile(exportDir.path, tempDir.path, config);
      }

      // Clean up
      await exportDir.delete(recursive: true);
    } catch (e) {
      debugPrint('❌ CSV Export Error: $e');
      rethrow;
    }
  }

  /// Share single CSV file
  Future<void> _shareSingleFile(String sourceDir, ExportConfig config) async {
    final dir = Directory(sourceDir);
    final files = dir.listSync();

    // The folder also holds reference files (categories, accounts, …);
    // share the one for the type that was actually chosen.
    final wanted = '${config.dataTypes.first.name}.csv';
    final csvFiles = files
        .whereType<File>()
        .where((f) => f.uri.pathSegments.last == wanted)
        .toList();

    if (csvFiles.isEmpty) return;

    final file = csvFiles.first;
    final fileName = file.path.split('/').last.split('.').first;

    //  FIX: Create file with proper timestamp
    final timestamp = _getFileTimestamp(config);
    final newFileName = '${fileName}_$timestamp.csv';
    final tempDir = await getTemporaryDirectory();
    final renamedFile = File('${tempDir.path}/$newFileName');
    await file.copy(renamedFile.path);

    //  FIX: Check share result
    final result = await Share.shareXFiles(
      [XFile(renamedFile.path)],
      subject: 'LifeFlow ${fileName.toUpperCase()} Export',
      text: 'Your LifeFlow $fileName data (${config.filterDescription})',
    );

    // Clean up
    await renamedFile.delete();

    //  FIX: Throw error if cancelled
    if (result.status == ShareResultStatus.dismissed) {
      throw Exception('Export cancelled by user');
    }
  }

  /// Share ZIP file - FIXED VERSION
  Future<void> _shareZipFile(
    String sourceDir,
    String targetDir,
    ExportConfig config,
  ) async {
    final zipFilePath = await _createZipArchive(sourceDir, targetDir, config);

    //  FIX: Check share result
    final result = await Share.shareXFiles(
      [XFile(zipFilePath)],
      subject: 'LifeFlow Data Export',
      text: 'Your LifeFlow data export (${config.filterDescription})',
    );

    // Clean up ZIP
    await File(zipFilePath).delete();

    //  FIX: Throw error if cancelled
    if (result.status == ShareResultStatus.dismissed) {
      throw Exception('Export cancelled by user');
    }
  }

  ///  NEW METHOD: Get file timestamp based on filter
  String _getFileTimestamp(ExportConfig config) {
    switch (config.dateFilter) {
      case DateFilterType.allTime:
        return 'AllTime';
      case DateFilterType.thisMonth:
        final now = DateTime.now();
        return DateFormat('MMMyyyy').format(now); // Mar2026
      case DateFilterType.thisYear:
        return DateTime.now().year.toString(); // 2026
      case DateFilterType.customRange:
        if (config.startDate != null && config.endDate != null) {
          return '${DateFormat('ddMMMyyyy').format(config.startDate!)}_to_${DateFormat('ddMMMyyyy').format(config.endDate!)}';
        }
        return 'Custom';
    }
  }

  /// Export transactions to CSV (with date filter)
  Future<void> _exportTransactions(String dirPath, ExportConfig config) async {
    final allTransactions = await TransactionRepository().getAll();
    final categories = await CategoryRepository().getAll();
    final accounts = await AccountRepository().getAll();

    // Apply date filter
    final transactions = allTransactions
        .where((t) => config.isDateInRange(t.date))
        .toList();

    // Create category/account lookup maps
    final categoryMap = {for (var c in categories) c.id: c.name};
    final accountMap = {for (var a in accounts) a.id: a.name};

    final List<List<dynamic>> rows = [
      // Header with filter info
      ['LifeFlow Transactions Export'],
      ['Period', config.filterDescription],
      ['Exported At', _dateTimeFormat.format(DateTime.now())],
      [],
      // Data header
      [
        'Date',
        'Type',
        'Amount',
        'Currency',
        'Category',
        'CategorySplits',
        'Scope',
        'Note',
        'Account',
        'Created At',
      ],
    ];

    // Data rows
    for (var t in transactions) {
      final categorySplitsStr = encodeCategorySplitsCsv(
        t.categorySplits,
        categoryMap,
      );

      rows.add([
        _dateKeepTime(t.date),
        t.type.name.toUpperCase(),
        t.amount.toStringAsFixed(2),
        t.currency,
        categoryMap[t.categoryId] ?? 'Unknown',
        categorySplitsStr,
        t.scope.name.toUpperCase(),
        _csvSafe(t.note ?? ''),
        t.accountId != null ? (accountMap[t.accountId] ?? '') : '',
        _dateTimeFormat.format(t.createdAt),
      ]);
    }

    // Write to file
    final csv = const ListToCsvConverter().convert(rows);
    final file = File('$dirPath/transactions.csv');
    await file.writeAsString(csv);

    debugPrint(' Exported ${transactions.length} transactions');
  }

  /// Export bills to CSV (with date filter)
  Future<void> _exportBills(String dirPath, ExportConfig config) async {
    final allBills = await BillRepository().getAll();
    final categories = await CategoryRepository().getAll();
    final accounts = await AccountRepository().getAll();
    final categoryMap = {for (var c in categories) c.id: c.name};
    final accountMap = {for (var a in accounts) a.id: a.name};

    // Apply date filter
    final bills = allBills
        .where((b) => config.isDateInRange(b.nextDueDate))
        .toList();

    final List<List<dynamic>> rows = [
      // Header with filter info
      ['LifeFlow Bills Export'],
      ['Period', config.filterDescription],
      ['Exported At', _dateTimeFormat.format(DateTime.now())],
      [],
      // Data header
      [
        'Name',
        'Amount',
        'Currency',
        'Due Date',
        'Next Due Date',
        'Recurrence',
        'Status',
        'Category',
        'Last Paid At',
        'Remind At',
        'Account',
        'Created At',
        'Updated At',
      ],
    ];

    // Data rows
    for (var b in bills) {
      rows.add([
        _csvSafe(b.name),
        b.amount.toStringAsFixed(2),
        b.currency,
        _dateFormat.format(b.dueDate),
        _dateFormat.format(b.nextDueDate),
        b.recurrence.name.toUpperCase(),
        b.status.name.toUpperCase(),
        categoryMap[b.categoryId] ?? 'Unknown',
        b.lastPaidAt != null ? _dateTimeFormat.format(b.lastPaidAt!) : '',
        b.remindAt != null ? _dateTimeFormat.format(b.remindAt!) : '',
        b.accountId != null ? (accountMap[b.accountId] ?? '') : '',
        _dateTimeFormat.format(b.createdAt),
        _dateTimeFormat.format(b.updatedAt),
      ]);
    }

    // Write to file
    final csv = const ListToCsvConverter().convert(rows);
    final file = File('$dirPath/bills.csv');
    await file.writeAsString(csv);

    debugPrint(' Exported ${bills.length} bills');
  }

  /// Export tasks to CSV (with date filter)
  Future<void> _exportTasks(String dirPath, ExportConfig config) async {
    final allTasks = await TaskRepository().getAll();

    // Apply date filter (use dueDate or createdAt if no dueDate)
    final tasks = allTasks
        .where((t) => config.isDateInRange(t.dueDate ?? t.createdAt))
        .toList();

    final List<List<dynamic>> rows = [
      // Header with filter info
      ['LifeFlow Tasks Export'],
      ['Period', config.filterDescription],
      ['Exported At', _dateTimeFormat.format(DateTime.now())],
      [],
      // Data header
      [
        'Title',
        'Description',
        'Due Date',
        'Priority',
        'Task Type',
        'Reminder Only',
        'Is Recurring',
        'Recurrence Type',
        'Recurrence Interval',
        'Repeat Days',
        'Repeat Ends',
        'Max Occurrences',
        'Series ID',
        'Series Paused',
        'Skipped',
        'Reminder Times',
        'Sub Tasks',
        'Completed',
        'Completed At',
        'Remind At',
        'Linked Transaction ID',
        'Created At',
        'Updated At',
      ],
    ];

    // Data rows
    for (var t in tasks) {
      final reminderTimesStr = t.reminderTimes
          .map(_dateTimeFormat.format)
          .join('|');
      final subTasksStr = t.subTasks
          .map((s) => '${s.isCompleted ? '[x]' : '[ ]'} ${s.title}')
          .join('|');

      rows.add([
        _csvSafe(t.title),
        _csvSafe(t.description ?? ''),
        t.dueDate != null ? _dateKeepTime(t.dueDate!) : '',
        t.priority.name.toUpperCase(),
        t.taskType.name.toUpperCase(),
        t.isReminderOnly ? 'YES' : 'NO',
        t.isRecurring ? 'YES' : 'NO',
        t.isRecurring ? t.recurrenceType.name.toUpperCase() : '',
        t.isRecurring ? t.recurrenceInterval.toString() : '',
        t.isRecurring ? _weekdayNames(t.recurrenceDays) : '',
        t.recurrenceEndDate != null ? _dateFormat.format(t.recurrenceEndDate!) : '',
        t.recurrenceMaxOccurrences?.toString() ?? '',
        t.seriesId ?? '',
        t.isSeriesPaused ? 'YES' : 'NO',
        t.isSkipped ? 'YES' : 'NO',
        reminderTimesStr,
        subTasksStr,
        t.isCompleted ? 'YES' : 'NO',
        t.completedAt != null ? _dateTimeFormat.format(t.completedAt!) : '',
        t.remindAt != null ? _dateTimeFormat.format(t.remindAt!) : '',
        t.linkedTransactionId?.toString() ?? '',
        _dateTimeFormat.format(t.createdAt),
        _dateTimeFormat.format(t.updatedAt),
      ]);
    }

    // Write to file
    final csv = const ListToCsvConverter().convert(rows);
    final file = File('$dirPath/tasks.csv');
    await file.writeAsString(csv);

    debugPrint(' Exported ${tasks.length} tasks');
  }

  /// Export services to CSV (with date filter)
  Future<void> _exportServices(String dirPath, ExportConfig config) async {
    final allServices = await ServiceRepository().getAll();
    final assets = await AssetRepository().getAll();
    final accounts = await AccountRepository().getAll();

    // Apply date filter
    final services = allServices
        .where((s) => config.isDateInRange(s.lastServiceDate))
        .toList();

    // Create asset/account lookup maps
    final assetMap = {for (var a in assets) a.id: a.name};
    final accountMap = {for (var a in accounts) a.id: a.name};

    final List<List<dynamic>> rows = [
      // Header with filter info
      ['LifeFlow Services Export'],
      ['Period', config.filterDescription],
      ['Exported At', _dateTimeFormat.format(DateTime.now())],
      [],
      // Data header
      [
        'Asset Name',
        'Service Type',
        'Last Service Date',
        'Interval (Days)',
        'Next Due Date',
        'Remind At',
        'Cost',
        'Currency',
        'Notes',
        'Account',
        'Created At',
        'Updated At',
      ],
    ];

    // Data rows
    for (var s in services) {
      rows.add([
        assetMap[s.assetId] ?? 'Unknown Asset',
        _csvSafe(s.serviceType),
        _dateFormat.format(s.lastServiceDate),
        s.intervalDays.toString(),
        s.nextDueDate != null ? _dateFormat.format(s.nextDueDate!) : '',
        s.remindAt != null ? _dateTimeFormat.format(s.remindAt!) : '',
        s.cost?.toStringAsFixed(2) ?? '',
        s.currency ?? '',
        _csvSafe(s.notes ?? ''),
        s.accountId != null ? (accountMap[s.accountId] ?? '') : '',
        _dateTimeFormat.format(s.createdAt),
        _dateTimeFormat.format(s.updatedAt),
      ]);
    }

    // Write to file
    final csv = const ListToCsvConverter().convert(rows);
    final file = File('$dirPath/services.csv');
    await file.writeAsString(csv);

    debugPrint(' Exported ${services.length} services');
  }

  /// Export categories to CSV
  Future<void> _exportCategories(String dirPath, ExportConfig config) async {
    final categories = await CategoryRepository().getAll();

    final List<List<dynamic>> rows = [
      // Header with filter info
      ['LifeFlow Categories Export'],
      ['Exported At', _dateTimeFormat.format(DateTime.now())],
      [],
      // Data header
      ['Name', 'Icon Key', 'Type', 'Is Custom', 'Is Favorite', 'Created At'],
    ];

    // Data rows
    for (var c in categories) {
      rows.add([
        c.name,
        c.iconKey,
        c.type.name.toUpperCase(),
        c.isCustom ? 'YES' : 'NO',
        c.isFavorite ? 'YES' : 'NO',
        _dateTimeFormat.format(c.createdAt),
      ]);
    }

    // Write to file
    final csv = const ListToCsvConverter().convert(rows);
    final file = File('$dirPath/categories.csv');
    await file.writeAsString(csv);

    debugPrint('✅ Exported ${categories.length} categories');
  }

  /// Export assets to CSV
  Future<void> _exportAssets(String dirPath, ExportConfig config) async {
    final assets = await AssetRepository().getAll();

    final List<List<dynamic>> rows = [
      // Header with filter info
      ['LifeFlow Assets Export'],
      ['Exported At', _dateTimeFormat.format(DateTime.now())],
      [],
      // Data header
      ['Name', 'Group', 'Created At'],
    ];

    // Data rows
    for (var a in assets) {
      rows.add([
        a.name,
        a.group.name.toUpperCase(),
        _dateTimeFormat.format(a.createdAt),
      ]);
    }

    // Write to file
    final csv = const ListToCsvConverter().convert(rows);
    final file = File('$dirPath/assets.csv');
    await file.writeAsString(csv);

    debugPrint('✅ Exported ${assets.length} assets');
  }

  /// Export recurring transactions to CSV
  Future<void> _exportRecurring(String dirPath, ExportConfig config) async {
    final recurring = await RecurringTransactionRepository().getAll();
    final categories = await CategoryRepository().getAll();
    final accounts = await AccountRepository().getAll();
    final categoryMap = {for (var c in categories) c.id: c.name};
    final accountMap = {for (var a in accounts) a.id: a.name};

    final List<List<dynamic>> rows = [
      // Header with filter info
      ['LifeFlow Recurring Transactions Export'],
      ['Exported At', _dateTimeFormat.format(DateTime.now())],
      [],
      // Data header
      [
        'Title',
        'Type',
        'Amount',
        'Currency',
        'Category',
        'Frequency',
        'Start Date',
        'Next Due Date',
        'Is Active',
        'Last Generated',
        'Notes',
        'Account',
        'Created At',
      ],
    ];

    // Data rows
    for (var r in recurring) {
      rows.add([
        _csvSafe(r.title),
        r.type.name.toUpperCase(),
        r.amount.toStringAsFixed(2),
        r.currency,
        categoryMap[r.categoryId] ?? 'Unknown',
        r.frequency.name.toUpperCase(),
        _dateFormat.format(r.startDate),
        _dateFormat.format(r.nextDueDate!),
        r.isActive ? 'YES' : 'NO',
        r.lastGeneratedDate != null
            ? _dateFormat.format(r.lastGeneratedDate!)
            : '',
        _csvSafe(r.note ?? ''),
        r.accountId != null ? (accountMap[r.accountId] ?? '') : '',
        _dateTimeFormat.format(r.createdAt),
      ]);
    }

    // Write to file
    final csv = const ListToCsvConverter().convert(rows);
    final file = File('$dirPath/recurring.csv');
    await file.writeAsString(csv);

    debugPrint('✅ Exported ${recurring.length} recurring transactions');
  }

  /// Export accounts to CSV
  Future<void> _exportAccounts(String dirPath) async {
    final accounts = await AccountRepository().getAll();

    final List<List<dynamic>> rows = [
      ['LifeFlow Accounts Export'],
      ['Exported At', _dateTimeFormat.format(DateTime.now())],
      [],
      [
        'Name',
        'Type',
        'Currency',
        'Initial Balance',
        'Credit Limit',
        'Statement Closing Day',
        'Payment Due Day',
        'Notes',
        'Is Archived',
        'Created At',
      ],
    ];

    for (var a in accounts) {
      rows.add([
        _csvSafe(a.name),
        a.type.name.toUpperCase(),
        a.currency,
        a.initialBalance.toStringAsFixed(2),
        a.creditLimit?.toStringAsFixed(2) ?? '',
        a.statementClosingDay?.toString() ?? '',
        a.paymentDueDay?.toString() ?? '',
        _csvSafe(a.notes ?? ''),
        a.isArchived ? 'YES' : 'NO',
        _dateTimeFormat.format(a.createdAt),
      ]);
    }

    final csv = const ListToCsvConverter().convert(rows);
    final file = File('$dirPath/accounts.csv');
    await file.writeAsString(csv);

    debugPrint('✅ Exported ${accounts.length} accounts');
  }

  /// Export transfers to CSV
  Future<void> _exportTransfers(String dirPath) async {
    final transfers = await TransferRepository().getAll();
    final accounts = await AccountRepository().getAll();
    final accountMap = {for (var a in accounts) a.id: a.name};

    final List<List<dynamic>> rows = [
      ['LifeFlow Transfers Export'],
      ['Exported At', _dateTimeFormat.format(DateTime.now())],
      [],
      ['From Account', 'To Account', 'Amount', 'Currency', 'Date', 'Note', 'Created At'],
    ];

    for (var t in transfers) {
      rows.add([
        accountMap[t.fromAccountId] ?? 'Unknown',
        accountMap[t.toAccountId] ?? 'Unknown',
        t.amount.toStringAsFixed(2),
        t.currency,
        _dateKeepTime(t.date),
        _csvSafe(t.note ?? ''),
        _dateTimeFormat.format(t.createdAt),
      ]);
    }

    final csv = const ListToCsvConverter().convert(rows);
    final file = File('$dirPath/transfers.csv');
    await file.writeAsString(csv);

    debugPrint('✅ Exported ${transfers.length} transfers');
  }

  /// Export summary statistics
  Future<void> _exportSummary(String dirPath, ExportConfig config) async {
    // Load all data
    final allTransactions = await TransactionRepository().getAll();
    final allBills = await BillRepository().getAll();
    final allTasks = await TaskRepository().getAll();
    final allServices = await ServiceRepository().getAll();

    // Apply date filters
    final transactions = allTransactions
        .where((t) => config.isDateInRange(t.date))
        .toList();
    final bills = allBills
        .where((b) => config.isDateInRange(b.nextDueDate))
        .toList();
    final tasks = allTasks
        .where((t) => config.isDateInRange(t.dueDate ?? t.createdAt))
        .toList();
    final services = allServices
        .where((s) => config.isDateInRange(s.lastServiceDate))
        .toList();

    // Calculate totals
    final totalIncome = transactions
        .where((t) => t.type == TransactionType.income)
        .fold(0.0, (sum, t) => sum + t.amount);

    final totalExpense = transactions
        .where((t) => t.type == TransactionType.expense)
        .fold(0.0, (sum, t) => sum + t.amount);

    final pendingBills = bills
        .where((b) => b.status == BillStatus.pending)
        .length;
    final paidBills = bills.where((b) => b.status == BillStatus.paid).length;
    final overdueBills = bills
        .where((b) => b.status == BillStatus.overdue)
        .length;

    final completedTasks = tasks.where((t) => t.isCompleted).length;
    final pendingTasks = tasks.where((t) => !t.isCompleted).length;

    final List<List<dynamic>> rows = [
      ['LifeFlow Data Export Summary'],
      ['Export Date', _dateTimeFormat.format(DateTime.now())],
      ['Period', config.filterDescription],
      [
        'Data Types',
        config.dataTypes.map((e) => e.name).join(', ').toUpperCase(),
      ],
      [],
    ];

    if (config.dataTypes.contains(ExportDataType.transactions)) {
      rows.addAll([
        ['TRANSACTIONS'],
        ['Total Transactions', transactions.length],
        ['Total Income', 'AED ${totalIncome.toStringAsFixed(2)}'],
        ['Total Expense', 'AED ${totalExpense.toStringAsFixed(2)}'],
        [
          'Net Balance',
          'AED ${(totalIncome - totalExpense).toStringAsFixed(2)}',
        ],
        [],
      ]);
    }

    if (config.dataTypes.contains(ExportDataType.bills)) {
      rows.addAll([
        ['BILLS'],
        ['Total Bills', bills.length],
        ['Pending Bills', pendingBills],
        ['Paid Bills', paidBills],
        ['Overdue Bills', overdueBills],
        [],
      ]);
    }

    if (config.dataTypes.contains(ExportDataType.tasks)) {
      rows.addAll([
        ['TASKS'],
        ['Total Tasks', tasks.length],
        ['Completed Tasks', completedTasks],
        ['Pending Tasks', pendingTasks],
        [],
      ]);
    }

    if (config.dataTypes.contains(ExportDataType.services)) {
      rows.addAll([
        ['SERVICES'],
        ['Total Service Records', services.length],
        [],
      ]);
    }

    // Write to file
    final csv = const ListToCsvConverter().convert(rows);
    final file = File('$dirPath/summary.csv');
    await file.writeAsString(csv);

    debugPrint(' Created summary report');
  }

  /// Create ZIP archive of all CSV files
  Future<String> _createZipArchive(
    String sourceDir,
    String targetDir,
    ExportConfig config,
  ) async {
    final timestamp = DateFormat('yyyyMMdd_HHmmss').format(DateTime.now());
    final zipFilePath = '$targetDir/lifeflow_export_$timestamp.zip';

    // Create encoder
    final encoder = ZipFileEncoder();
    encoder.create(zipFilePath);

    // Add all CSV files
    final dir = Directory(sourceDir);
    final files = dir.listSync();

    for (var entity in files) {
      if (entity is File && entity.path.endsWith('.csv')) {
        encoder.addFile(entity);
      }
    }

    encoder.close();

    debugPrint(' Created ZIP archive: $zipFilePath');
    return zipFilePath;
  }

  /// Export selected modules (for Settings UI)
  Future<void> exportSelectedModules(List<String> selectedModules) async {
    final Set<ExportDataType> dataTypes = {};

    for (final module in selectedModules) {
      switch (module.toLowerCase()) {
        case 'transactions':
          dataTypes.add(ExportDataType.transactions);
          break;
        case 'bills':
          dataTypes.add(ExportDataType.bills);
          break;
        case 'tasks':
          dataTypes.add(ExportDataType.tasks);
          break;
        case 'services':
          dataTypes.add(ExportDataType.services);
          break;
      }
    }

    await exportData(
      ExportConfig(dataTypes: dataTypes, dateFilter: DateFilterType.allTime),
    );
  }

  /// Export all data as ZIP (for Settings UI)
  Future<void> exportAllAsZip() async {
    await exportData(
      ExportConfig(
        dataTypes: {
          ExportDataType.transactions,
          ExportDataType.bills,
          ExportDataType.tasks,
          ExportDataType.services,
        },
        dateFilter: DateFilterType.allTime,
      ),
    );
  }
}
