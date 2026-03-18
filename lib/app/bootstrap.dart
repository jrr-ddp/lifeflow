import 'dart:async';
import 'package:flutter/widgets.dart';
import 'package:lifeflow/core/utils/encryption_service.dart';
import 'package:lifeflow/data/models/bill.dart';
import 'package:lifeflow/data/repositories/recurring_transaction_repository.dart';
import 'package:lifeflow/services/backup_reminder_service.dart';
import 'package:lifeflow/services/currency_service.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../data/local/isar_service.dart';
import '../data/repositories/category_repository.dart';
import '../services/notifications/notification_service.dart';
import '../data/repositories/bill_repository.dart';
import '../data/repositories/task_repository.dart';
import '../data/repositories/service_repository.dart';
//import '../data/local/migrate_categories.dart';

Future<void> bootstrap(FutureOr<Widget> Function() builder) async {
  WidgetsFlutterBinding.ensureInitialized();

  // Open DB once here before building the app
  await IsarService.open();

  // Now build and run the app
  runApp(await builder());

  // await EncryptionService.instance.initialize();

  // // Seed default categories on first run
  // await CategoryRepository().seedDefaultCategories();

  // // Run migration once
  // //await CategoryMigration.addDefaultCategories();

  // // Fix orphaned categories (run this to clean up existing data)
  // //await CategoryRepository().fixOrphanedCategories();

  // // Initialize notifications
  // await NotificationService.instance.initialize();

  // // Reschedule all notifications on app start
  // await _rescheduleAllNotifications();

  // // Auto-generate due recurring transactions
  // await _generateRecurringTransactions();
  Future.microtask(() => _initializeInBackground());
}

/// Background initialization (runs while splash screen shows)
Future<void> _initializeInBackground() async {
  try {
    // Initialize encryption
    await EncryptionService.instance.initialize();

    // Seed categories (only runs once on first launch)
    await CategoryRepository().seedDefaultCategories();

    await CurrencyService.instance.initialize();

    // Initialize notifications
    await NotificationService.instance.initialize();

    // // ✅ ADD THESE 3 LINES:
    // final prefs = await SharedPreferences.getInstance();
    // await prefs.remove('backup_reminder_frequency');
    // print('✅ Cleared old backup reminder data');

    // ADD THIS: Check if backup reminder is due
    await BackupReminderService.instance.checkAndNotify();

    // Reschedule notifications (heavy operation)
    await _rescheduleAllNotifications();

    // Generate recurring transactions
    await _generateRecurringTransactions();

    print('🎉 Background initialization complete!');
  } catch (e) {
    print('⚠️ Background initialization error: $e');
    // Don't crash the app - it's already running!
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

    // Get all incomplete tasks
    final tasks = await taskRepo.getAll();
    for (final task in tasks) {
      if (!task.isCompleted &&
          task.dueDate != null &&
          task.dueDate!.isAfter(DateTime.now())) {
        await NotificationService.instance.scheduleTaskReminder(task);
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

    //print('Rescheduled all notifications on app start');
  } catch (e) {
    // print('⚠️ Error rescheduling notifications: $e');
  }
}

// Generate due recurring transactions
Future<void> _generateRecurringTransactions() async {
  try {
    final recurringRepo = RecurringTransactionRepository();
    final count = await recurringRepo.generateDueTransactions();
    if (count > 0) {
      // print('Auto-generated $count recurring transaction(s)');
    }
  } catch (e) {
    // print('⚠️ Failed to generate recurring transactions: $e');
  }
}
