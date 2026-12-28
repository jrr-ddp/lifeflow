import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:flutter_timezone/flutter_timezone.dart';
import 'package:timezone/timezone.dart' as tz;
import 'package:timezone/data/latest_all.dart' as tz;
import '../../app/navigator_key.dart';
import '../../data/models/bill.dart';
import '../../data/models/task_item.dart';
import '../../data/models/service_record.dart';
import '../../features/accounts/add_transfer_screen.dart';
import '../../features/accounts/card_reminders.dart';
import '../../features/money/quick_add_screen.dart';

/// Returns the next [DateTime] at which [time] occurs at or after [now] —
/// today if [time] hasn't passed yet, otherwise tomorrow. Seeds the first
/// fire time for the daily-repeating expense reminder (the OS then repeats
/// it natively via `matchDateTimeComponents: DateTimeComponents.time`).
DateTime nextDailyOccurrence(TimeOfDay time, DateTime now) {
  var candidate = DateTime(
    now.year,
    now.month,
    now.day,
    time.hour,
    time.minute,
  );
  if (!candidate.isAfter(now)) {
    candidate = candidate.add(const Duration(days: 1));
  }
  return candidate;
}

// MethodChannel for native Android helpers (notification settings + alarm URI)
const _settingsChannel = MethodChannel('com.watermelon.lifeflow/settings');

class NotificationService {
  NotificationService._();
  static final NotificationService instance = NotificationService._();

  final FlutterLocalNotificationsPlugin _notifications =
      FlutterLocalNotificationsPlugin();

  bool _initialized = false;
  String? _alarmSoundUri; // fetched from native on first init

  // ── Initialise ─────────────────────────────────────────────────────────────

  /// [askPermissions] false skips the Android / iOS permission prompts —
  /// used on a brand-new install, where the welcome setup asks for them
  /// later with a short explanation (see [requestPermissions]).
  Future<void> initialize({bool askPermissions = true}) async {
    if (_initialized) return;

    try {
      // 1. Timezone — use the device's actual local timezone
      tz.initializeTimeZones();
      final timeZoneName = await FlutterTimezone.getLocalTimezone();
      tz.setLocalLocation(tz.getLocation(timeZoneName));

      // 2. Flutter local notifications plugin
      const androidSettings = AndroidInitializationSettings(
        '@mipmap/ic_launcher',
      );
      const iosSettings = DarwinInitializationSettings(
        requestAlertPermission: true,
        requestBadgePermission: true,
        requestSoundPermission: true,
      );
      await _notifications.initialize(
        const InitializationSettings(
          android: androidSettings,
          iOS: iosSettings,
        ),
        onDidReceiveNotificationResponse: _onNotificationTapped,
      );

      // 2b. Handle a cold start caused by tapping a notification (app was
      // fully killed) — onDidReceiveNotificationResponse above only fires
      // while the plugin is already attached, so this is the only way to
      // catch that case.
      final launchDetails = await _notifications
          .getNotificationAppLaunchDetails();
      if (launchDetails?.didNotificationLaunchApp ?? false) {
        _handleNotificationPayload(
          launchDetails?.notificationResponse?.payload,
        );
      }

      // 3. Request permissions (Android 13+ / iOS)
      if (askPermissions) await _requestPermissions();

      // 4. Fetch alarm sound URI from native (used for 'strong' channel)
      try {
        _alarmSoundUri = await _settingsChannel.invokeMethod<String>(
          'getAlarmSoundUri',
        );
      } catch (_) {
        // not critical — strong channel falls back to default sound
      }

      // 5. Create all channels upfront so sounds are set correctly
      await _createNotificationChannels();

      _initialized = true;
    } catch (e, st) {
      if (kDebugMode) {
        debugPrint('❌ NotificationService.initialize error: $e');
        debugPrint(st.toString());
      }
      rethrow;
    }
  }

  // ── Channel creation ───────────────────────────────────────────────────────

  Future<void> _createNotificationChannels() async {
    final androidImpl = _notifications
        .resolvePlatformSpecificImplementation<
          AndroidFlutterLocalNotificationsPlugin
        >();
    if (androidImpl == null) return;

    // ── Task channels ──────────────────────────────────────────────────────

    // Light: appears silently in shade, brief default sound
    await androidImpl.createNotificationChannel(
      const AndroidNotificationChannel(
        'tasks_light_channel',
        'Light Alerts',
        description:
            'Quiet task reminders — appears in notification shade with brief sound',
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
        description: 'Urgent reminders with full-screen alert and alarm sound',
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
        _cardChannelId,
        _cardChannelName,
        description: 'Credit card statement day and payment due date reminders',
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

    await androidImpl.createNotificationChannel(
      const AndroidNotificationChannel(
        'daily_expense_reminder_channel',
        'Daily Expense Reminder',
        description: 'Daily nudge to log your expenses and income',
        importance: Importance.high,
        playSound: true,
      ),
    );
  }

  // ── Permissions ────────────────────────────────────────────────────────────

  /// Shows the notification (and exact-alarm) permission prompts now.
  Future<void> requestPermissions() => _requestPermissions();

  Future<void> _requestPermissions() async {
    final androidImpl = _notifications
        .resolvePlatformSpecificImplementation<
          AndroidFlutterLocalNotificationsPlugin
        >();

    if (androidImpl != null) {
      await androidImpl.requestNotificationsPermission();
      await androidImpl.requestExactAlarmsPermission();
    }

    final iosImpl = _notifications
        .resolvePlatformSpecificImplementation<
          IOSFlutterLocalNotificationsPlugin
        >();
    if (iosImpl != null) {
      await iosImpl.requestPermissions(alert: true, badge: true, sound: true);
    }
  }

  /// Returns true if exact alarms are permitted on this device.
  Future<bool> canScheduleExactAlarms() async {
    final androidImpl = _notifications
        .resolvePlatformSpecificImplementation<
          AndroidFlutterLocalNotificationsPlugin
        >();
    if (androidImpl == null) return true;
    return (await androidImpl.requestExactAlarmsPermission()) ?? false;
  }

  // ── Notification tap ───────────────────────────────────────────────────────

  void _onNotificationTapped(NotificationResponse response) {
    if (kDebugMode) debugPrint('Notification tapped: ${response.payload}');
    _handleNotificationPayload(response.payload);
  }

  /// Routes a tapped notification's payload to the right in-app action.
  /// The daily expense reminder opens Quick Add; a card payment reminder
  /// opens a transfer to that card with the amount filled in. Task, bill and
  /// service notifications just open the app normally.
  void _handleNotificationPayload(String? payload) {
    final cardPay = parseCardReminderPayload(payload);
    if (cardPay != null) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        rootNavigatorKey.currentState?.push(
          MaterialPageRoute<void>(
            builder: (_) => AddTransferScreen(
              toAccountId: cardPay.cardId,
              initialAmount: cardPay.amount,
            ),
          ),
        );
      });
      return;
    }
    if (payload != _dailyReminderPayload) return;
    // Wait for the current frame (and any splash/auth screen already queued)
    // rather than pushing immediately — the navigator may not have a route
    // to push on top of yet, especially right after a cold start.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      rootNavigatorKey.currentState?.push(
        PageRouteBuilder(
          opaque: false,
          barrierColor: Colors.transparent,
          pageBuilder: (context, animation, secondaryAnimation) =>
              const QuickAddScreen(),
        ),
      );
    });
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
      // If the user set an explicit time on the due date, notify at that time.
      // Otherwise fall back to 9 AM on the due date.
      // The 15-minute fallback only applies when the task is due TODAY and
      // the default time has already passed — NOT for tasks that are days/weeks
      // overdue, otherwise overdue tasks would keep getting rescheduled every
      // time the app opens, causing the notification to reappear after clearing.
      final hasExplicitTime = dueDate.hour != 0 || dueDate.minute != 0;
      final defaultTime = hasExplicitTime
          ? dueDate
          : DateTime(dueDate.year, dueDate.month, dueDate.day, 9, 0);
      final today = DateTime(now.year, now.month, now.day);
      final dueDay = DateTime(dueDate.year, dueDate.month, dueDate.day);
      final isDueToday = dueDay == today;

      if (defaultTime.isAfter(now)) {
        times = [defaultTime];
      } else if (isDueToday) {
        // Due today but default time passed — remind in 15 minutes
        times = [now.add(const Duration(minutes: 15))];
      } else {
        // Overdue from a previous day — do not reschedule, silently skip
        return;
      }
    }

    final intensity = task.notificationIntensity;

    // Per-intensity channel + presentation settings
    final channelId = switch (intensity) {
      NotificationIntensity.light => 'tasks_light_channel',
      NotificationIntensity.medium => 'tasks_medium_channel',
      NotificationIntensity.strong => 'tasks_strong_channel',
    };
    final channelName = switch (intensity) {
      NotificationIntensity.light => 'Light Alerts',
      NotificationIntensity.medium => 'Medium Alerts',
      NotificationIntensity.strong => 'Strong Alerts',
    };
    final importance = switch (intensity) {
      NotificationIntensity.light => Importance.defaultImportance,
      NotificationIntensity.medium => Importance.high,
      NotificationIntensity.strong => Importance.max,
    };
    final priority = intensity == NotificationIntensity.strong
        ? Priority.max
        : Priority.high;
    // Sound: strong uses alarm URI if available, others use channel default
    final AndroidNotificationSound? sound =
        (intensity == NotificationIntensity.strong && _alarmSoundUri != null)
        ? UriAndroidNotificationSound(_alarmSoundUri!)
        : null;

    final isReminder = task.isReminderOnly;
    final title = isReminder
        ? '🔔 Reminder'
        : switch (intensity) {
            NotificationIntensity.strong => '🚨 Urgent Task',
            NotificationIntensity.medium => '⏰ Task Reminder',
            NotificationIntensity.light => '✅ Task',
          };
    final body = isReminder
        ? 'Reminder: ${task.title}'
        : 'Task due: ${task.title}';

    // For recurring tasks with interval==1 we can use native repeating
    // notifications (matchDateTimeComponents) so the OS fires them
    // indefinitely without needing new DB records each time.
    //
    // Supported mappings:
    //   daily   → DateTimeComponents.time           (fires same time every day)
    //   weekly  → DateTimeComponents.dayOfWeekAndTime
    //   monthly → DateTimeComponents.dayOfMonthAndTime
    //   yearly  → DateTimeComponents.dateAndTime
    //
    // biweekly / interval > 1 cannot be expressed natively, so we
    // pre-schedule the next 10 individual one-shot occurrences instead.
    // Multi-day weekly (e.g. Fri + Sat) cannot be expressed as a single
    // dayOfWeekAndTime notification — fall back to one-shot expansion.
    final isMultiDayWeekly =
        task.isRecurring &&
        task.recurrenceType == RecurrenceType.weekly &&
        task.recurrenceDays.length > 1;

    final useNativeRepeat =
        task.isRecurring &&
        task.recurrenceInterval == 1 &&
        task.recurrenceType != RecurrenceType.biweekly &&
        !isMultiDayWeekly;

    DateTimeComponents? matchComponents;
    if (useNativeRepeat) {
      matchComponents = switch (task.recurrenceType) {
        RecurrenceType.daily => DateTimeComponents.time,
        RecurrenceType.weekly => DateTimeComponents.dayOfWeekAndTime,
        RecurrenceType.monthly => DateTimeComponents.dayOfMonthAndTime,
        RecurrenceType.yearly => DateTimeComponents.dateAndTime,
        RecurrenceType.biweekly => null, // handled below
      };
    }

    final notifDetails = NotificationDetails(
      android: AndroidNotificationDetails(
        channelId,
        channelName,
        importance: importance,
        priority: priority,
        icon: '@mipmap/ic_launcher',
        playSound: true,
        sound: sound,
        enableVibration: intensity != NotificationIntensity.light,
        channelShowBadge: true,
      ),
      iOS: const DarwinNotificationDetails(
        presentAlert: true,
        presentBadge: true,
        presentSound: true,
      ),
    );

    for (var i = 0; i < times.length && i < 10; i++) {
      final reminderTime = times[i];
      if (!reminderTime.isAfter(now)) continue;

      final notifId = 50000 + task.id * 10 + i;

      if (useNativeRepeat && matchComponents != null) {
        // ── Native repeating notification ──────────────────────────────────
        // Honour recurrenceEndDate by cancelling on that date at app startup
        // (handled in scheduleTaskReminders; no OS-level end is available).
        try {
          // Native repeating uses exactAllowWhileIdle — alarmClock does not
          // support matchDateTimeComponents (it is one-shot only).
          await _notifications.zonedSchedule(
            notifId,
            title,
            body,
            tz.TZDateTime.from(reminderTime, tz.local),
            notifDetails,
            androidScheduleMode: AndroidScheduleMode.exactAllowWhileIdle,
            matchDateTimeComponents: matchComponents,
            payload: 'task_${task.id}',
          );
          if (kDebugMode) {
            debugPrint(
              '✅ Repeating notif $notifId for "${task.title}" at $reminderTime '
              '(${task.recurrenceType.name}, components: $matchComponents)',
            );
          }
        } catch (e) {
          if (kDebugMode) {
            debugPrint(
              '❌ Failed to schedule repeating notif $notifId for "${task.title}" '
              'at $reminderTime (${task.recurrenceType.name}): $e',
            );
          }
          debugPrint('❌ Failed to schedule repeating notif $notifId: $e');
        }
      } else {
        // ── One-shot notification (or biweekly/custom interval) ────────────
        // For biweekly/multi-interval recurring tasks, pre-schedule up to
        // 10 future individual occurrences so the user still gets reminders.
        final occurrenceTimes = _expandRecurringTimes(
          reminderTime,
          task,
          maxCount: 10,
        );
        for (var j = 0; j < occurrenceTimes.length && (i * 10 + j) < 100; j++) {
          final oTime = occurrenceTimes[j];
          if (!oTime.isAfter(now)) continue;
          final oId = 50000 + task.id * 10 + i * 10 + j;
          try {
            await _notifications.zonedSchedule(
              oId,
              title,
              body,
              tz.TZDateTime.from(oTime, tz.local),
              notifDetails,
              androidScheduleMode: AndroidScheduleMode.alarmClock,
              payload: 'task_${task.id}',
            );
            if (kDebugMode) {
              debugPrint('✅ One-shot notif $oId for "${task.title}" at $oTime');
            }
          } catch (e) {
            if (kDebugMode) debugPrint('❌ Failed to schedule notif $oId: $e');
          }
        }
      }
    }
  }

  /// Expands a single reminder time into [maxCount] future occurrences
  /// following the task's recurrence rule.
  /// For multi-day weekly tasks this interleaves all selected days in order.
  List<DateTime> _expandRecurringTimes(
    DateTime firstReminder,
    TaskItem task, {
    int maxCount = 10,
  }) {
    if (!task.isRecurring || task.dueDate == null) return [firstReminder];

    final isMultiDay =
        task.recurrenceType == RecurrenceType.weekly &&
        task.recurrenceDays.length > 1;

    final results = <DateTime>[firstReminder];
    DateTime cursor = firstReminder;

    for (var n = 1; n < maxCount; n++) {
      DateTime? next;
      if (isMultiDay) {
        final nextDate = _nextMultiDayDate(cursor, task.recurrenceDays);
        if (nextDate == null) break;
        // Preserve the original reminder's time-of-day
        next = DateTime(
          nextDate.year,
          nextDate.month,
          nextDate.day,
          cursor.hour,
          cursor.minute,
        );
      } else {
        next = _advanceDateTime(
          cursor,
          task.recurrenceType,
          task.recurrenceInterval,
        );
      }
      if (next == null) break;
      if (task.recurrenceEndDate != null &&
          next.isAfter(task.recurrenceEndDate!)) {
        break;
      }
      if (task.recurrenceMaxOccurrences != null &&
          n >= task.recurrenceMaxOccurrences!) {
        break;
      }
      results.add(next);
      cursor = next;
    }
    return results;
  }

  /// Returns the next date (after [from]) whose weekday is in [days].
  /// [days] uses Dart weekday encoding: 1=Mon … 7=Sun.
  DateTime? _nextMultiDayDate(DateTime from, List<int> days) {
    if (days.isEmpty) return null;
    final sorted = [...days]..sort();
    for (final d in sorted) {
      if (d > from.weekday) {
        return from.add(Duration(days: d - from.weekday));
      }
    }
    // Wrap to first selected day of next week
    return from.add(Duration(days: 7 - from.weekday + sorted.first));
  }

  DateTime? _advanceDateTime(DateTime from, RecurrenceType type, int interval) {
    final safe = interval.clamp(1, 365);
    switch (type) {
      case RecurrenceType.daily:
        return from.add(Duration(days: safe));
      case RecurrenceType.weekly:
        return from.add(Duration(days: 7 * safe));
      case RecurrenceType.biweekly:
        return from.add(Duration(days: 14 * safe));
      case RecurrenceType.monthly:
        final rawMonth = from.month + safe;
        final targetYear = from.year + (rawMonth - 1) ~/ 12;
        final targetMonth = ((rawMonth - 1) % 12) + 1;
        final maxDay = DateTime(targetYear, targetMonth + 1, 0).day;
        return DateTime(
          targetYear,
          targetMonth,
          from.day.clamp(1, maxDay),
          from.hour,
          from.minute,
        );
      case RecurrenceType.yearly:
        final targetYear = from.year + safe;
        final maxDay = DateTime(targetYear, from.month + 1, 0).day;
        return DateTime(
          targetYear,
          from.month,
          from.day.clamp(1, maxDay),
          from.hour,
          from.minute,
        );
    }
  }

  /// Cancel all notifications for a task.
  /// Covers both native-repeating IDs (50000 + id*10 + i) and the expanded
  /// one-shot IDs used for biweekly/multi-interval tasks (50000 + id*10 + i*10 + j).
  Future<void> cancelTaskNotifications(int taskId) async {
    // Native-repeating or first-occurrence IDs: up to 10 reminder slots
    for (var i = 0; i < 10; i++) {
      await _notifications.cancel(50000 + taskId * 10 + i);
      // Expanded one-shot slots (biweekly): up to 10 occurrences per slot
      for (var j = 0; j < 10; j++) {
        await _notifications.cancel(50000 + taskId * 10 + i * 10 + j);
      }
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
        presentAlert: true,
        presentBadge: true,
        presentSound: true,
      ),
    );

    // 1 day before at 9 AM
    final dayBefore = DateTime(
      dueDate.year,
      dueDate.month,
      dueDate.day - 1,
      9,
      0,
    );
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
            presentAlert: true,
            presentBadge: true,
            presentSound: true,
          ),
        ),
        androidScheduleMode: AndroidScheduleMode.exactAllowWhileIdle,
        payload: 'bill_${bill.id}',
      );
    }
  }

  // ── Credit card payment reminders ──────────────────────────────────────────

  static const String _cardChannelId = 'card_reminders_channel';
  static const String _cardChannelName = 'Card Payment Reminders';

  /// Cancels every scheduled card payment reminder and schedules [plans]
  /// instead (see `CardReminderService`).
  Future<void> replaceCardReminders(List<CardReminder> plans) async {
    if (!_initialized) await initialize(askPermissions: false);

    final pending = await _notifications.pendingNotificationRequests();
    for (final p in pending) {
      if (parseCardReminderPayload(p.payload) != null) {
        await _notifications.cancel(p.id);
      }
    }

    const details = NotificationDetails(
      android: AndroidNotificationDetails(
        _cardChannelId,
        _cardChannelName,
        importance: Importance.high,
        priority: Priority.high,
        icon: '@mipmap/ic_launcher',
        playSound: true,
      ),
      iOS: DarwinNotificationDetails(
        presentAlert: true,
        presentBadge: true,
        presentSound: true,
      ),
    );

    for (final r in plans) {
      await _notifications.zonedSchedule(
        r.notificationId,
        r.title,
        r.body,
        tz.TZDateTime.from(r.when, tz.local),
        details,
        androidScheduleMode: AndroidScheduleMode.exactAllowWhileIdle,
        payload: r.payload,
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
        presentAlert: true,
        presentBadge: true,
        presentSound: true,
      ),
    );

    final sevenDaysBefore = DateTime(
      dueDate.year,
      dueDate.month,
      dueDate.day - 7,
      9,
      0,
    );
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

    final dueDay = DateTime(dueDate.year, dueDate.month, dueDate.day, 9, 0);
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

  // ── Daily Expense Reminder ──────────────────────────────────────────────────

  static const int _dailyReminderNotificationId = 90010;
  static const String _dailyReminderPayload = 'daily_expense_reminder';

  /// Schedules (or reschedules, if already scheduled) a daily notification at
  /// [time] nudging the user to log their expenses/income. Repeats natively
  /// via `matchDateTimeComponents: DateTimeComponents.time` — the OS re-fires
  /// it every day with no further app involvement needed.
  Future<void> scheduleDailyExpenseReminder(TimeOfDay time) async {
    if (!_initialized) await initialize();

    final firstFireTime = nextDailyOccurrence(time, DateTime.now());

    await _notifications.zonedSchedule(
      _dailyReminderNotificationId,
      'Daily reminder',
      'Time to add your expenses!',
      tz.TZDateTime.from(firstFireTime, tz.local),
      const NotificationDetails(
        android: AndroidNotificationDetails(
          'daily_expense_reminder_channel',
          'Daily Expense Reminder',
          importance: Importance.high,
          priority: Priority.high,
          icon: '@mipmap/ic_launcher',
          playSound: true,
        ),
        iOS: DarwinNotificationDetails(
          presentAlert: true,
          presentBadge: true,
          presentSound: true,
        ),
      ),
      androidScheduleMode: AndroidScheduleMode.exactAllowWhileIdle,
      matchDateTimeComponents: DateTimeComponents.time,
      payload: _dailyReminderPayload,
    );
  }

  Future<void> cancelDailyExpenseReminder() async {
    await _notifications.cancel(_dailyReminderNotificationId);
  }

  // ── Settings & System ──────────────────────────────────────────────────────

  /// Opens the app's notification settings page in Android system settings
  /// so the user can customise sounds per channel.
  Future<void> openNotificationSettings() async {
    if (defaultTargetPlatform != TargetPlatform.android) return;
    try {
      await _settingsChannel.invokeMethod('openNotificationSettings');
    } catch (e) {
      if (kDebugMode) debugPrint('openNotificationSettings error: $e');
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
          AndroidFlutterLocalNotificationsPlugin
        >();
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
          presentAlert: true,
          presentBadge: true,
          presentSound: true,
        ),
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
          presentAlert: true,
          presentBadge: true,
          presentSound: true,
        ),
      ),
      androidScheduleMode: AndroidScheduleMode.exactAllowWhileIdle,
      payload: 'test_bill',
    );
  }
}
