import '../../core/branding/app_brand.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lifeflow/data/models/currency_model.dart';
import 'package:lifeflow/services/currency_service.dart';
import 'package:lifeflow/widgets/backup_reminder_settings_widget.dart';
import 'package:lifeflow/widgets/currency_selector_dialog.dart';
import 'package:package_info_plus/package_info_plus.dart';
import 'package:share_plus/share_plus.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:url_launcher/url_launcher.dart';

import 'package:lifeflow/app/app.dart';
import 'package:lifeflow/app/theme/lifeflow_theme.dart';
import 'package:lifeflow/app/theme/theme_provider.dart';
import 'package:lifeflow/core/config/app_links_config.dart';
import 'package:lifeflow/data/repositories/auth_repository.dart';
import 'package:lifeflow/features/auth/login_screen.dart';
import 'package:lifeflow/features/auth/pin_setup_screen.dart';
import 'package:lifeflow/features/categories/categories_screen.dart';
import 'package:lifeflow/features/recurring/recurring_screen.dart';
import 'package:lifeflow/features/settings/about_screen.dart';
import 'package:lifeflow/features/settings/help_screen.dart';
import 'package:lifeflow/features/settings/privacy_policy_screen.dart';
import 'package:lifeflow/features/settings/terms_of_service_screen.dart';
import 'package:lifeflow/features/settings/data_management_help_screen.dart';
import 'package:lifeflow/features/settings/dashboard_cards_screen.dart';
import 'package:lifeflow/features/settings/find_duplicates_screen.dart';
import 'package:lifeflow/features/onboarding/daily_reminder_prompt.dart';
import 'package:lifeflow/services/notifications/notification_service.dart';
import 'package:lifeflow/services/security/app_lock_service.dart';
import 'package:lifeflow/services/security/biometric_service.dart';
import 'package:lifeflow/services/security/secure_storage_service.dart';
import '../../services/csv_export_service.dart';
import '../../services/backup_service.dart';
import '../../providers/premium_status_provider.dart';
import '../../services/csv_import_service.dart';
import '../../widgets/restore_preview_dialog.dart';
import 'package:lifeflow/features/settings/export_data_dialog.dart';
import 'package:lifeflow/core/utils/error_handler.dart';
import 'package:lifeflow/core/widgets/icon_picker.dart';
import 'package:lifeflow/data/models/account.dart';
import 'package:lifeflow/data/repositories/account_repository.dart';
import 'package:lifeflow/services/default_account_service.dart';

/// Decides how the "Quick Add Notification" toggle behaves when "Double
/// Back Tap" is also present — extracted as pure logic (no widget/Isar/
/// platform-channel dependency) so it's directly unit-testable without
/// pumping the full SettingsScreen.
///
/// Android forces a persistent notification for any running foreground
/// service, so while Back Tap is on, the plain notification toggle always
/// reads as on and can't be independently turned off.
class QuickAddNotificationCoupling {
  const QuickAddNotificationCoupling._();

  static bool displayedValue({
    required bool userPreference,
    required bool backTapEnabled,
  }) => userPreference || backTapEnabled;

  static bool isEditable({required bool backTapEnabled}) => !backTapEnabled;

  /// After Back Tap is turned off, the plain notification should only stay
  /// up if the user separately opted into it before Back Tap forced it on.
  static bool shouldRestorePlainNotification({required bool userPreference}) =>
      userPreference;
}

class SettingsScreen extends ConsumerStatefulWidget {
  const SettingsScreen({super.key});

  @override
  ConsumerState<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends ConsumerState<SettingsScreen> {
  String _appVersion = '';
  bool _biometricEnabled = false;
  int _autoLockSeconds = SecureStorageService.defaultAutoLockSeconds;
  bool _billReminders = true;
  bool _taskReminders = true;
  bool _serviceReminders = true;
  bool _quickAddNotification = false;
  bool _backTapEnabled = false;
  bool _dailyReminderEnabled = false;
  TimeOfDay _dailyReminderTime = DailyReminderPrompt.defaultTime;
  bool _loadingPrefs = true;
  bool _exporting = false;
  List<Account> _settingsAccounts = [];
  Account? _defaultAccount;

  final _storage = SecureStorageService.instance;
  final _biometric = BiometricService.instance;

  static const _billReminderKey = 'settings_bill_reminders';
  static const _taskReminderKey = 'settings_task_reminders';
  static const _serviceReminderKey = 'settings_service_reminders';
  static const _quickAddNotificationKey = 'settings_quick_add_notification';
  static const _backTapKey = 'settings_back_tap_enabled';

  static const _settingsChannel = MethodChannel(
    'com.watermelon.lifeflow/settings',
  );

  @override
  void initState() {
    super.initState();
    _loadAppVersion();
    _loadBiometricStatus();
    _loadReminderSettings();
    _loadDefaultAccount();
  }

  Future<void> _loadAppVersion() async {
    try {
      final packageInfo = await PackageInfo.fromPlatform();
      setState(() {
        _appVersion = '${packageInfo.version} (${packageInfo.buildNumber})';
      });
    } catch (_) {
      setState(() {
        _appVersion = '1.0.0';
      });
    }
  }

  Future<void> _loadBiometricStatus() async {
    final enabled = await _storage.isBiometricEnabled();
    final autoLock = await _storage.getAutoLockSeconds();
    if (!mounted) return;
    setState(() {
      _biometricEnabled = enabled;
      _autoLockSeconds = autoLock;
    });
  }

  Future<void> _chooseAutoLock() async {
    final selected = await showDialog<int>(
      context: context,
      builder: (context) => SimpleDialog(
        title: const Text('Lock LifeFlow'),
        children: [
          RadioGroup<int>(
            groupValue: _autoLockSeconds,
            onChanged: (value) => Navigator.pop(context, value),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                for (final entry in AppLockService.timeoutOptions.entries)
                  RadioListTile<int>(
                    value: entry.key,
                    title: Text(entry.value),
                  ),
              ],
            ),
          ),
          const Padding(
            padding: EdgeInsets.fromLTRB(24, 8, 24, 0),
            child: Text(
              'How long LifeFlow can be away (in the background or Recent '
              'Apps) or left open without being touched before it asks for '
              'your PIN again. With "Immediately", an untouched screen locks '
              'after 1 minute. It always asks when the app is opened fresh.',
              style: TextStyle(fontSize: 12),
            ),
          ),
        ],
      ),
    );
    if (selected == null || selected == _autoLockSeconds) return;
    await _storage.setAutoLockSeconds(selected);
    if (!mounted) return;
    setState(() => _autoLockSeconds = selected);
  }

  Future<void> _loadReminderSettings() async {
    final prefs = await SharedPreferences.getInstance();
    if (!mounted) return;
    setState(() {
      _billReminders = prefs.getBool(_billReminderKey) ?? true;
      _taskReminders = prefs.getBool(_taskReminderKey) ?? true;
      _serviceReminders = prefs.getBool(_serviceReminderKey) ?? true;
      _quickAddNotification = prefs.getBool(_quickAddNotificationKey) ?? false;
      _backTapEnabled = prefs.getBool(_backTapKey) ?? false;
      _dailyReminderEnabled =
          prefs.getBool(DailyReminderPrompt.enabledKey) ?? false;
      _dailyReminderTime = TimeOfDay(
        hour:
            prefs.getInt(DailyReminderPrompt.hourKey) ??
            DailyReminderPrompt.defaultTime.hour,
        minute:
            prefs.getInt(DailyReminderPrompt.minuteKey) ??
            DailyReminderPrompt.defaultTime.minute,
      );
      _loadingPrefs = false;
    });
  }

  Future<void> _loadDefaultAccount() async {
    try {
      final accounts = await AccountRepository().getAll();
      final defaultId = await DefaultAccountService.getDefaultAccountId();
      Account? defaultAccount;
      if (defaultId != null) {
        try {
          defaultAccount = accounts.firstWhere((a) => a.id == defaultId);
        } catch (_) {}
      }
      if (!mounted) return;
      setState(() {
        _settingsAccounts = accounts;
        _defaultAccount = defaultAccount;
      });
    } catch (_) {}
  }

  Future<void> _showDefaultAccountPicker() async {
    if (_settingsAccounts.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
            'No accounts found. Add accounts from Money → Accounts.',
          ),
        ),
      );
      return;
    }
    await showModalBottomSheet<void>(
      context: context,
      builder: (ctx) {
        return SafeArea(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 16, 16, 4),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Default Account',
                      style: Theme.of(ctx).textTheme.titleMedium?.copyWith(
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    Text(
                      'Pre-selected when adding new transactions, bills & services',
                      style: Theme.of(ctx).textTheme.bodySmall,
                    ),
                  ],
                ),
              ),
              const Divider(),
              ListTile(
                leading: const Icon(Icons.block_outlined),
                title: const Text('No default'),
                trailing: _defaultAccount == null
                    ? Icon(
                        Icons.check_circle,
                        color: Theme.of(ctx).colorScheme.primary,
                        size: 20,
                      )
                    : null,
                onTap: () async {
                  Navigator.pop(ctx);
                  await DefaultAccountService.setDefaultAccountId(null);
                  if (mounted) setState(() => _defaultAccount = null);
                },
              ),
              ..._settingsAccounts.map((account) {
                final accentColor = Color(account.color);
                final isSelected = _defaultAccount?.id == account.id;
                return ListTile(
                  leading: CircleAvatar(
                    backgroundColor: accentColor.withValues(alpha: 0.15),
                    child: Icon(
                      IconPicker.getIcon(account.iconKey),
                      color: accentColor,
                      size: 18,
                    ),
                  ),
                  title: Text(account.name),
                  subtitle: Text(account.currency),
                  trailing: isSelected
                      ? Icon(
                          Icons.check_circle,
                          color: Theme.of(ctx).colorScheme.primary,
                          size: 20,
                        )
                      : null,
                  onTap: () async {
                    Navigator.pop(ctx);
                    await DefaultAccountService.setDefaultAccountId(account.id);
                    if (mounted) setState(() => _defaultAccount = account);
                  },
                );
              }),
              const SizedBox(height: 8),
            ],
          ),
        );
      },
    );
  }

  Future<void> _saveBool(String key, bool value) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(key, value);
  }

  Future<void> _toggleQuickAddNotification(bool value) async {
    HapticFeedback.lightImpact();
    setState(() => _quickAddNotification = value);
    await _saveBool(_quickAddNotificationKey, value);
    try {
      await _settingsChannel.invokeMethod(
        value ? 'showQuickAddNotification' : 'hideQuickAddNotification',
      );
    } catch (_) {
      // Native call is best-effort — the preference is still saved, and
      // bootstrap() re-applies it (and surfaces the permission dialog if
      // needed) on the next app start.
    }
  }

  Future<void> _toggleBackTap(bool value) async {
    HapticFeedback.lightImpact();
    setState(() => _backTapEnabled = value);
    await _saveBool(_backTapKey, value);
    try {
      if (value) {
        // The foreground service posts the shared Quick Add notification
        // itself (with back-tap-aware text) via startForeground() — no
        // separate showQuickAddNotification call needed here.
        await _settingsChannel.invokeMethod('startBackTapService');
      } else {
        await _settingsChannel.invokeMethod('stopBackTapService');
        // Stopping the foreground service removes its notification —
        // restore the plain one if the user separately wants it kept.
        if (QuickAddNotificationCoupling.shouldRestorePlainNotification(
          userPreference: _quickAddNotification,
        )) {
          await _settingsChannel.invokeMethod('showQuickAddNotification');
        }
      }
    } catch (_) {
      // Best-effort — preference is saved regardless.
    }
  }

  Future<void> _toggleDailyReminder(bool value) async {
    HapticFeedback.lightImpact();
    setState(() => _dailyReminderEnabled = value);
    await _saveBool(DailyReminderPrompt.enabledKey, value);
    // Also mark the one-time prompt as resolved — if the user turns this on
    // manually from Settings, it should never pop up separately later.
    await _saveBool(DailyReminderPrompt.resolvedKey, true);
    if (value) {
      await NotificationService.instance.scheduleDailyExpenseReminder(
        _dailyReminderTime,
      );
    } else {
      await NotificationService.instance.cancelDailyExpenseReminder();
    }
  }

  Future<void> _pickDailyReminderTime() async {
    final picked = await showTimePicker(
      context: context,
      initialTime: _dailyReminderTime,
      helpText: 'Select reminder time',
    );
    if (picked == null) return;
    HapticFeedback.lightImpact();
    setState(() => _dailyReminderTime = picked);
    final prefs = await SharedPreferences.getInstance();
    await prefs.setInt(DailyReminderPrompt.hourKey, picked.hour);
    await prefs.setInt(DailyReminderPrompt.minuteKey, picked.minute);
    if (_dailyReminderEnabled) {
      await NotificationService.instance.scheduleDailyExpenseReminder(picked);
    }
  }

  // ══════════════════════════════════════════════════════════════════════════
  // SHARE & RATE FUNCTIONS
  // ══════════════════════════════════════════════════════════════════════════

  Future<void> _shareApp() async {
    HapticFeedback.lightImpact();

    try {
      await Share.share(
        AppLinksConfig.getShareMessage(),
        subject: AppBrand.fullName,
      );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Unable to share: ${e.toString()}'),
          backgroundColor: Theme.of(context).colorScheme.error,
        ),
      );
    }
  }

  Future<void> _copyAppLink() async {
    HapticFeedback.lightImpact();

    await Clipboard.setData(
      const ClipboardData(text: AppLinksConfig.websiteUrl),
    );

    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: const Row(
          children: [
            Icon(Icons.check_circle, color: Colors.white, size: 20),
            SizedBox(width: 12),
            Text('Link copied to clipboard!'),
          ],
        ),
        backgroundColor: Theme.of(context).brightness == Brightness.dark
            ? LifeFlowPalette.darkSuccess
            : LifeFlowPalette.lightSuccess,
        duration: const Duration(seconds: 2),
      ),
    );
  }

  Future<void> _rateApp() async {
    HapticFeedback.lightImpact();

    // Detect platform and open appropriate store
    final Uri storeUrl;
    if (Theme.of(context).platform == TargetPlatform.iOS) {
      storeUrl = Uri.parse(AppLinksConfig.appStoreUrl);
    } else {
      storeUrl = Uri.parse(AppLinksConfig.playStoreUrl);
    }

    try {
      if (await canLaunchUrl(storeUrl)) {
        await launchUrl(storeUrl, mode: LaunchMode.externalApplication);
      } else {
        // Fallback to website
        final webUrl = Uri.parse(AppLinksConfig.websiteUrl);
        if (await canLaunchUrl(webUrl)) {
          await launchUrl(webUrl, mode: LaunchMode.externalApplication);
        } else {
          throw Exception('Could not open store');
        }
      }
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: const Text('App store not available yet. Coming soon!'),
          backgroundColor: Theme.of(context).brightness == Brightness.dark
              ? LifeFlowPalette.darkWarning
              : LifeFlowPalette.lightWarning,
        ),
      );
    }
  }

  Future<void> _changePin() async {
    final currentPin = await showDialog<String>(
      context: context,
      builder: (context) => const _PinInputDialog(title: 'Enter Current PIN'),
    );

    if (currentPin == null) return;

    final isValid = await _storage.verifyPin(currentPin);
    if (!isValid) {
      _showError('Incorrect PIN');
      return;
    }

    if (!mounted) return;
    final result = await Navigator.push(
      context,
      MaterialPageRoute(builder: (context) => const PinSetupScreen()),
    );

    if (result == true && mounted) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(const SnackBar(content: Text('PIN updated successfully')));
    }
  }

  Future<void> _toggleBiometric(bool value) async {
    if (value) {
      final available = await _biometric.canCheckBiometrics();
      if (!available) {
        _showError('Biometric authentication not available');
        return;
      }

      final result = await _biometric.authenticate();
      if (result == BiometricAuthResult.success) {
        await _storage.setBiometricEnabled(true);
        if (!mounted) return;
        setState(() {
          _biometricEnabled = true;
        });
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(const SnackBar(content: Text('Biometric enabled')));
      } else {
        _showError('Authentication failed');
      }
    } else {
      await _storage.setBiometricEnabled(false);
      if (!mounted) return;
      setState(() {
        _biometricEnabled = false;
      });
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(const SnackBar(content: Text('Biometric disabled')));
    }
  }

  Future<void> _testNotification() async {
    try {
      await NotificationService.instance.showTestNotification();

      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: const Text(
            'Test notification sent! Check your notification tray.',
          ),
          backgroundColor: Theme.of(context).brightness == Brightness.dark
              ? LifeFlowPalette.darkSuccess
              : LifeFlowPalette.lightSuccess,
        ),
      );
    } catch (e) {
      if (!mounted) return;
      _showError('Failed: $e');
    }
  }

  void _showError(String message) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        backgroundColor: Theme.of(context).colorScheme.error,
      ),
    );
  }

  String _getThemeLabel(ThemeMode mode) {
    switch (mode) {
      case ThemeMode.light:
        return 'Light Mode';
      case ThemeMode.dark:
        return 'Dark Mode';
      case ThemeMode.system:
        return 'System Default';
    }
  }

  void _showClearDataDialog() {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Clear All Data'),
        content: const Text(
          'This will permanently delete:\n'
          '• All transactions & transfers\n'
          '• All bills & recurring entries\n'
          '• All tasks & services\n'
          '• All accounts & assets\n'
          '• Custom categories\n\n'
          'App settings (PIN, theme, currency) are kept.\n\n'
          'This action cannot be undone!',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () async {
              Navigator.pop(context);
              await _performClearData();
            },
            child: Text(
              'Delete All',
              style: TextStyle(color: Theme.of(context).colorScheme.error),
            ),
          ),
        ],
      ),
    );
  }

  Future<void> _performClearData() async {
    try {
      showDialog(
        context: context,
        barrierDismissible: false,
        builder: (context) => const Center(
          child: Card(
            child: Padding(
              padding: EdgeInsets.all(24),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  CircularProgressIndicator(),
                  SizedBox(height: 16),
                  Text('Clearing all data...'),
                ],
              ),
            ),
          ),
        ),
      );

      await BackupService.instance.clearAllData();

      if (!mounted) return;
      Navigator.pop(context);

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: const Row(
            children: [
              Icon(Icons.check_circle, color: Colors.white),
              SizedBox(width: 12),
              Expanded(child: Text('All data cleared successfully.')),
            ],
          ),
          backgroundColor: Theme.of(context).brightness == Brightness.dark
              ? LifeFlowPalette.darkSuccess
              : LifeFlowPalette.lightSuccess,
          duration: const Duration(seconds: 3),
        ),
      );
    } catch (e) {
      if (!mounted) return;
      if (Navigator.canPop(context)) Navigator.pop(context);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('❌ Failed to clear data: ${e.toString()}'),
          backgroundColor: Colors.red,
        ),
      );
    }
  }

  Future<void> _logout() async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Logout'),
        content: const Text('Are you sure you want to logout?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Logout'),
          ),
        ],
      ),
    );

    if (confirm == true) {
      await AuthRepository().logout();
      ref.invalidate(isLoggedInProvider);

      if (!mounted) return;

      Navigator.of(context).pushAndRemoveUntil(
        MaterialPageRoute(builder: (context) => const LoginScreen()),
        (route) => false,
      );
    }
  }

  // ══════════════════════════════════════════════════════════════════════════
  // DATA MANAGEMENT FUNCTIONS
  // ══════════════════════════════════════════════════════════════════════════

  /// Returns true and opens the upgrade screen if the user is not Premium.
  bool _requiresPremium() {
    final status = ref.read(premiumStatusProvider).valueOrNull;
    if (status == null || status.hasFullAccess) return false;
    Navigator.pushNamed(context, '/upgrade');
    return true;
  }

  Future<void> _exportIndividualCSV() async {
    if (_requiresPremium()) return;
    final selectedModules = await showDialog<List<String>>(
      context: context,
      builder: (context) => const ExportDataDialog(),
    );

    if (selectedModules == null || selectedModules.isEmpty) return;

    setState(() => _exporting = true);

    try {
      await CsvExportService().exportSelectedModules(selectedModules);

      if (!mounted) return;

      _showExportSuccessDialog(); // UPDATED
    } catch (e) {
      ErrorHandler.logError('ExportIndividual', e);

      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('❌ Export failed: ${e.toString()}'),
          backgroundColor: Colors.red,
          duration: const Duration(seconds: 5),
        ),
      );
    } finally {
      if (mounted) {
        setState(() => _exporting = false);
      }
    }
  }

  Future<void> _exportAllAsZIP() async {
    if (_requiresPremium()) return;
    setState(() => _exporting = true);

    try {
      await CsvExportService().exportAllAsZip();

      if (!mounted) return;

      _showExportSuccessDialog(); // UPDATED
    } catch (e) {
      ErrorHandler.logError('ExportZIP', e);

      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('❌ ZIP export failed: ${e.toString()}'),
          backgroundColor: Colors.red,
          duration: const Duration(seconds: 5),
        ),
      );
    } finally {
      if (mounted) {
        setState(() => _exporting = false);
      }
    }
  }

  Future<void> _createBackup() async {
    if (_requiresPremium()) return;
    try {
      showDialog(
        context: context,
        barrierDismissible: false,
        builder: (context) => const Center(
          child: Card(
            child: Padding(
              padding: EdgeInsets.all(24),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  CircularProgressIndicator(),
                  SizedBox(height: 16),
                  Text('Creating backup...'),
                ],
              ),
            ),
          ),
        ),
      );

      await BackupService.instance.createBackup();

      if (!mounted) return;
      Navigator.pop(context);

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Row(
            children: [
              Icon(Icons.check_circle, color: Colors.white),
              SizedBox(width: 12),
              Expanded(child: Text('Backup created successfully!')),
            ],
          ),
          backgroundColor: Colors.green,
          duration: Duration(seconds: 3),
        ),
      );
    } catch (e) {
      if (!mounted) return;
      Navigator.pop(context);

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('❌ Backup failed: ${e.toString()}'),
          backgroundColor: Colors.red,
        ),
      );
    }
  }

  Future<void> _restoreBackup() async {
    if (_requiresPremium()) return;
    try {
      final (backupData, filePath) = await BackupService.instance
          .previewBackup();

      if (backupData == null || filePath == null) return;

      if (!mounted) return;

      await showDialog<void>(
        context: context,
        builder: (context) => RestorePreviewDialog(
          backupData: backupData,
          onRestore: (selectedMode) async {
            Navigator.pop(context);
            await _performRestore(selectedMode, filePath);
          },
        ),
      );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('❌ Error reading backup: ${e.toString()}'),
          backgroundColor: Colors.red,
        ),
      );
    }
  }

  Future<void> _performRestore(RestoreMode mode, String filePath) async {
    String currentProgress = 'Starting restore...';

    try {
      showDialog(
        context: context,
        barrierDismissible: false,
        builder: (dialogContext) => StatefulBuilder(
          builder: (context, setState) {
            return AlertDialog(
              title: const Row(
                children: [
                  SizedBox(
                    width: 24,
                    height: 24,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  ),
                  SizedBox(width: 12),
                  Text('Restoring...'),
                ],
              ),
              content: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(currentProgress),
                  const SizedBox(height: 8),
                  const LinearProgressIndicator(),
                ],
              ),
            );
          },
        ),
      );

      final result = await BackupService.instance.restoreBackup(
        mode: mode,
        filePath: filePath,
        onProgress: (progress) {
          currentProgress = progress;
          debugPrint('📊 Progress: $progress');
        },
      );

      if (!mounted) return;
      Navigator.pop(context);

      final skipped = result.skippedDuplicates;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            'Restored ${result.imported} items'
            '${skipped > 0 ? ' · $skipped already existed and were skipped' : ''}',
          ),
          backgroundColor: Colors.green,
          duration: const Duration(seconds: 4),
        ),
      );
    } catch (e) {
      if (!mounted) return;

      if (Navigator.canPop(context)) {
        Navigator.pop(context);
      }

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('❌ Restore failed: ${e.toString()}'),
          backgroundColor: Colors.red,
          duration: const Duration(seconds: 4),
        ),
      );
    }
  }

  Future<void> _importCsv() async {
    String currentProgress = '';

    try {
      showDialog(
        context: context,
        barrierDismissible: false,
        builder: (context) => StatefulBuilder(
          builder: (context, setDialogState) => AlertDialog(
            title: const Row(
              children: [
                SizedBox(
                  width: 24,
                  height: 24,
                  child: CircularProgressIndicator(strokeWidth: 2),
                ),
                SizedBox(width: 12),
                Text('Importing...'),
              ],
            ),
            content: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(currentProgress),
                const SizedBox(height: 8),
                const LinearProgressIndicator(),
              ],
            ),
          ),
        ),
      );

      final imported = await CsvImportService.instance.importFromCsv(
        onProgress: (progress) {
          currentProgress = progress;
        },
      );

      if (!mounted) return;
      Navigator.pop(context);

      final total = imported.values.fold(0, (sum, count) => sum + count);

      if (total == 0) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text(
              '⚠️ No data imported. Check CSV format.\n\n'
              'Expected headers:\n'
              'Transactions: type,date,amount,currency,category,note\n'
              'Bills: name,amount,dueDate,recurrence,category',
            ),
            backgroundColor: Colors.orange,
            duration: Duration(seconds: 6),
          ),
        );
        return;
      }

      final details = imported.entries
          .where((e) => e.value > 0)
          .map((e) => '${e.value} ${e.key}')
          .join(', ');

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Imported $total items!\n$details'),
          backgroundColor: Colors.green,
          duration: const Duration(seconds: 4),
        ),
      );
    } catch (e) {
      if (!mounted) return;
      Navigator.pop(context);

      String errorMsg = e.toString();
      if (errorMsg.contains('FormatException')) {
        errorMsg = 'Invalid CSV format. Please check file structure.';
      } else if (errorMsg.contains('FileNotFoundException')) {
        errorMsg = 'File not found. Please select a valid CSV file.';
      }

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('❌ Import failed: $errorMsg'),
          backgroundColor: Colors.red,
          duration: const Duration(seconds: 5),
        ),
      );
    }
  }

  // UPDATED: Warning dialog before CSV import
  Future<void> _showImportCsvWarning() async {
    HapticFeedback.lightImpact();

    final confirm = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Row(
          children: [
            Icon(Icons.info_outline, color: Colors.orange),
            SizedBox(width: 12),
            Text('CSV Import'),
          ],
        ),
        content: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'CSV import is designed for Excel analysis and data portability.',
                style: TextStyle(fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: 16),
              const Text(
                '⚠️ CSV import may not preserve:',
                style: TextStyle(fontWeight: FontWeight.w500),
              ),
              const SizedBox(height: 8),
              _buildWarningItem('Bill payment history'),
              _buildWarningItem('Task completion status'),
              _buildWarningItem('Category favorites'),
              _buildWarningItem('Personal/Business scope'),
              _buildWarningItem('Some date/time details'),
              const SizedBox(height: 16),
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: Colors.blue.withValues(alpha: 0.1),
                  borderRadius: BorderRadius.circular(8),
                  border: Border.all(color: Colors.blue.withValues(alpha: 0.3)),
                ),
                child: const Row(
                  children: [
                    Icon(Icons.backup, color: Colors.blue, size: 20),
                    SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        'For 100% accurate restore, use "Restore Backup" instead!',
                        style: TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Import Anyway'),
          ),
        ],
      ),
    );

    if (confirm == true && mounted) {
      _importCsv();
    }
  }

  // UPDATED: Export success dialog with tips
  void _showExportSuccessDialog() {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Row(
          children: [
            Icon(Icons.check_circle, color: Colors.green),
            SizedBox(width: 12),
            Text('Export Successful!'),
          ],
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Data exported successfully!',
              style: TextStyle(fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 16),
            const Text(
              'CSV files are perfect for:',
              style: TextStyle(fontSize: 13, fontWeight: FontWeight.w500),
            ),
            const SizedBox(height: 8),
            _buildInfoItem('Excel analysis'),
            _buildInfoItem('Data portability'),
            _buildInfoItem('Importing to other apps'),
            const SizedBox(height: 16),
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: Colors.blue.withValues(alpha: 0.1),
                borderRadius: BorderRadius.circular(8),
              ),
              child: const Text(
                '💡 For device migration or backup, use "Create Backup" instead for 100% accuracy.',
                style: TextStyle(fontSize: 12),
              ),
            ),
          ],
        ),
        actions: [
          FilledButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Got it'),
          ),
        ],
      ),
    );
  }

  Widget _buildWarningItem(String text) {
    return Padding(
      padding: const EdgeInsets.only(left: 8, bottom: 4),
      child: Row(
        children: [
          const Icon(Icons.remove, size: 16, color: Colors.orange),
          const SizedBox(width: 8),
          Expanded(child: Text(text, style: const TextStyle(fontSize: 13))),
        ],
      ),
    );
  }

  Widget _buildInfoItem(String text) {
    return Padding(
      padding: const EdgeInsets.only(left: 8, bottom: 4),
      child: Row(
        children: [
          const Icon(Icons.check, size: 16, color: Colors.green),
          const SizedBox(width: 8),
          Text(text, style: const TextStyle(fontSize: 13)),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final colors = LifeFlowScreenTheme.services(context);
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final themeMode = ref.watch(themeProvider);

    return Scaffold(
      backgroundColor: colors.body,
      appBar: AppBar(
        backgroundColor: colors.header,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        scrolledUnderElevation: 0,
        title: const Text('Settings'),
      ),
      body: _loadingPrefs
          ? const Center(child: CircularProgressIndicator())
          : ListView(
              padding: const EdgeInsets.all(16),
              children: [
                // ── Premium Status Card ──────────────────────────────────
                ref
                    .watch(premiumStatusProvider)
                    .when(
                      loading: () => const SizedBox.shrink(),
                      error: (_, _) => const SizedBox.shrink(),
                      data: (status) {
                        final primary = Theme.of(context).colorScheme.primary;
                        final Color cardColor;
                        final String label;
                        final String sublabel;
                        final IconData icon;
                        if (status.isPremium) {
                          cardColor = Colors.green;
                          label = 'Premium Active';
                          sublabel = 'Thank you for supporting LifeFlow!';
                          icon = Icons.star;
                        } else if (status.isPromoActive) {
                          cardColor = Colors.teal;
                          label = 'Promo Access';
                          sublabel = 'Promo code applied — full access enabled';
                          icon = Icons.local_offer_outlined;
                        } else if (status.isInTrial) {
                          cardColor = primary;
                          label = 'Founding Trial';
                          sublabel =
                              '${status.trialDaysLeft} day${status.trialDaysLeft == 1 ? '' : 's'} of full access left — Upgrade anytime';
                          icon = Icons.timer_outlined;
                        } else {
                          cardColor = Theme.of(context).colorScheme.error;
                          label = 'Free Plan';
                          sublabel =
                              'Upgrade for more accounts, reports & backup';
                          icon = Icons.lock_outline;
                        }
                        return GestureDetector(
                          onTap: () => Navigator.pushNamed(context, '/upgrade'),
                          child: Container(
                            margin: const EdgeInsets.only(bottom: 16),
                            padding: const EdgeInsets.all(16),
                            decoration: BoxDecoration(
                              color: cardColor.withValues(alpha: 0.1),
                              borderRadius: BorderRadius.circular(
                                LifeFlowTheme.radius,
                              ),
                              border: Border.all(
                                color: cardColor.withValues(alpha: 0.3),
                              ),
                            ),
                            child: Row(
                              children: [
                                Container(
                                  padding: const EdgeInsets.all(8),
                                  decoration: BoxDecoration(
                                    color: cardColor.withValues(alpha: 0.15),
                                    shape: BoxShape.circle,
                                  ),
                                  child: Icon(icon, color: cardColor, size: 22),
                                ),
                                const SizedBox(width: 12),
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        label,
                                        style: TextStyle(
                                          fontWeight: FontWeight.w700,
                                          fontSize: 15,
                                          color: cardColor,
                                        ),
                                      ),
                                      Text(
                                        sublabel,
                                        style: TextStyle(
                                          fontSize: 12,
                                          color: cardColor.withValues(
                                            alpha: 0.8,
                                          ),
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                                if (!status.isPremium)
                                  Icon(Icons.chevron_right, color: cardColor),
                              ],
                            ),
                          ),
                        );
                      },
                    ),
                const SizedBox(height: 4),
                _SettingsSectionCard(
                  title: 'Appearance',
                  colors: colors,
                  isDark: isDark,
                  children: [
                    _SettingsTile(
                      icon: Icons.palette_outlined,
                      title: 'Theme',
                      subtitle: _getThemeLabel(themeMode),
                    ),
                    const SizedBox(height: 12),
                    _buildThemeSelector(themeMode),
                    const SizedBox(height: 24),
                    _SettingsTile(
                      icon: Icons.dashboard_customize_outlined,
                      title: 'Dashboard cards',
                      subtitle: 'Show, hide and reorder dashboard cards',
                      onTap: () {
                        HapticFeedback.lightImpact();
                        Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (_) => const DashboardCardsScreen(),
                          ),
                        );
                      },
                    ),
                    const SizedBox(height: 8),
                    _SettingsTile(
                      icon: Icons.language,
                      title: 'Language',
                      subtitle: 'English — More languages coming soon',
                    ),
                    const SizedBox(height: 8),
                    _SettingsTile(
                      icon: Icons.attach_money,
                      title: 'Currency',
                      subtitle:
                          '${CurrencyService.instance.code} - ${CurrencyService.instance.name}',
                      onTap: () async {
                        HapticFeedback.lightImpact();
                        final result = await showDialog<Currency>(
                          context: context,
                          builder: (context) => const CurrencySelector(),
                        );

                        if (result != null && mounted) {
                          await CurrencyService.instance.setCurrency(result);
                          // Refresh UI to show new currency
                          setState(() {});

                          if (mounted) {
                            ScaffoldMessenger.of(context).showSnackBar(
                              SnackBar(
                                content: Text(
                                  '✅ Currency changed to ${result.code}',
                                ),
                                backgroundColor: Colors.green,
                                duration: const Duration(seconds: 2),
                              ),
                            );
                          }
                        }
                      },
                    ),
                  ],
                ),
                const SizedBox(height: 16),
                _SettingsSectionCard(
                  title: 'App Settings',
                  colors: colors,
                  isDark: isDark,
                  children: [
                    _SettingsTile(
                      icon: Icons.category_outlined,
                      title: 'Manage Categories',
                      subtitle: 'Add and edit custom categories',
                      onTap: () {
                        HapticFeedback.lightImpact();
                        Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (context) => const CategoriesScreen(),
                          ),
                        );
                      },
                    ),
                    const SizedBox(height: 8),
                    _SettingsTile(
                      icon: Icons.repeat,
                      title: 'Recurring Transactions',
                      subtitle: 'Manage automatic transactions',
                      onTap: () {
                        HapticFeedback.lightImpact();
                        Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (context) => const RecurringScreen(),
                          ),
                        );
                      },
                    ),
                    const SizedBox(height: 8),
                    _SettingsTile(
                      icon: Icons.account_balance_wallet_outlined,
                      title: 'Default Account',
                      subtitle: _settingsAccounts.isEmpty
                          ? 'No accounts yet'
                          : _settingsAccounts.length == 1
                          ? '${_settingsAccounts.first.name} (only account)'
                          : _defaultAccount != null
                          ? _defaultAccount!.name
                          : 'Not set — tap to choose',
                      onTap: () {
                        HapticFeedback.lightImpact();
                        _showDefaultAccountPicker();
                      },
                    ),
                  ],
                ),
                const SizedBox(height: 16),

                // ══════════════════════════════════════════════════════════════
                // UPDATED DATA MANAGEMENT SECTION
                // ══════════════════════════════════════════════════════════════
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      'Data Management',
                      style: Theme.of(context).textTheme.titleMedium?.copyWith(
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    // HELP BUTTON
                    IconButton(
                      icon: const Icon(Icons.help_outline, size: 22),
                      tooltip: 'Help: Understanding Data Management',
                      onPressed: () {
                        HapticFeedback.lightImpact();
                        Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (context) =>
                                const DataManagementHelpScreen(),
                          ),
                        );
                      },
                    ),
                  ],
                ),
                const SizedBox(height: 12),

                _SettingsSectionCard(
                  title: 'Backup & Data',
                  colors: colors,
                  isDark: isDark,
                  children: [
                    // EXPORT CSV (Individual)
                    _SettingsTile(
                      icon: Icons.upload_file,
                      title: 'Export Data (CSV)',
                      subtitle:
                          'For Excel analysis • Select modules to export • Premium',
                      iconColor: Colors.green,
                      trailing: _exporting
                          ? const SizedBox(
                              width: 20,
                              height: 20,
                              child: CircularProgressIndicator(strokeWidth: 2),
                            )
                          : null,
                      onTap: _exporting
                          ? null
                          : () {
                              HapticFeedback.lightImpact();
                              _exportIndividualCSV();
                            },
                    ),
                    const SizedBox(height: 8),

                    // EXPORT ALL ZIP
                    _SettingsTile(
                      icon: Icons.folder_zip,
                      title: 'Export All Data (ZIP)',
                      subtitle:
                          'For Excel analysis • All data in one file • Premium',
                      iconColor: Colors.teal,
                      trailing: _exporting
                          ? const SizedBox(
                              width: 20,
                              height: 20,
                              child: CircularProgressIndicator(strokeWidth: 2),
                            )
                          : null,
                      onTap: _exporting
                          ? null
                          : () {
                              HapticFeedback.lightImpact();
                              _exportAllAsZIP();
                            },
                    ),

                    const SizedBox(height: 16),
                    const Divider(),
                    const SizedBox(height: 8),

                    // CREATE BACKUP (100% ACCURATE)
                    _SettingsTile(
                      icon: Icons.backup,
                      title: 'Create Backup',
                      subtitle:
                          'Perfect restore • Preserves all data & settings • Premium',
                      iconColor: Colors.blue,
                      trailing: const Icon(
                        Icons.stars,
                        color: Colors.amber,
                        size: 20,
                      ),
                      onTap: () {
                        HapticFeedback.lightImpact();
                        _createBackup();
                      },
                    ),
                    const SizedBox(height: 16),

                    // _SettingsTile(
                    //   icon: Icons.bug_report,
                    //   title: 'DEBUG: Check SharedPreferences',
                    //   subtitle: 'See what\'s stored',
                    //   iconColor: Colors.red,
                    //   onTap: () async {
                    //     final prefs = await SharedPreferences.getInstance();
                    //     final lastBackup = prefs.getString('last_backup_date');
                    //     final enabled = prefs.getBool(
                    //       'backup_reminder_enabled',
                    //     );
                    //     final freq = prefs.getInt('backup_reminder_frequency');

                    //     showDialog(
                    //       context: context,
                    //       builder: (context) => AlertDialog(
                    //         title: Text('Debug Info'),
                    //         content: Text(
                    //           'last_backup_date: $lastBackup\n'
                    //           'enabled: $enabled\n'
                    //           'frequency: $freq',
                    //         ),
                    //         actions: [
                    //           TextButton(
                    //             onPressed: () => Navigator.pop(context),
                    //             child: Text('OK'),
                    //           ),
                    //         ],
                    //       ),
                    //     );
                    //   },
                    // ),
                    BackupReminderSettingsWidget(),

                    const SizedBox(height: 16),
                    // RESTORE BACKUP (100% ACCURATE)
                    _SettingsTile(
                      icon: Icons.restore,
                      title: 'Restore Backup',
                      subtitle:
                          '100% accurate restore from backup file • Premium',
                      iconColor: Colors.orange,
                      trailing: const Icon(
                        Icons.stars,
                        color: Colors.amber,
                        size: 20,
                      ),
                      onTap: () {
                        HapticFeedback.lightImpact();
                        _restoreBackup();
                      },
                    ),

                    const SizedBox(height: 16),
                    _SettingsTile(
                      icon: Icons.content_copy,
                      title: 'Find duplicates',
                      subtitle: 'Review and remove transactions entered twice',
                      iconColor: Colors.teal,
                      onTap: () {
                        HapticFeedback.lightImpact();
                        Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (_) => const FindDuplicatesScreen(),
                          ),
                        );
                      },
                    ),

                    const SizedBox(height: 16),
                    const Divider(),
                    const SizedBox(height: 8),

                    // IMPORT CSV (WITH WARNING)
                    _SettingsTile(
                      icon: Icons.file_upload,
                      title: 'Import CSV (Advanced)',
                      subtitle:
                          'Import from Excel • May not preserve all details',
                      iconColor: Colors.purple,
                      trailing: const Icon(
                        Icons.warning_amber,
                        color: Colors.orange,
                        size: 20,
                      ),
                      onTap: _showImportCsvWarning, // Shows warning first
                    ),
                  ],
                ),

                const SizedBox(height: 16),
                _SettingsSectionCard(
                  title: 'Security',
                  colors: colors,
                  isDark: isDark,
                  children: [
                    _SettingsTile(
                      icon: Icons.pin_outlined,
                      title: 'Change PIN',
                      subtitle: 'Update your security PIN',
                      onTap: () {
                        HapticFeedback.lightImpact();
                        _changePin();
                      },
                    ),
                    const SizedBox(height: 8),
                    _SettingsSwitchTile(
                      icon: Icons.fingerprint,
                      title: 'Biometric Authentication',
                      subtitle: _biometricEnabled ? 'Enabled' : 'Disabled',
                      value: _biometricEnabled,
                      onChanged: _toggleBiometric,
                    ),
                    const SizedBox(height: 8),
                    _SettingsTile(
                      icon: Icons.lock_clock_outlined,
                      title: 'Auto-lock',
                      subtitle: AppLockService.labelFor(_autoLockSeconds),
                      onTap: () {
                        HapticFeedback.lightImpact();
                        _chooseAutoLock();
                      },
                    ),
                  ],
                ),
                const SizedBox(height: 16),

                _SettingsSectionCard(
                  title: 'Data & Privacy',
                  colors: colors,
                  isDark: isDark,
                  children: [
                    _SettingsTile(
                      icon: Icons.cloud_upload_outlined,
                      title: 'Cloud Sync',
                      subtitle: 'Coming in Phase 2',
                      trailing: Chip(
                        label: const Text(
                          'Pro',
                          style: TextStyle(fontSize: 11),
                        ),
                        backgroundColor:
                            (isDark
                                    ? LifeFlowPalette.darkWarning
                                    : LifeFlowPalette.lightWarning)
                                .withValues(alpha: 0.18),
                        padding: EdgeInsets.zero,
                      ),
                      onTap: () {
                        HapticFeedback.lightImpact();
                        ScaffoldMessenger.of(context).showSnackBar(
                          const SnackBar(
                            content: Text(
                              'Cloud sync will be available in Phase 2!',
                            ),
                          ),
                        );
                      },
                    ),
                    const SizedBox(height: 8),
                    _SettingsTile(
                      icon: Icons.delete_outline,
                      title: 'Clear All Data',
                      subtitle: 'Delete all app data',
                      iconColor: Theme.of(context).colorScheme.error,
                      textColor: Theme.of(context).colorScheme.error,
                      onTap: () {
                        HapticFeedback.mediumImpact();
                        _showClearDataDialog();
                      },
                    ),
                  ],
                ),
                const SizedBox(height: 16),
                _SettingsSectionCard(
                  title: 'Notifications',
                  colors: colors,
                  isDark: isDark,
                  children: [
                    _SettingsTile(
                      icon: Icons.notifications_active_outlined,
                      title: 'Test Notifications',
                      subtitle: 'Send a test notification now',
                      trailing: ElevatedButton(
                        onPressed: _testNotification,
                        child: const Text('Test'),
                      ),
                    ),
                    _SettingsTile(
                      icon: Icons.music_note_outlined,
                      title: 'Notification Sounds',
                      subtitle:
                          'Customise sounds per channel in system settings',
                      trailing: ElevatedButton(
                        onPressed: () => NotificationService.instance
                            .openNotificationSettings(),
                        child: const Text('Open'),
                      ),
                    ),
                    // REPLACE the _SettingsTile with a simpler standalone ListTile:
                    // ListTile(
                    //   leading: Container(
                    //     padding: const EdgeInsets.all(8),
                    //     decoration: BoxDecoration(
                    //       color: Colors.orange.withValues(alpha: 0.1),
                    //       borderRadius: BorderRadius.circular(8),
                    //     ),
                    //     child: const Icon(
                    //       Icons.notifications_active_outlined,
                    //       color: Colors.orange,
                    //       size: 20,
                    //     ),
                    //   ),
                    //   title: const Text('Reset Onboarding'),
                    //   subtitle: const Text('Test currency setup flow'),
                    //   trailing: TextButton(
                    //     // ← TextButton instead of ElevatedButton
                    //     onPressed: () async {
                    //       final prefs = await SharedPreferences.getInstance();
                    //       await prefs.remove('has_setup_currency');
                    //       await prefs.remove('first_launch');
                    //       ScaffoldMessenger.of(context).showSnackBar(
                    //         const SnackBar(
                    //           content: Text('Reset! Restart app to test'),
                    //         ),
                    //       );
                    //     },
                    //     child: const Text(
                    //       'Reset',
                    //     ), // ← short label, no overflow
                    //   ),
                    // ),
                    //FireBase Test Tiles (Only in Debug Mode)
                    // if (kDebugMode) ...[
                    //   const SizedBox(height: 16),
                    //   _SettingsSectionCard(
                    //     title: '🧪 Developer Tools (Debug Only)',
                    //     colors: colors,
                    //     isDark: isDark,
                    //     children: [
                    //       // Test Crashlytics
                    //       _SettingsTile(
                    //         icon: Icons.bug_report,
                    //         title: 'Test Crash (Fatal)',
                    //         subtitle: 'Force crash to test Crashlytics',
                    //         iconColor: Colors.red,
                    //         trailing: ElevatedButton(
                    //           onPressed: () {
                    //             // This will crash the app and send report to Firebase
                    //             throw Exception(
                    //               'Test crash from Settings screen',
                    //             );
                    //           },
                    //           style: ElevatedButton.styleFrom(
                    //             backgroundColor: Colors.red,
                    //           ),
                    //           child: const Text('Crash Now'),
                    //         ),
                    //       ),
                    //       const SizedBox(height: 8),

                    //       // Test Non-Fatal Error
                    //       _SettingsTile(
                    //         icon: Icons.error_outline,
                    //         title: 'Test Non-Fatal Error',
                    //         subtitle: 'Log error without crashing',
                    //         iconColor: Colors.orange,
                    //         trailing: ElevatedButton(
                    //           onPressed: () async {
                    //             try {
                    //               throw Exception('Test non-fatal error');
                    //             } catch (error, stackTrace) {
                    //               // Log non-fatal error
                    //               await FirebaseCrashlytics.instance
                    //                   .recordError(
                    //                     error,
                    //                     stackTrace,
                    //                     reason: 'Test error from Settings',
                    //                     fatal: false,
                    //                   );

                    //               ScaffoldMessenger.of(context).showSnackBar(
                    //                 const SnackBar(
                    //                   content: Text(
                    //                     'Non-fatal error logged to Crashlytics',
                    //                   ),
                    //                   backgroundColor: Colors.orange,
                    //                 ),
                    //               );
                    //             }
                    //           },
                    //           style: ElevatedButton.styleFrom(
                    //             backgroundColor: Colors.orange,
                    //           ),
                    //           child: const Text('Test'),
                    //         ),
                    //       ),
                    //       const SizedBox(height: 8),

                    //       // Force Upload Logs
                    //       _SettingsTile(
                    //         icon: Icons.upload,
                    //         title: 'Force Upload Crashlytics',
                    //         subtitle: 'Send pending crash reports now',
                    //         iconColor: Colors.blue,
                    //         trailing: ElevatedButton(
                    //           onPressed: () async {
                    //             await FirebaseCrashlytics.instance
                    //                 .sendUnsentReports();

                    //             ScaffoldMessenger.of(context).showSnackBar(
                    //               const SnackBar(
                    //                 content: Text('Crash reports uploaded!'),
                    //                 backgroundColor: Colors.green,
                    //               ),
                    //             );
                    //           },
                    //           child: const Text('Upload'),
                    //         ),
                    //       ),
                    //     ],
                    //   ),
                    // ],
                    const SizedBox(height: 8),
                    _SettingsSwitchTile(
                      icon: Icons.receipt_long_outlined,
                      title: 'Bill Reminders',
                      subtitle: 'Get notified about upcoming bills',
                      value: _billReminders,
                      onChanged: (value) async {
                        HapticFeedback.lightImpact();
                        setState(() => _billReminders = value);
                        await _saveBool(_billReminderKey, value);
                      },
                    ),
                    const SizedBox(height: 8),
                    _SettingsSwitchTile(
                      icon: Icons.task_outlined,
                      title: 'Task Reminders',
                      subtitle: 'Get notified about due tasks',
                      value: _taskReminders,
                      onChanged: (value) async {
                        HapticFeedback.lightImpact();
                        setState(() => _taskReminders = value);
                        await _saveBool(_taskReminderKey, value);
                      },
                    ),
                    const SizedBox(height: 8),
                    _SettingsSwitchTile(
                      icon: Icons.build_outlined,
                      title: 'Service Reminders',
                      subtitle: 'Get notified about service due dates',
                      value: _serviceReminders,
                      onChanged: (value) async {
                        HapticFeedback.lightImpact();
                        setState(() => _serviceReminders = value);
                        await _saveBool(_serviceReminderKey, value);
                      },
                    ),
                    const SizedBox(height: 8),
                    _SettingsSwitchTile(
                      icon: Icons.bolt_outlined,
                      title: 'Quick Add Notification',
                      subtitle: _backTapEnabled
                          ? 'Required while Double Back Tap is on'
                          : 'Persistent shortcut in your notification shade',
                      value: QuickAddNotificationCoupling.displayedValue(
                        userPreference: _quickAddNotification,
                        backTapEnabled: _backTapEnabled,
                      ),
                      onChanged:
                          QuickAddNotificationCoupling.isEditable(
                            backTapEnabled: _backTapEnabled,
                          )
                          ? _toggleQuickAddNotification
                          : null,
                    ),
                    const SizedBox(height: 8),
                    _SettingsSwitchTile(
                      icon: Icons.vibration,
                      title: 'Double Back Tap',
                      subtitle:
                          'Double-tap the back of your phone to open Quick '
                          'Add from anywhere — even locked. Uses extra '
                          'battery while enabled.',
                      value: _backTapEnabled,
                      onChanged: _toggleBackTap,
                    ),
                    const SizedBox(height: 8),
                    _SettingsSwitchTile(
                      icon: Icons.event_repeat_outlined,
                      title: 'Daily Expense Reminder',
                      subtitle: 'A daily nudge to log your expenses and income',
                      value: _dailyReminderEnabled,
                      onChanged: _toggleDailyReminder,
                    ),
                    if (_dailyReminderEnabled) ...[
                      const SizedBox(height: 8),
                      _SettingsTile(
                        icon: Icons.access_time,
                        title: 'Reminder Time',
                        subtitle:
                            'Daily at ${_dailyReminderTime.format(context)}',
                        trailing: TextButton(
                          onPressed: _pickDailyReminderTime,
                          child: const Text('Change'),
                        ),
                      ),
                    ],
                  ],
                ),
                const SizedBox(height: 16),

                // ══════════════════════════════════════════════════════════════
                // SHARE APP SECTION
                // ══════════════════════════════════════════════════════════════
                _SettingsSectionCard(
                  title: 'Share LifeFlow',
                  colors: colors,
                  isDark: isDark,
                  children: [
                    _SettingsTile(
                      icon: Icons.share,
                      title: 'Share App',
                      subtitle: 'Recommend LifeFlow to friends & family',
                      iconColor: isDark
                          ? LifeFlowPalette.darkPrimary
                          : LifeFlowPalette.lightPrimary,
                      onTap: _shareApp,
                    ),
                    const SizedBox(height: 8),
                    _SettingsTile(
                      icon: Icons.copy,
                      title: 'Copy Link',
                      subtitle: 'Copy app link to clipboard',
                      iconColor: Colors.teal,
                      onTap: _copyAppLink,
                    ),
                    const SizedBox(height: 8),
                    _SettingsTile(
                      icon: Icons.star_rate,
                      title: 'Rate Us',
                      subtitle: 'Love LifeFlow? Give us 5 stars!',
                      iconColor: Colors.amber,
                      trailing: const Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(Icons.star, color: Colors.amber, size: 16),
                          Icon(Icons.star, color: Colors.amber, size: 16),
                          Icon(Icons.star, color: Colors.amber, size: 16),
                          Icon(Icons.star, color: Colors.amber, size: 16),
                          Icon(Icons.star, color: Colors.amber, size: 16),
                        ],
                      ),
                      onTap: _rateApp,
                    ),
                  ],
                ),
                const SizedBox(height: 16),
                _SettingsSectionCard(
                  title: 'Support & About',
                  colors: colors,
                  isDark: isDark,
                  children: [
                    _SettingsTile(
                      icon: Icons.info_outline,
                      title: 'About LifeFlow',
                      subtitle: 'Version, credits, and information',
                      onTap: () {
                        HapticFeedback.lightImpact();
                        Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (context) => const AboutScreen(),
                          ),
                        );
                      },
                    ),
                    const SizedBox(height: 8),
                    _SettingsTile(
                      icon: Icons.policy_outlined,
                      title: 'Privacy Policy',
                      subtitle: 'How we handle your data',
                      onTap: () {
                        HapticFeedback.lightImpact();
                        Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (context) => const PrivacyPolicyScreen(),
                          ),
                        );
                      },
                    ),
                    const SizedBox(height: 8),
                    _SettingsTile(
                      icon: Icons.description_outlined,
                      title: 'Terms of Service',
                      subtitle: 'Terms and conditions',
                      onTap: () {
                        HapticFeedback.lightImpact();
                        Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (context) => const TermsOfServiceScreen(),
                          ),
                        );
                      },
                    ),
                    const SizedBox(height: 8),
                    _SettingsTile(
                      icon: Icons.help_outline,
                      title: 'Help & Support',
                      subtitle: 'User guide and tutorials',
                      onTap: () {
                        HapticFeedback.lightImpact();
                        Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (context) => const HelpScreen(),
                          ),
                        );
                      },
                    ),
                    const SizedBox(height: 8),
                    _SettingsTile(
                      icon: Icons.info_outline,
                      title: 'App Version',
                      subtitle: _appVersion.isEmpty
                          ? 'Loading...'
                          : _appVersion,
                    ),
                  ],
                ),
                const SizedBox(height: 20),
                OutlinedButton.icon(
                  onPressed: _logout,
                  icon: Icon(
                    Icons.logout,
                    color: Theme.of(context).colorScheme.error,
                  ),
                  label: Text(
                    'Logout',
                    style: TextStyle(
                      color: Theme.of(context).colorScheme.error,
                    ),
                  ),
                  style: OutlinedButton.styleFrom(
                    side: BorderSide(
                      color: Theme.of(context).colorScheme.error,
                    ),
                    padding: const EdgeInsets.symmetric(vertical: 16),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(18),
                    ),
                  ),
                ),
                const SizedBox(height: 24),
              ],
            ),
    );
  }

  Widget _buildThemeSelector(ThemeMode themeMode) {
    return Row(
      children: [
        Expanded(
          child: _ThemeOptionChip(
            label: 'Light',
            selected: themeMode == ThemeMode.light,
            onTap: () async {
              HapticFeedback.lightImpact();
              await ref.read(themeProvider.notifier).setTheme(ThemeMode.light);
            },
          ),
        ),
        const SizedBox(width: 10),
        Expanded(
          child: _ThemeOptionChip(
            label: 'Dark',
            selected: themeMode == ThemeMode.dark,
            onTap: () async {
              HapticFeedback.lightImpact();
              await ref.read(themeProvider.notifier).setTheme(ThemeMode.dark);
            },
          ),
        ),
        const SizedBox(width: 10),
        Expanded(
          child: _ThemeOptionChip(
            label: 'System',
            selected: themeMode == ThemeMode.system,
            onTap: () async {
              HapticFeedback.lightImpact();
              await ref.read(themeProvider.notifier).setTheme(ThemeMode.system);
            },
          ),
        ),
      ],
    );
  }
}

// ══════════════════════════════════════════════════════════════════════════
// WIDGET COMPONENTS
// ══════════════════════════════════════════════════════════════════════════

/// A Settings group. With a [title] it is collapsible: tap the header to
/// open / close it (like Quick Add on the Money tab). Closed by default;
/// the choice is remembered per section.
class _SettingsSectionCard extends StatefulWidget {
  final String title;
  final List<Widget> children;
  final LifeFlowScreenColors colors;
  final bool isDark;

  const _SettingsSectionCard({
    required this.title,
    required this.children,
    required this.colors,
    required this.isDark,
  });

  static const _icons = <String, IconData>{
    'Appearance': Icons.palette_outlined,
    'App Settings': Icons.tune_rounded,
    'Backup & Data': Icons.storage_rounded,
    'Security': Icons.lock_outline_rounded,
    'Data & Privacy': Icons.privacy_tip_outlined,
    'Notifications': Icons.notifications_none_rounded,
    'Share LifeFlow': Icons.share_outlined,
    'Support & About': Icons.help_outline_rounded,
  };

  @override
  State<_SettingsSectionCard> createState() => _SettingsSectionCardState();
}

class _SettingsSectionCardState extends State<_SettingsSectionCard> {
  bool _open = false;

  String get _key => 'settings_section_open_${widget.title}';
  bool get _collapsible => widget.title.isNotEmpty;

  @override
  void initState() {
    super.initState();
    if (_collapsible) _load();
  }

  Future<void> _load() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final open = prefs.getBool(_key);
      if (open != null && mounted) setState(() => _open = open);
    } catch (_) {}
  }

  Future<void> _toggle() async {
    HapticFeedback.selectionClick();
    setState(() => _open = !_open);
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setBool(_key, _open);
    } catch (_) {}
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final icon = _SettingsSectionCard._icons[widget.title] ?? Icons.settings;

    return Container(
      clipBehavior: Clip.antiAlias,
      decoration: BoxDecoration(
        color: widget.colors.card,
        borderRadius: BorderRadius.circular(LifeFlowTheme.radius),
        border: Border.all(color: theme.dividerColor, width: 1),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: widget.isDark ? 0.12 : 0.03),
            blurRadius: 14,
            offset: const Offset(0, 6),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (_collapsible)
            Material(
              color: Colors.transparent,
              child: InkWell(
                onTap: _toggle,
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(16, 14, 12, 14),
                  child: Row(
                    children: [
                      Container(
                        width: 32,
                        height: 32,
                        decoration: BoxDecoration(
                          color: theme.colorScheme.primary.withValues(
                            alpha: 0.12,
                          ),
                          borderRadius: BorderRadius.circular(10),
                        ),
                        child: Icon(
                          icon,
                          size: 18,
                          color: theme.colorScheme.primary,
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Text(
                          widget.title,
                          style: theme.textTheme.titleMedium?.copyWith(
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                      AnimatedRotation(
                        turns: _open ? 0.5 : 0,
                        duration: const Duration(milliseconds: 200),
                        child: Icon(
                          Icons.keyboard_arrow_down_rounded,
                          color: theme.textTheme.bodySmall?.color,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          AnimatedSize(
            duration: const Duration(milliseconds: 220),
            curve: Curves.easeOut,
            alignment: Alignment.topCenter,
            child: _collapsible && !_open
                ? const SizedBox(width: double.infinity)
                : Padding(
                    padding: EdgeInsets.fromLTRB(
                      16,
                      _collapsible ? 0 : 16,
                      16,
                      16,
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: widget.children,
                    ),
                  ),
          ),
        ],
      ),
    );
  }
}

class _SettingsTile extends StatelessWidget {
  final IconData icon;
  final String title;
  final String subtitle;
  final VoidCallback? onTap;
  final Widget? trailing;
  final Color? textColor;
  final Color? iconColor;

  const _SettingsTile({
    required this.icon,
    required this.title,
    required this.subtitle,
    this.onTap,
    this.trailing,
    this.textColor,
    this.iconColor,
  });

  @override
  Widget build(BuildContext context) {
    final accent = iconColor ?? Theme.of(context).colorScheme.primary;

    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(18),
      child: Container(
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: Theme.of(context).colorScheme.surface,
          borderRadius: BorderRadius.circular(18),
          border: Border.all(color: Theme.of(context).dividerColor, width: 1),
        ),
        child: Row(
          children: [
            Container(
              width: 42,
              height: 42,
              decoration: BoxDecoration(
                color: accent.withValues(alpha: 0.12),
                borderRadius: BorderRadius.circular(14),
              ),
              child: Icon(icon, color: accent, size: 20),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: Theme.of(
                      context,
                    ).textTheme.labelLarge?.copyWith(color: textColor),
                  ),
                  const SizedBox(height: 2),
                  Text(subtitle, style: Theme.of(context).textTheme.bodySmall),
                ],
              ),
            ),
            trailing ??
                (onTap != null
                    ? Icon(
                        Icons.arrow_forward_ios,
                        size: 16,
                        color: Theme.of(context).textTheme.bodySmall?.color,
                      )
                    : const SizedBox.shrink()),
          ],
        ),
      ),
    );
  }
}

class _SettingsSwitchTile extends StatelessWidget {
  final IconData icon;
  final String title;
  final String subtitle;
  final bool value;
  final ValueChanged<bool>? onChanged;

  const _SettingsSwitchTile({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.value,
    required this.onChanged,
  });

  @override
  Widget build(BuildContext context) {
    final accent = Theme.of(context).colorScheme.primary;

    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Theme.of(context).colorScheme.surface,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: Theme.of(context).dividerColor, width: 1),
      ),
      child: Row(
        children: [
          Container(
            width: 42,
            height: 42,
            decoration: BoxDecoration(
              color: accent.withValues(alpha: 0.12),
              borderRadius: BorderRadius.circular(14),
            ),
            child: Icon(icon, color: accent, size: 20),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(title, style: Theme.of(context).textTheme.labelLarge),
                const SizedBox(height: 2),
                Text(subtitle, style: Theme.of(context).textTheme.bodySmall),
              ],
            ),
          ),
          Switch(value: value, onChanged: onChanged),
        ],
      ),
    );
  }
}

class _ThemeOptionChip extends StatelessWidget {
  final String label;
  final bool selected;
  final VoidCallback onTap;

  const _ThemeOptionChip({
    required this.label,
    required this.selected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final primary = Theme.of(context).colorScheme.primary;

    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(16),
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 12),
        decoration: BoxDecoration(
          color: selected
              ? primary.withValues(alpha: 0.14)
              : Theme.of(context).colorScheme.surface,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(
            color: selected ? primary : Theme.of(context).dividerColor,
            width: 1,
          ),
        ),
        child: Center(
          child: Text(
            label,
            style: Theme.of(context).textTheme.labelLarge?.copyWith(
              color: selected ? primary : null,
              fontWeight: FontWeight.w700,
            ),
          ),
        ),
      ),
    );
  }
}

class _PinInputDialog extends StatefulWidget {
  final String title;

  const _PinInputDialog({required this.title});

  @override
  State<_PinInputDialog> createState() => _PinInputDialogState();
}

class _PinInputDialogState extends State<_PinInputDialog> {
  final _controller = TextEditingController();

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: Text(widget.title),
      content: TextField(
        controller: _controller,
        decoration: const InputDecoration(
          labelText: 'PIN',
          border: OutlineInputBorder(),
        ),
        obscureText: true,
        keyboardType: TextInputType.number,
        maxLength: 6,
        autofocus: true,
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: const Text('Cancel'),
        ),
        FilledButton(
          onPressed: () => Navigator.pop(context, _controller.text),
          child: const Text('Verify'),
        ),
      ],
    );
  }
}
