import 'package:isar_community/isar.dart';
import 'package:path_provider/path_provider.dart';

import '../models/session.dart';
import '../models/transaction.dart';
import '../models/bill.dart';
import '../models/task_item.dart';
import '../models/asset.dart';
import '../models/service_record.dart';
import '../models/category.dart';
import '../models/app_settings.dart';
import '../models/recurring_transaction.dart';
import '../models/account.dart';
import '../models/transfer.dart';

class IsarService {
  IsarService._();
  static final IsarService instance = IsarService._();

  static Isar? _isar;
  static Future<Isar>? _openFuture;

  /// Call once at startup
  static Future<Isar> open() async {
    // Return cached database if already open
    if (_isar != null) {
      return _isar!;
    }

    // Return pending future if already opening
    if (_openFuture != null) {
      return _openFuture!;
    }

    // Create and cache the opening future to prevent concurrent opens
    _openFuture = _performOpen();

    try {
      final result = await _openFuture!;
      _isar = result;
      return result;
    } finally {
      _openFuture = null;
    }
  }

  static Future<Isar> _performOpen() async {
    final dir = await getApplicationDocumentsDirectory();

    final isar = await Isar.open(
      [
        SessionSchema,
        TransactionSchema,
        BillSchema,
        TaskItemSchema,
        AssetSchema,
        ServiceRecordSchema,
        CategorySchema,
        AppSettingsSchema,
        RecurringTransactionSchema,
        AccountSchema,
        TransferSchema,
      ],
      directory: dir.path,
      inspector: true,
    );

    return isar;
  }

  /// Use ONLY after open() or ensureInitialized()
  static Isar get db {
    final isar = _isar;
    if (isar == null) {
      throw StateError(
        'Bad state: Isar has not been opened. Call IsarService.open() first. '
        '_isar is null, _openFuture is ${_openFuture != null ? 'pending' : 'null'}',
      );
    }
    return isar;
  }

  /// Ensures the database is initialized before returning
  static Future<Isar> ensureInitialized() async {
    if (_isar != null) {
      return _isar!;
    }
    return open();
  }
}
