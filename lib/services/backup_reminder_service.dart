import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';

/// Service to remind users to create backups
class BackupReminderService {
  static final BackupReminderService instance = BackupReminderService._();
  BackupReminderService._();

  final FlutterLocalNotificationsPlugin _notifications =
      FlutterLocalNotificationsPlugin();

  static const String _keyLastBackup = 'last_backup_date';
  static const String _keyReminderEnabled = 'backup_reminder_enabled';
  static const String _keyReminderFrequency = 'backup_reminder_frequency';

  /// Record that a backup was created
  Future<void> recordBackup() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_keyLastBackup, DateTime.now().toIso8601String());
    debugPrint('✅ Backup recorded: ${DateTime.now()}');
  }

  /// Check if backup reminder is due and show notification
  Future<void> checkAndNotify() async {
    final prefs = await SharedPreferences.getInstance();

    // Check if reminders are enabled (default: true)
    final enabled = prefs.getBool(_keyReminderEnabled) ?? true;
    if (!enabled) {
      debugPrint('⏭️ Backup reminders disabled');
      return;
    }

    // Get last backup date
    final lastBackupStr = prefs.getString(_keyLastBackup);
    if (lastBackupStr == null) {
      // No backup yet - don't nag immediately
      debugPrint('ℹ️ No backup history yet');
      return;
    }

    final lastBackup = DateTime.parse(lastBackupStr);
    final daysSinceBackup = DateTime.now().difference(lastBackup).inDays;

    // Get reminder frequency (default: 7 days)
    // ✅ FIXED: Handle both String and int from SharedPreferences
    final frequency = _getFrequencyDays(prefs);

    if (daysSinceBackup >= frequency) {
      await _showBackupReminder(daysSinceBackup);
    } else {
      debugPrint(
        '✅ Backup is recent ($daysSinceBackup days ago, reminder at $frequency days)',
      );
    }
  }

  /// Get frequency as int, handling legacy String values
  int _getFrequencyDays(SharedPreferences prefs) {
    // Try to get as int first (new format)
    final intValue = prefs.getInt(_keyReminderFrequency);
    if (intValue != null) return intValue;

    // Try to get as String (legacy format)
    final stringValue = prefs.getString(_keyReminderFrequency);
    if (stringValue != null) {
      try {
        final parsed = int.parse(stringValue);
        // Migrate to int format
        prefs.setInt(_keyReminderFrequency, parsed);
        return parsed;
      } catch (e) {
        debugPrint('⚠️ Failed to parse frequency string: $stringValue');
      }
    }

    // Default to 7 days
    return 7;
  }

  /// Show backup reminder notification
  Future<void> _showBackupReminder(int daysSinceBackup) async {
    final title = '💾 Time to Backup';
    final body = daysSinceBackup == 1
        ? 'Your last backup was yesterday. Create a backup to keep your data safe!'
        : 'Your last backup was $daysSinceBackup days ago. Create a backup to keep your data safe!';

    debugPrint('🔔 Showing backup reminder: $daysSinceBackup days');

    try {
      await _notifications.show(
        9999, // Unique ID for backup reminder
        title,
        body,
        const NotificationDetails(
          android: AndroidNotificationDetails(
            'backup_channel',
            'Backup Reminders',
            channelDescription: 'Reminders to create backups',
            importance: Importance.high,
            priority: Priority.high,
            icon: '@mipmap/ic_launcher',
          ),
          iOS: DarwinNotificationDetails(
            presentAlert: true,
            presentBadge: true,
            presentSound: true,
          ),
        ),
        payload: 'backup_reminder',
      );
      debugPrint('✅ Backup reminder notification shown');
    } catch (e) {
      debugPrint('❌ Failed to show backup reminder: $e');
    }
  }

  /// Enable or disable backup reminders
  Future<void> setReminderEnabled(bool enabled) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(_keyReminderEnabled, enabled);
    debugPrint(
      enabled ? '✅ Backup reminders enabled' : '⏹️ Backup reminders disabled',
    );
  }

  /// Set reminder frequency in days (0, 7, 14, or 30)
  Future<void> setReminderFrequency(int days) async {
    if (days != 0 && days != 7 && days != 14 && days != 30) {
      throw ArgumentError('Frequency must be 0, 7, 14, or 30 days');
    }
    final prefs = await SharedPreferences.getInstance();
    await prefs.setInt(_keyReminderFrequency, days);
    debugPrint('✅ Backup reminder frequency set to $days days');
  }

  /// Get current settings
  Future<BackupReminderSettings> getSettings() async {
    try {
      final prefs = await SharedPreferences.getInstance();

      // ✅ FIXED: Safe type handling
      final enabled = prefs.getBool(_keyReminderEnabled) ?? true;
      final frequencyDays = _getFrequencyDays(prefs);

      DateTime? lastBackupDate;
      final lastBackupStr = prefs.getString(_keyLastBackup);
      if (lastBackupStr != null) {
        try {
          lastBackupDate = DateTime.parse(lastBackupStr);
        } catch (e) {
          debugPrint('⚠️ Failed to parse backup date: $lastBackupStr');
        }
      }

      return BackupReminderSettings(
        enabled: enabled,
        frequencyDays: frequencyDays,
        lastBackupDate: lastBackupDate,
      );
    } catch (e, stackTrace) {
      debugPrint('❌ Error in getSettings: $e');
      debugPrint('Stack trace: $stackTrace');

      // Return safe defaults on error
      return BackupReminderSettings(
        enabled: true,
        frequencyDays: 7,
        lastBackupDate: null,
      );
    }
  }

  /// Get days since last backup (returns null if no backup yet)
  Future<int?> getDaysSinceLastBackup() async {
    final prefs = await SharedPreferences.getInstance();
    final lastBackupStr = prefs.getString(_keyLastBackup);
    if (lastBackupStr == null) return null;

    try {
      final lastBackup = DateTime.parse(lastBackupStr);
      return DateTime.now().difference(lastBackup).inDays;
    } catch (e) {
      debugPrint('⚠️ Failed to parse backup date for calculation');
      return null;
    }
  }

  Future<void> testNotification() async {
    debugPrint('🧪 Triggering test notification...');
    await _showBackupReminder(8);
    debugPrint('✅ Test notification triggered');
  }
}

/// Backup reminder settings
class BackupReminderSettings {
  final bool enabled;
  final int frequencyDays;
  final DateTime? lastBackupDate;

  BackupReminderSettings({
    required this.enabled,
    required this.frequencyDays,
    this.lastBackupDate,
  });

  String get frequencyName {
    switch (frequencyDays) {
      case 0:
        return 'Everyday';
      case 7:
        return 'Weekly';
      case 14:
        return 'Bi-weekly';
      case 30:
        return 'Monthly';
      default:
        return '$frequencyDays days';
    }
  }

  int? get daysSinceLastBackup {
    if (lastBackupDate == null) return null;
    return DateTime.now().difference(lastBackupDate!).inDays;
  }

  String get lastBackupText {
    if (lastBackupDate == null) return 'Never';
    final days = daysSinceLastBackup!;
    if (days == 0) return 'Today';
    if (days == 1) return 'Yesterday';
    return '$days days ago';
  }
}
