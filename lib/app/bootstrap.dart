import 'dart:async';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:isar_community/isar.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:lifeflow/core/utils/encryption_service.dart';
import 'package:lifeflow/data/models/bill.dart';
import 'package:lifeflow/data/models/account.dart';
import 'package:lifeflow/data/models/transaction.dart';
import 'package:lifeflow/data/repositories/recurring_transaction_repository.dart';
import 'package:uuid/uuid.dart';
import 'package:lifeflow/firebase_options.dart';
import 'package:lifeflow/services/backup_reminder_service.dart';
import 'package:lifeflow/services/currency_service.dart';
import '../core/platform/platform_info.dart';
import '../data/local/isar_service.dart';
import '../data/repositories/category_repository.dart';
import '../services/notifications/notification_service.dart';
import '../services/purchase_service.dart';
import '../data/repositories/bill_repository.dart';
import '../data/repositories/task_repository.dart';
import '../data/repositories/service_repository.dart';
//import '../data/local/migrate_categories.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_crashlytics/firebase_crashlytics.dart';
import 'package:firebase_analytics/firebase_analytics.dart';
// import 'firebase_options.dart';

Future<void> bootstrap(FutureOr<Widget> Function() builder) async {
  WidgetsFlutterBinding.ensureInitialized();

  await SystemChrome.setPreferredOrientations([DeviceOrientation.portraitUp]);

  await _initializeFirebase();

  // Open DB once here before building the app
  await IsarService.open();

  // Now build and run the app
  runApp(await builder());

  Future.microtask(() => _initializeInBackground());
}

// Initialize Firebase and Crashlytics
Future<void> _initializeFirebase() async {
  try {
    // Initialize Firebase
    await Firebase.initializeApp(
      options: DefaultFirebaseOptions.currentPlatform,
    );

    // ✅ Setup Crashlytics error handlers
    // Catch all Flutter framework errors
    FlutterError.onError = (errorDetails) {
      FirebaseCrashlytics.instance.recordFlutterFatalError(errorDetails);

      // Also print to console in debug mode
      if (kDebugMode) {
        FlutterError.presentError(errorDetails);
      }
    };

    // Catch all async errors not caught by Flutter
    PlatformDispatcher.instance.onError = (error, stack) {
      FirebaseCrashlytics.instance.recordError(error, stack, fatal: true);
      return true; // Prevents error from propagating
    };

    // ✅ Initialize Analytics (optional but recommended)
    await FirebaseAnalytics.instance.setAnalyticsCollectionEnabled(true);

    if (kDebugMode) {
      debugPrint('✅ Firebase initialized successfully');
      debugPrint('✅ Crashlytics enabled');
      debugPrint('✅ Analytics enabled');
    }
  } catch (e, stackTrace) {
    // If Firebase fails to initialize, log it but don't crash the app
    if (kDebugMode) {
      debugPrint('❌ Firebase initialization failed: $e');
      debugPrint('Stack trace: $stackTrace');
    }

    // App can still run without Firebase (Isar will work)
    // But you should fix this before production!
  }
}

/// Background initialization (runs while splash screen shows)
Future<void> _initializeInBackground() async {
  try {
    // Initialize encryption
    await EncryptionService.instance.initialize();

    // Seed categories (only runs once on first launch)
    await CategoryRepository().seedDefaultCategories();

    // Migrate pre-account transactions to a Default Account (runs once)
    await _migrateTransactionsToDefaultAccount();

    await CurrencyService.instance.initialize();

    // Initialize in-app purchases
    await PurchaseService.instance.init();

    // Initialize notifications. On a brand-new install the permission
    // prompts wait for the welcome setup's "Reminders" step, which explains
    // why first; everyone else is asked here as before.
    final prefs = await SharedPreferences.getInstance();
    final isNewInstall = prefs.getBool('first_launch') ?? true;
    await NotificationService.instance.initialize(
      askPermissions: !isNewInstall,
    );

    // Re-post the Quick Add persistent notification / restart the Back Tap
    // foreground service if the user left them enabled — neither survives
    // an app process kill / device reboot on its own. Android only.
    if (PlatformInfo.hasAndroidShortcuts) {
      await _restoreQuickAddNotification();
      await _restoreBackTapService();
    }

    // // ADD THESE 3 LINES:
    // final prefs = await SharedPreferences.getInstance();
    // await prefs.remove('backup_reminder_frequency');
    // debugPrint('Cleared old backup reminder data');

    // ADD THIS: Check if backup reminder is due
    await BackupReminderService.instance.checkAndNotify();

    // Reschedule notifications (heavy operation)
    await _rescheduleAllNotifications();

    // Generate recurring transactions
    await _generateRecurringTransactions();

    debugPrint('🎉 Background initialization complete!');
  } catch (e, stackTrace) {
    debugPrint('⚠️ Background initialization error: $e');
    // Don't crash the app - it's already running!
    // ✅ Log initialization errors to Crashlytics
    await FirebaseCrashlytics.instance.recordError(
      e,
      stackTrace,
      reason: 'Background initialization failed',
      fatal: false,
    );
  }
}

// Re-show the "Quick Add" persistent notification if the user turned it on
// in Settings — the OS clears it when the app process is killed, and it
// won't survive a device reboot on its own, so re-post it on every cold
// start of the main app.
const _settingsChannel = MethodChannel('com.watermelon.lifeflow/settings');
const _quickAddNotificationKey = 'settings_quick_add_notification';

Future<void> _restoreQuickAddNotification() async {
  try {
    final prefs = await SharedPreferences.getInstance();
    final backTapEnabled = prefs.getBool(_backTapKey) ?? false;
    // If Back Tap is on, _restoreBackTapService() re-posts the shared
    // notification itself — skip here to avoid a redundant duplicate post.
    if (backTapEnabled) return;
    final enabled = prefs.getBool(_quickAddNotificationKey) ?? false;
    if (!enabled) return;
    await _settingsChannel.invokeMethod('showQuickAddNotification');
  } catch (e) {
    debugPrint('⚠️ Failed to restore Quick Add notification: $e');
  }
}

const _backTapKey = 'settings_back_tap_enabled';

Future<void> _restoreBackTapService() async {
  try {
    final prefs = await SharedPreferences.getInstance();
    final enabled = prefs.getBool(_backTapKey) ?? false;
    if (!enabled) return;
    await _settingsChannel.invokeMethod('startBackTapService');
  } catch (e) {
    debugPrint('⚠️ Failed to restore Back Tap service: $e');
  }
}

// Reschedule all pending notifications
Future<void> _rescheduleAllNotifications() async {
  try {
    final billRepo = BillRepository();
    final taskRepo = TaskRepository();
    final serviceRepo = ServiceRepository();

    // Get all pending bills
    final bills = await billRepo.getAll();
    for (final bill in bills) {
      if (bill.status != BillStatus.paid &&
          bill.nextDueDate.isAfter(DateTime.now())) {
        await NotificationService.instance.scheduleBillReminder(bill);
      }
    }

    // Get all incomplete tasks and reschedule their reminders
    final tasks = await taskRepo.getAll();
    for (final task in tasks) {
      if (!task.isCompleted && task.dueDate != null) {
        await NotificationService.instance.scheduleTaskReminders(task);
      }
    }

    // Get all upcoming recurring services (filter out one-time)
    final services = await serviceRepo.getAll();
    for (final service in services) {
      if (service.nextDueDate != null && // Only recurring services
          service.nextDueDate!.isAfter(DateTime.now())) {
        await NotificationService.instance.scheduleServiceReminder(service);
      }
    }

    //debugPrint('Rescheduled all notifications on app start');
  } catch (e, stackTrace) {
    // debugPrint('⚠️ Error rescheduling notifications: $e');
    // ✅ Log notification errors to Crashlytics
    await FirebaseCrashlytics.instance.recordError(
      e,
      stackTrace,
      reason: 'Failed to reschedule notifications',
      fatal: false,
    );
  }
}

/// One-time migration: assigns all pre-account transactions to a Default Account.
/// Runs only when there are existing transactions but no accounts yet.
Future<void> _migrateTransactionsToDefaultAccount() async {
  try {
    final isar = IsarService.db;

    // Skip if accounts already exist — migration already done or user created accounts
    final accountCount = await isar.accounts.count();
    if (accountCount > 0) return;

    // Skip if there are no transactions to migrate
    final unassigned = await isar.transactions
        .filter()
        .accountIdIsNull()
        .findAll();
    if (unassigned.isEmpty) return;

    final currency = CurrencyService.instance.code;

    final defaultAccount = Account()
      ..uid = const Uuid().v4()
      ..name = 'Default Account'
      ..type = AccountType.bankAccount
      ..currency = currency
      ..initialBalance = 0
      ..color = 0xFF2196F3
      ..iconKey = 'bank'
      ..createdAt = DateTime.now()
      ..updatedAt = DateTime.now();

    final accountId = await isar.writeTxn(() async {
      return isar.accounts.put(defaultAccount);
    });

    await isar.writeTxn(() async {
      for (final txn in unassigned) {
        txn.accountId = accountId;
        txn.updatedAt = DateTime.now();
      }
      await isar.transactions.putAll(unassigned);
    });

    debugPrint(
      '✅ Migrated ${unassigned.length} transactions to Default Account',
    );
  } catch (e, stackTrace) {
    debugPrint('⚠️ Account migration error: $e');
    await FirebaseCrashlytics.instance.recordError(
      e,
      stackTrace,
      reason: 'Failed to migrate transactions to default account',
      fatal: false,
    );
  }
}

// Generate due recurring transactions
Future<void> _generateRecurringTransactions() async {
  try {
    final recurringRepo = RecurringTransactionRepository();
    final count = await recurringRepo.generateDueTransactions();
    if (count > 0) {
      // debugPrint('Auto-generated $count recurring transaction(s)');
    }
  } catch (e, stackTrace) {
    // debugPrint('⚠️ Failed to generate recurring transactions: $e');
    // ✅ Log recurring transaction errors to Crashlytics
    await FirebaseCrashlytics.instance.recordError(
      e,
      stackTrace,
      reason: 'Failed to generate recurring transactions',
      fatal: false,
    );
  }
}
