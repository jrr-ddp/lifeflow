import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:timezone/timezone.dart' as tz;
import 'package:timezone/data/latest_all.dart' as tz;
import '../../data/models/bill.dart';
import '../../data/models/task_item.dart';
import '../../data/models/service_record.dart';

class NotificationService {
  NotificationService._();
  static final NotificationService instance = NotificationService._();

  final FlutterLocalNotificationsPlugin _notifications =
      FlutterLocalNotificationsPlugin();

  bool _initialized = false;

  // Initialize notification service
  Future<void> initialize() async {
    if (_initialized) return;

    try {
      // Initialize timezone
      tz.initializeTimeZones();

      // Set local location to ensure proper timezone handling
      final String timeZoneName = 'Asia/Dubai'; // Default to UAE timezone
      tz.setLocalLocation(tz.getLocation(timeZoneName));

      // Android settings with proper channel configuration
      const androidSettings = AndroidInitializationSettings(
        '@mipmap/ic_launcher',
      );

      // iOS settings
      const iosSettings = DarwinInitializationSettings(
        requestAlertPermission: true,
        requestBadgePermission: true,
        requestSoundPermission: true,
      );

      const initSettings = InitializationSettings(
        android: androidSettings,
        iOS: iosSettings,
      );

      final initialized = await _notifications.initialize(
        initSettings,
        onDidReceiveNotificationResponse: _onNotificationTapped,
      );

      if (initialized == false) {
        //print('⚠️ Notification initialization returned false');
      }

      // Request permissions
      await _requestPermissions();

      _initialized = true;
      //print('✅ Notification service initialized successfully');
    } catch (e) {
      //print('❌ Error initializing notifications: $e');
      rethrow;
    }
  }

  // Request notification permissions
  Future<void> _requestPermissions() async {
    // Android 13+ requires explicit permission
    final androidImpl = _notifications
        .resolvePlatformSpecificImplementation<
          AndroidFlutterLocalNotificationsPlugin
        >();

    if (androidImpl != null) {
      // Request notification permission (Android 13+)
      final granted = await androidImpl.requestNotificationsPermission();
      //print('📱 Notification permission granted: $granted');

      // Request exact alarm permission
      final exactAlarmGranted = await androidImpl
          .requestExactAlarmsPermission();
      //print('⏰ Exact alarm permission granted: $exactAlarmGranted');
    }

    // iOS permissions
    final iosImpl = _notifications
        .resolvePlatformSpecificImplementation<
          IOSFlutterLocalNotificationsPlugin
        >();

    if (iosImpl != null) {
      final granted = await iosImpl.requestPermissions(
        alert: true,
        badge: true,
        sound: true,
      );
      //print('🍎 iOS notification permission granted: $granted');
    }
  }

  // Handle notification tap
  void _onNotificationTapped(NotificationResponse response) {
    // Handle navigation when notification is tapped
    //print('Notification tapped: ${response.payload}');
  }

  // Schedule bill reminder
  Future<void> scheduleBillReminder(Bill bill) async {
    if (!_initialized) await initialize();

    try {
      final now = DateTime.now();
      final dueDate = bill.nextDueDate;

      //print('📅 Scheduling notification for bill: ${bill.name}');
      //print('   Due date: $dueDate');

      // Don't schedule if already passed
      if (dueDate.isBefore(now)) {
        //print('   ⏭️  Skipped - due date is in the past');
        return;
      }

      // Calculate reminder time (1 day before, at 9 AM)
      final reminderDate = DateTime(
        dueDate.year,
        dueDate.month,
        dueDate.day - 1,
        9, // 9 AM
        0,
      );

      // Only schedule if reminder is in the future
      if (reminderDate.isAfter(now)) {
        final tzReminderDate = tz.TZDateTime.from(reminderDate, tz.local);
        //print('   ⏰ Scheduling reminder for: $tzReminderDate');

        await _notifications.zonedSchedule(
          bill.id, // Use bill ID as notification ID
          '💰 Bill Reminder',
          '${bill.name} is due tomorrow (${bill.currency} ${bill.amount.toStringAsFixed(2)})',
          tzReminderDate,
          NotificationDetails(
            android: AndroidNotificationDetails(
              'bills_channel',
              'Bill Reminders',
              channelDescription: 'Reminders for upcoming bills',
              importance: Importance.high,
              priority: Priority.high,
              icon: '@mipmap/ic_launcher',
            ),
            iOS: const DarwinNotificationDetails(
              presentAlert: true,
              presentBadge: true,
              presentSound: true,
            ),
          ),
          androidScheduleMode: AndroidScheduleMode.exactAllowWhileIdle,
          payload: 'bill_${bill.id}',
        );
        //print('  Reminder scheduled successfully');
      } else {
        //print('   ⏭️  Skipped - reminder date is in the past');
      }

      // Also schedule for due date
      final dueDateReminder = DateTime(
        dueDate.year,
        dueDate.month,
        dueDate.day,
        9, // 9 AM on due date
        0,
      );

      if (dueDateReminder.isAfter(now)) {
        final tzDueDateReminder = tz.TZDateTime.from(dueDateReminder, tz.local);
        //print('   ⏰ Scheduling due date reminder for: $tzDueDateReminder');

        await _notifications.zonedSchedule(
          bill.id + 10000, // Different ID for due date notification
          '⚠️ Bill Due Today',
          '${bill.name} is due today (${bill.currency} ${bill.amount.toStringAsFixed(2)})',
          tzDueDateReminder,
          NotificationDetails(
            android: AndroidNotificationDetails(
              'bills_channel',
              'Bill Reminders',
              channelDescription: 'Reminders for upcoming bills',
              importance: Importance.max,
              priority: Priority.max,
              icon: '@mipmap/ic_launcher',
            ),
            iOS: const DarwinNotificationDetails(
              presentAlert: true,
              presentBadge: true,
              presentSound: true,
            ),
          ),
          androidScheduleMode: AndroidScheduleMode.exactAllowWhileIdle,
          payload: 'bill_${bill.id}',
        );
        //print('  Due date reminder scheduled successfully');
      }
    } catch (e) {
      //print('   ❌ Error scheduling bill notification: $e');
      rethrow;
    }
  }

  // Schedule task reminder
  Future<void> scheduleTaskReminder(TaskItem task) async {
    if (!_initialized) await initialize();
    if (task.dueDate == null) return;

    final now = DateTime.now();
    final dueDate = task.dueDate!;

    // Don't schedule if already passed
    if (dueDate.isBefore(now)) return;

    // Schedule for due date at 9 AM
    final reminderDate = DateTime(
      dueDate.year,
      dueDate.month,
      dueDate.day,
      9, // 9 AM
      0,
    );

    if (reminderDate.isAfter(now)) {
      await _notifications.zonedSchedule(
        task.id + 20000, // Offset to avoid conflicts with bills
        '✅ Task Reminder',
        'Task due today: ${task.title}',
        tz.TZDateTime.from(reminderDate, tz.local),
        NotificationDetails(
          android: AndroidNotificationDetails(
            'tasks_channel',
            'Task Reminders',
            channelDescription: 'Reminders for upcoming tasks',
            importance: Importance.high,
            priority: Priority.high,
            icon: '@mipmap/ic_launcher',
          ),
          iOS: const DarwinNotificationDetails(
            presentAlert: true,
            presentBadge: true,
            presentSound: true,
          ),
        ),
        androidScheduleMode: AndroidScheduleMode.exactAllowWhileIdle,
        payload: 'task_${task.id}',
      );
    }
  }

  // Schedule service reminder
  // Schedule service reminder
  Future<void> scheduleServiceReminder(ServiceRecord service) async {
    if (!_initialized) await initialize();

    //Check if nextDueDate is null (one-time service)
    if (service.nextDueDate == null) {
      //print('⏭️ Skipping notification for one-time service: ${service.serviceType}');
      return;
    }

    final now = DateTime.now();
    final dueDate = service.nextDueDate!; // Safe to use ! here after null check

    // Don't schedule if already passed
    if (dueDate.isBefore(now)) return;

    // Schedule 7 days before
    final sevenDaysBefore = DateTime(
      dueDate.year,
      dueDate.month,
      dueDate.day - 7,
      9, // 9 AM
      0,
    );

    if (sevenDaysBefore.isAfter(now)) {
      await _notifications.zonedSchedule(
        service.id + 30000, // Offset to avoid conflicts
        '🔧 Service Reminder',
        '${service.serviceType} due in 7 days',
        tz.TZDateTime.from(sevenDaysBefore, tz.local),
        NotificationDetails(
          android: AndroidNotificationDetails(
            'services_channel',
            'Service Reminders',
            channelDescription: 'Reminders for upcoming services',
            importance: Importance.high,
            priority: Priority.high,
            icon: '@mipmap/ic_launcher',
          ),
          iOS: const DarwinNotificationDetails(
            presentAlert: true,
            presentBadge: true,
            presentSound: true,
          ),
        ),
        androidScheduleMode: AndroidScheduleMode.exactAllowWhileIdle,
        payload: 'service_${service.id}',
      );
    }

    // Also schedule for due date
    final dueDateReminder = DateTime(
      dueDate.year,
      dueDate.month,
      dueDate.day,
      9,
      0,
    );

    if (dueDateReminder.isAfter(now)) {
      await _notifications.zonedSchedule(
        service.id + 40000,
        '⚠️ Service Due Today',
        '${service.serviceType} is due today',
        tz.TZDateTime.from(dueDateReminder, tz.local),
        NotificationDetails(
          android: AndroidNotificationDetails(
            'services_channel',
            'Service Reminders',
            channelDescription: 'Reminders for upcoming services',
            importance: Importance.max,
            priority: Priority.max,
            icon: '@mipmap/ic_launcher',
          ),
          iOS: const DarwinNotificationDetails(
            presentAlert: true,
            presentBadge: true,
            presentSound: true,
          ),
        ),
        androidScheduleMode: AndroidScheduleMode.exactAllowWhileIdle,
        payload: 'service_${service.id}',
      );
    }
  }

  // Cancel specific notification
  Future<void> cancelNotification(int id) async {
    await _notifications.cancel(id);
    await _notifications.cancel(id + 10000); // Cancel due date notification too
  }

  // Cancel all notifications
  Future<void> cancelAllNotifications() async {
    await _notifications.cancelAll();
  }

  // Show immediate notification (for testing)
  Future<void> showTestNotification() async {
    if (!_initialized) await initialize();

    await _notifications.show(
      0,
      '🎉 Notifications Enabled!',
      'LifeFlow will now remind you about bills, tasks, and services',
      const NotificationDetails(
        android: AndroidNotificationDetails(
          'test_channel',
          'Test Notifications',
          channelDescription: 'Test notifications',
          importance: Importance.max,
          priority: Priority.max,
        ),
        iOS: DarwinNotificationDetails(
          presentAlert: true,
          presentBadge: true,
          presentSound: true,
        ),
      ),
    );
  }

  // Reschedule all notifications (call this on app start)
  Future<void> rescheduleAll() async {
    // This will be called from bootstrap to reschedule notifications
    // after app restart or device reboot
    //print('Rescheduling all notifications...');
  }

  // Get all pending notifications (for debugging)
  Future<List<PendingNotificationRequest>> getPendingNotifications() async {
    return await _notifications.pendingNotificationRequests();
  }

  // Check if notifications are enabled
  Future<bool> areNotificationsEnabled() async {
    final androidImpl = _notifications
        .resolvePlatformSpecificImplementation<
          AndroidFlutterLocalNotificationsPlugin
        >();

    if (androidImpl != null) {
      final enabled = await androidImpl.areNotificationsEnabled();
      return enabled ?? false;
    }

    return true; // Assume enabled on other platforms
  }

  // Add this method for immediate testing
  Future<void> scheduleImmediateBillTest(
    String billName,
    double amount,
    String currency,
    DateTime scheduledTime,
  ) async {
    if (!_initialized) await initialize();

    try {
      final tzScheduledTime = tz.TZDateTime.from(scheduledTime, tz.local);
      //print('⏰ Scheduling test notification for: $tzScheduledTime');
      //print('   Current time: ${DateTime.now()}');
      //print(
      //  '   Time until notification: ${scheduledTime.difference(DateTime.now()).inSeconds} seconds',
      //);

      await _notifications.zonedSchedule(
        99999, // Test notification ID
        '💰 Bill Reminder',
        '$billName is due soon ($currency ${amount.toStringAsFixed(2)})',
        tzScheduledTime,
        const NotificationDetails(
          android: AndroidNotificationDetails(
            'bills_channel',
            'Bill Reminders',
            channelDescription: 'Reminders for upcoming bills',
            importance: Importance.max,
            priority: Priority.max,
            icon: '@mipmap/ic_launcher',
            playSound: true,
            enableVibration: true,
            channelShowBadge: true,
          ),
          iOS: DarwinNotificationDetails(
            presentAlert: true,
            presentBadge: true,
            presentSound: true,
          ),
        ),
        androidScheduleMode: AndroidScheduleMode.exactAllowWhileIdle,
        payload: 'test_bill',
      );

      //print('✅ Test notification scheduled successfully');

      // List all pending notifications for debugging
      final pending = await _notifications.pendingNotificationRequests();
      //print('📋 Pending notifications: ${pending.length}');
      for (final notification in pending) {
        //print('   - ID: ${notification.id}, Title: ${notification.title}');
      }
    } catch (e) {
      //print('❌ Error scheduling test notification: $e');
      rethrow;
    }
  }
}
