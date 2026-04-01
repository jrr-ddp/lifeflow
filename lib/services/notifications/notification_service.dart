import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:flutter_timezone/flutter_timezone.dart';
import 'package:timezone/timezone.dart' as tz;
import 'package:timezone/data/latest_all.dart' as tz;
import '../../data/models/bill.dart';
import '../../data/models/task_item.dart';
import '../../data/models/service_record.dart';

// MethodChannel for native Android helpers (notification settings + alarm URI)
const _settingsChannel = MethodChannel('com.WaterMelon.lifeflow/settings');

class NotificationService {
  NotificationService._();
  static final NotificationService instance = NotificationService._();

  final FlutterLocalNotificationsPlugin _notifications =
      FlutterLocalNotificationsPlugin();

  bool _initialized = false;
  String? _alarmSoundUri; // fetched from native on first init

  // ── Initialise ─────────────────────────────────────────────────────────────

  Future<void> initialize() async {
    if (_initialized) return;

    try {
      // 1. Timezone — use the device's actual local timezone
      tz.initializeTimeZones();
      final timeZoneName = await FlutterTimezone.getLocalTimezone();
      tz.setLocalLocation(tz.getLocation(timeZoneName));

      // 2. Flutter local notifications plugin
      const androidSettings =
          AndroidInitializationSettings('@mipmap/ic_launcher');
      const iosSettings = DarwinInitializationSettings(
        requestAlertPermission: true,
        requestBadgePermission: true,
        requestSoundPermission: true,
      );
      await _notifications.initialize(
        const InitializationSettings(
            android: androidSettings, iOS: iosSettings),
        onDidReceiveNotificationResponse: _onNotificationTapped,
      );

      // 3. Request permissions (Android 13+ / iOS)
      await _requestPermissions();

      // 4. Fetch alarm sound URI from native (used for 'strong' channel)
      try {
        _alarmSoundUri = await _settingsChannel
            .invokeMethod<String>('getAlarmSoundUri');
      } catch (_) {
        // not critical — strong channel falls back to default sound
      }

      // 5. Create all channels upfront so sounds are set correctly
      await _createNotificationChannels();

      _initialized = true;
    } catch (e, st) {
      if (kDebugMode) {
        print('❌ NotificationService.initialize error: $e');
        print(st);
      }
      rethrow;
    }
  }

  // ── Channel creation ───────────────────────────────────────────────────────

  Future<void> _createNotificationChannels() async {
    final androidImpl = _notifications
        .resolvePlatformSpecificImplementation<
            AndroidFlutterLocalNotificationsPlugin>();
    if (androidImpl == null) return;

    // ── Task channels ──────────────────────────────────────────────────────

    // Light: appears silently in shade, brief default sound
    await androidImpl.createNotificationChannel(
      const AndroidNotificationChannel(
        'tasks_light_channel',
        'Light Alerts',
        description: 'Quiet task reminders — appears in notification shade with brief sound',
        importance: Importance.defaultImportance,
        playSound: true,
      ),
    );

    // Medium: heads-up (peek) banner + sound when screen is on
    await androidImpl.createNotificationChannel(
      const AndroidNotificationChannel(
        'tasks_medium_channel',
        'Medium Alerts',
        description: 'Task reminders with heads-up banner and sound',
        importance: Importance.high,
        playSound: true,
      ),
    );

    // Strong: max importance + alarm/ringtone sound + full-screen intent
    await androidImpl.createNotificationChannel(
      AndroidNotificationChannel(
        'tasks_strong_channel',
        'Strong Alerts',
        description:
            'Urgent reminders with full-screen alert and alarm sound',
        importance: Importance.max,
        playSound: true,
        sound: _alarmSoundUri != null
            ? UriAndroidNotificationSound(_alarmSoundUri!)
            : null, // null = use channel default (notification sound)
      ),
    );

    // ── Other channels ─────────────────────────────────────────────────────

    await androidImpl.createNotificationChannel(
      const AndroidNotificationChannel(
        'bills_channel',
        'Bill Reminders',
        description: 'Reminders for upcoming bills',
        importance: Importance.high,
        playSound: true,
      ),
    );

    await androidImpl.createNotificationChannel(
      const AndroidNotificationChannel(
        'services_channel',
        'Service Reminders',
        description: 'Reminders for upcoming services',
        importance: Importance.high,
        playSound: true,
      ),
    );

    await androidImpl.createNotificationChannel(
      const AndroidNotificationChannel(
        'test_channel',
        'Test Notifications',
        description: 'Test notifications',
        importance: Importance.max,
        playSound: true,
      ),
    );
  }

  // ── Permissions ────────────────────────────────────────────────────────────

  Future<void> _requestPermissions() async {
    final androidImpl = _notifications
        .resolvePlatformSpecificImplementation<
            AndroidFlutterLocalNotificationsPlugin>();

    if (androidImpl != null) {
      await androidImpl.requestNotificationsPermission();
      await androidImpl.requestExactAlarmsPermission();
    }

    final iosImpl = _notifications
        .resolvePlatformSpecificImplementation<
            IOSFlutterLocalNotificationsPlugin>();
    if (iosImpl != null) {
      await iosImpl.requestPermissions(
          alert: true, badge: true, sound: true);
    }
  }

  /// Returns true if exact alarms are permitted on this device.
  Future<bool> canScheduleExactAlarms() async {
    final androidImpl = _notifications
        .resolvePlatformSpecificImplementation<
            AndroidFlutterLocalNotificationsPlugin>();
    if (androidImpl == null) return true;
    return (await androidImpl.requestExactAlarmsPermission()) ?? false;
  }

  // ── Notification tap ───────────────────────────────────────────────────────

  void _onNotificationTapped(NotificationResponse response) {
    if (kDebugMode) print('Notification tapped: ${response.payload}');
  }

  // ── Task Notifications ─────────────────────────────────────────────────────

  /// Schedule reminders for a task.
  /// Uses `task.reminderTimes` if set, otherwise defaults to 9 AM on due date.
  /// ID scheme: 50000 + task.id * 10 + index  (up to 10 reminders)
  Future<void> scheduleTaskReminders(TaskItem task) async {
    if (!_initialized) await initialize();
    if (task.dueDate == null || task.isCompleted) return;

    await cancelTaskNotifications(task.id);

    final now = DateTime.now();
    final dueDate = task.dueDate!;

    List<DateTime> times;
    if (task.reminderTimes.isNotEmpty) {
      times = task.reminderTimes;
    } else {
      // Default: 9 AM on the due date. If that's already past (e.g. task set
      // for today after 9 AM), fall back to 15 minutes from now so the user
      // still gets reminded instead of silently getting no notification.
      final defaultTime =
          DateTime(dueDate.year, dueDate.month, dueDate.day, 9, 0);
      times = [
        defaultTime.isAfter(now)
            ? defaultTime
            : now.add(const Duration(minutes: 15))
      ];
    }

    final intensity = task.notificationIntensity;

    // Per-intensity channel + presentation settings
    final channelId = switch (intensity) {
      NotificationIntensity.light  => 'tasks_light_channel',
      NotificationIntensity.medium => 'tasks_medium_channel',
      NotificationIntensity.strong => 'tasks_strong_channel',
    };
    final channelName = switch (intensity) {
      NotificationIntensity.light  => 'Light Alerts',
      NotificationIntensity.medium => 'Medium Alerts',
      NotificationIntensity.strong => 'Strong Alerts',
    };
    final importance = switch (intensity) {
      NotificationIntensity.light  => Importance.defaultImportance,
      NotificationIntensity.medium => Importance.high,
      NotificationIntensity.strong => Importance.max,
    };
    final priority = intensity == NotificationIntensity.strong
        ? Priority.max
        : Priority.high;
    final fullScreenIntent = intensity == NotificationIntensity.strong;
    // Sound: strong uses alarm URI if available, others use channel default
    final AndroidNotificationSound? sound = (intensity == NotificationIntensity.strong &&
            _alarmSoundUri != null)
        ? UriAndroidNotificationSound(_alarmSoundUri!)
        : null;

    final isReminder = task.isReminderOnly;
    final title = isReminder
        ? '🔔 Reminder'
        : switch (intensity) {
            NotificationIntensity.strong => '🚨 Urgent Task',
            NotificationIntensity.medium => '⏰ Task Reminder',
            NotificationIntensity.light  => '✅ Task',
          };
    final body =
        isReminder ? 'Reminder: ${task.title}' : 'Task due: ${task.title}';

    for (var i = 0; i < times.length && i < 10; i++) {
      final reminderTime = times[i];
      if (!reminderTime.isAfter(now)) continue;

      final notifId = 50000 + task.id * 10 + i;

      try {
        await _notifications.zonedSchedule(
          notifId,
          title,
          body,
          tz.TZDateTime.from(reminderTime, tz.local),
          NotificationDetails(
            android: AndroidNotificationDetails(
              channelId,
              channelName,
              importance: importance,
              priority: priority,
              icon: '@mipmap/ic_launcher',
              playSound: true,
              sound: sound,
              fullScreenIntent: fullScreenIntent,
              // alarm category: lets Strong bypass DND + triggers true
              // full-screen overlay on locked screen
              category: fullScreenIntent
                  ? AndroidNotificationCategory.alarm
                  : null,
              enableVibration: intensity != NotificationIntensity.light,
              channelShowBadge: true,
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
        if (kDebugMode) {
          print('✅ Scheduled notif $notifId for task "${task.title}" at $reminderTime (intensity: $intensity)');
        }
      } catch (e) {
        if (kDebugMode) print('❌ Failed to schedule notif $notifId: $e');
      }
    }
  }

  /// Cancel all notifications for a task.
  Future<void> cancelTaskNotifications(int taskId) async {
    for (var i = 0; i < 10; i++) {
      await _notifications.cancel(50000 + taskId * 10 + i);
    }
    await _notifications.cancel(taskId + 20000); // legacy
  }

  // Backward-compat alias
  Future<void> scheduleTaskReminder(TaskItem task) =>
      scheduleTaskReminders(task);

  // ── Bill Notifications ─────────────────────────────────────────────────────

  Future<void> scheduleBillReminder(Bill bill) async {
    if (!_initialized) await initialize();

    final now = DateTime.now();
    final dueDate = bill.nextDueDate;
    if (dueDate.isBefore(now)) return;

    const details = NotificationDetails(
      android: AndroidNotificationDetails(
        'bills_channel',
        'Bill Reminders',
        importance: Importance.high,
        priority: Priority.high,
        icon: '@mipmap/ic_launcher',
        playSound: true,
      ),
      iOS: DarwinNotificationDetails(
          presentAlert: true, presentBadge: true, presentSound: true),
    );

    // 1 day before at 9 AM
    final dayBefore = DateTime(
        dueDate.year, dueDate.month, dueDate.day - 1, 9, 0);
    if (dayBefore.isAfter(now)) {
      await _notifications.zonedSchedule(
        bill.id,
        '💰 Bill Reminder',
        '${bill.name} is due tomorrow (${bill.currency} ${bill.amount.toStringAsFixed(2)})',
        tz.TZDateTime.from(dayBefore, tz.local),
        details,
        androidScheduleMode: AndroidScheduleMode.exactAllowWhileIdle,
        payload: 'bill_${bill.id}',
      );
    }

    // On due date at 9 AM
    final dueDay = DateTime(dueDate.year, dueDate.month, dueDate.day, 9, 0);
    if (dueDay.isAfter(now)) {
      await _notifications.zonedSchedule(
        bill.id + 10000,
        '⚠️ Bill Due Today',
        '${bill.name} is due today (${bill.currency} ${bill.amount.toStringAsFixed(2)})',
        tz.TZDateTime.from(dueDay, tz.local),
        const NotificationDetails(
          android: AndroidNotificationDetails(
            'bills_channel',
            'Bill Reminders',
            importance: Importance.max,
            priority: Priority.max,
            icon: '@mipmap/ic_launcher',
            playSound: true,
          ),
          iOS: DarwinNotificationDetails(
              presentAlert: true, presentBadge: true, presentSound: true),
        ),
        androidScheduleMode: AndroidScheduleMode.exactAllowWhileIdle,
        payload: 'bill_${bill.id}',
      );
    }
  }

  // ── Service Notifications ──────────────────────────────────────────────────

  Future<void> scheduleServiceReminder(ServiceRecord service) async {
    if (!_initialized) await initialize();
    if (service.nextDueDate == null) return;

    final now = DateTime.now();
    final dueDate = service.nextDueDate!;
    if (dueDate.isBefore(now)) return;

    const details = NotificationDetails(
      android: AndroidNotificationDetails(
        'services_channel',
        'Service Reminders',
        importance: Importance.high,
        priority: Priority.high,
        icon: '@mipmap/ic_launcher',
        playSound: true,
      ),
      iOS: DarwinNotificationDetails(
          presentAlert: true, presentBadge: true, presentSound: true),
    );

    final sevenDaysBefore = DateTime(
        dueDate.year, dueDate.month, dueDate.day - 7, 9, 0);
    if (sevenDaysBefore.isAfter(now)) {
      await _notifications.zonedSchedule(
        service.id + 30000,
        '🔧 Service Reminder',
        '${service.serviceType} due in 7 days',
        tz.TZDateTime.from(sevenDaysBefore, tz.local),
        details,
        androidScheduleMode: AndroidScheduleMode.exactAllowWhileIdle,
        payload: 'service_${service.id}',
      );
    }

    final dueDay =
        DateTime(dueDate.year, dueDate.month, dueDate.day, 9, 0);
    if (dueDay.isAfter(now)) {
      await _notifications.zonedSchedule(
        service.id + 40000,
        '⚠️ Service Due Today',
        '${service.serviceType} is due today',
        tz.TZDateTime.from(dueDay, tz.local),
        const NotificationDetails(
          android: AndroidNotificationDetails(
            'services_channel',
            'Service Reminders',
            importance: Importance.max,
            priority: Priority.max,
            icon: '@mipmap/ic_launcher',
            playSound: true,
          ),
          iOS: DarwinNotificationDetails(
              presentAlert: true, presentBadge: true, presentSound: true),
        ),
        androidScheduleMode: AndroidScheduleMode.exactAllowWhileIdle,
        payload: 'service_${service.id}',
      );
    }
  }

  // ── Settings & System ──────────────────────────────────────────────────────

  /// Opens the app's notification settings page in Android system settings
  /// so the user can customise sounds per channel.
  Future<void> openNotificationSettings() async {
    if (defaultTargetPlatform != TargetPlatform.android) return;
    try {
      await _settingsChannel.invokeMethod('openNotificationSettings');
    } catch (e) {
      if (kDebugMode) print('openNotificationSettings error: $e');
    }
  }

  Future<void> cancelNotification(int id) async {
    await _notifications.cancel(id);
    await _notifications.cancel(id + 10000);
  }

  Future<void> cancelAllNotifications() async {
    await _notifications.cancelAll();
  }

  Future<List<PendingNotificationRequest>> getPendingNotifications() async {
    return _notifications.pendingNotificationRequests();
  }

  Future<bool> areNotificationsEnabled() async {
    final androidImpl = _notifications
        .resolvePlatformSpecificImplementation<
            AndroidFlutterLocalNotificationsPlugin>();
    if (androidImpl != null) {
      return (await androidImpl.areNotificationsEnabled()) ?? false;
    }
    return true;
  }

  // ── Test notification ──────────────────────────────────────────────────────

  Future<void> showTestNotification() async {
    if (!_initialized) await initialize();
    await _notifications.show(
      0,
      '🎉 Notifications Working!',
      'LifeFlow will remind you about bills, tasks and services',
      const NotificationDetails(
        android: AndroidNotificationDetails(
          'test_channel',
          'Test Notifications',
          importance: Importance.max,
          priority: Priority.max,
          playSound: true,
        ),
        iOS: DarwinNotificationDetails(
            presentAlert: true, presentBadge: true, presentSound: true),
      ),
    );
  }

  // ── Legacy helpers kept for backward compat ────────────────────────────────

  Future<void> rescheduleAll() async {}

  Future<void> scheduleImmediateBillTest(
    String billName,
    double amount,
    String currency,
    DateTime scheduledTime,
  ) async {
    if (!_initialized) await initialize();
    await _notifications.zonedSchedule(
      99999,
      '💰 Bill Reminder',
      '$billName is due soon ($currency ${amount.toStringAsFixed(2)})',
      tz.TZDateTime.from(scheduledTime, tz.local),
      const NotificationDetails(
        android: AndroidNotificationDetails(
          'bills_channel',
          'Bill Reminders',
          importance: Importance.max,
          priority: Priority.max,
          playSound: true,
        ),
        iOS: DarwinNotificationDetails(
            presentAlert: true, presentBadge: true, presentSound: true),
      ),
      androidScheduleMode: AndroidScheduleMode.exactAllowWhileIdle,
      payload: 'test_bill',
    );
  }
}
