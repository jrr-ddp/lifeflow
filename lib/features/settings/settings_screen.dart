import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:package_info_plus/package_info_plus.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:lifeflow/app/app.dart';
import 'package:lifeflow/app/theme/lifeflow_theme.dart';
import 'package:lifeflow/app/theme/theme_provider.dart';
import 'package:lifeflow/data/repositories/auth_repository.dart';
import 'package:lifeflow/features/auth/login_screen.dart';
import 'package:lifeflow/features/auth/pin_setup_screen.dart';
import 'package:lifeflow/features/categories/categories_screen.dart';
import 'package:lifeflow/features/recurring/recurring_screen.dart';
import 'package:lifeflow/features/settings/about_screen.dart';
import 'package:lifeflow/features/settings/help_screen.dart';
import 'package:lifeflow/features/settings/privacy_policy_screen.dart';
import 'package:lifeflow/features/settings/terms_of_service_screen.dart';
import 'package:lifeflow/services/notifications/notification_service.dart';
import 'package:lifeflow/services/security/biometric_service.dart';
import 'package:lifeflow/services/security/secure_storage_service.dart';
import '../../services/csv_export_service.dart';
import 'package:lifeflow/features/settings/export_data_dialog.dart';
import 'package:lifeflow/core/utils/error_handler.dart';

class SettingsScreen extends ConsumerStatefulWidget {
  const SettingsScreen({super.key});

  @override
  ConsumerState<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends ConsumerState<SettingsScreen> {
  String _appVersion = '';
  bool _biometricEnabled = false;
  bool _billReminders = true;
  bool _taskReminders = true;
  bool _serviceReminders = true;
  bool _loadingPrefs = true;
  bool _exporting = false;

  final _storage = SecureStorageService.instance;
  final _biometric = BiometricService.instance;

  static const _billReminderKey = 'settings_bill_reminders';
  static const _taskReminderKey = 'settings_task_reminders';
  static const _serviceReminderKey = 'settings_service_reminders';

  @override
  void initState() {
    super.initState();
    _loadAppVersion();
    _loadBiometricStatus();
    _loadReminderSettings();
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
    if (!mounted) return;
    setState(() {
      _biometricEnabled = enabled;
    });
  }

  Future<void> _loadReminderSettings() async {
    final prefs = await SharedPreferences.getInstance();
    if (!mounted) return;
    setState(() {
      _billReminders = prefs.getBool(_billReminderKey) ?? true;
      _taskReminders = prefs.getBool(_taskReminderKey) ?? true;
      _serviceReminders = prefs.getBool(_serviceReminderKey) ?? true;
      _loadingPrefs = false;
    });
  }

  Future<void> _saveBool(String key, bool value) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(key, value);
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
            '✅ Test notification sent! Check your notification tray.',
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

  Future<void> _showNotificationDiagnostics() async {
    try {
      final enabled = await NotificationService.instance
          .areNotificationsEnabled();
      final pending = await NotificationService.instance
          .getPendingNotifications();

      if (!mounted) return;

      showDialog(
        context: context,
        builder: (context) => AlertDialog(
          title: const Text('Notification Diagnostics'),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('Status: ${enabled ? "✅ Enabled" : "❌ Disabled"}'),
                const SizedBox(height: 8),
                Text('Pending notifications: ${pending.length}'),
                const SizedBox(height: 16),
                if (pending.isNotEmpty) ...[
                  const Text(
                    'Scheduled notifications:',
                    style: TextStyle(fontWeight: FontWeight.bold),
                  ),
                  const SizedBox(height: 8),
                  ...pending.map(
                    (n) => Padding(
                      padding: const EdgeInsets.only(bottom: 4),
                      child: Text('• ID ${n.id}: ${n.title}'),
                    ),
                  ),
                ] else
                  const Text('No notifications scheduled'),
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('Close'),
            ),
          ],
        ),
      );
    } catch (e) {
      if (!mounted) return;
      _showError('Error: $e');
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

  void _showBackupDialog() {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Backup Data'),
        content: const Text(
          'Export your data as a backup file.\n\nThis feature will be available soon!',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('OK'),
          ),
        ],
      ),
    );
  }

  void _showClearDataDialog() {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Clear All Data'),
        content: const Text(
          'Are you sure you want to delete all app data?\n\nThis action cannot be undone!',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () {
              Navigator.pop(context);
              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(
                  content: Text('Clear data feature coming soon!'),
                ),
              );
            },
            child: Text(
              'Delete',
              style: TextStyle(color: Theme.of(context).colorScheme.error),
            ),
          ),
        ],
      ),
    );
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

  Future<void> _exportData() async {
    setState(() => _exporting = true);

    try {
      await CsvExportService().exportAllData();

      if (!mounted) return;

      // Show success message
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('✅ Data exported successfully!'),
          backgroundColor: Colors.green,
          duration: Duration(seconds: 3),
        ),
      );
    } catch (e) {
      ErrorHandler.logError('ExportData', e);

      if (!mounted) return;

      // Show error message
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
                    const SizedBox(height: 8),
                    _buildExportSection(),
                    const SizedBox(height: 24),
                    _SettingsTile(
                      icon: Icons.language,
                      title: 'Language',
                      subtitle: 'English',
                      onTap: () {
                        HapticFeedback.lightImpact();
                        ScaffoldMessenger.of(context).showSnackBar(
                          const SnackBar(
                            content: Text('Language settings coming soon!'),
                          ),
                        );
                      },
                    ),
                    const SizedBox(height: 8),
                    _SettingsTile(
                      icon: Icons.attach_money,
                      title: 'Currency',
                      subtitle: 'AED - Dirham',
                      onTap: () {
                        HapticFeedback.lightImpact();
                        ScaffoldMessenger.of(context).showSnackBar(
                          const SnackBar(
                            content: Text('Currency settings coming soon!'),
                          ),
                        );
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
                  ],
                ),
                const SizedBox(height: 16),
                _SettingsSectionCard(
                  title: 'Data & Privacy',
                  colors: colors,
                  isDark: isDark,
                  children: [
                    _SettingsTile(
                      icon: Icons.backup_outlined,
                      title: 'Backup Data',
                      subtitle: 'Export your data',
                      onTap: () {
                        HapticFeedback.lightImpact();
                        _showBackupDialog();
                      },
                    ),
                    const SizedBox(height: 8),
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
                                .withOpacity(0.18),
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
                    const SizedBox(height: 8),
                    // _SettingsTile(
                    //   icon: Icons.bug_report_outlined,
                    //   title: 'Notification Diagnostics',
                    //   subtitle: 'View status and pending notifications',
                    //   trailing: ElevatedButton(
                    //     onPressed: _showNotificationDiagnostics,
                    //     child: const Text('View'),
                    //   ),
                    // ),
                    //const SizedBox(height: 8),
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

  Widget _buildExportSection() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.all(16),
          child: Text(
            'Data Management',
            style: Theme.of(
              context,
            ).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w600),
          ),
        ),

        // Export All Data (Quick Export) - FIXED ICON
        Card(
          margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
          child: ListTile(
            leading: Container(
              width: 40,
              height: 40,
              // decoration: BoxDecoration(
              //   color: Theme.of(context).colorScheme.primaryContainer,
              //   borderRadius: BorderRadius.circular(12),
              // ),
              child: Icon(
                Icons.file_download_outlined,
                color: Theme.of(context).colorScheme.primaryContainer,
              ),
            ),
            title: const Text('Export All Data'),
            subtitle: const Text('Quick export - download everything'),
            trailing: _exporting
                ? const SizedBox(
                    width: 24,
                    height: 24,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  )
                : Icon(
                    Icons.arrow_forward_ios,
                    size: 16,
                    color: Theme.of(context).colorScheme.secondary,
                  ),
            onTap: _exporting ? null : _exportData,
          ),
        ),

        // Custom Export (Advanced Options) - FIXED ICON
        Card(
          margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
          child: ListTile(
            leading: Container(
              width: 40,
              height: 40,
              // decoration: BoxDecoration(
              //   color: Theme.of(context).colorScheme.secondaryContainer,
              //   borderRadius: BorderRadius.circular(12),
              // ),
              child: Icon(
                Icons.tune_outlined,
                color: Theme.of(context).colorScheme.primaryContainer,
              ),
            ),
            title: const Text('Custom Export'),
            subtitle: const Text('Choose what to export with date filters'),
            trailing: Icon(
              Icons.arrow_forward_ios,
              size: 16,
              color: Theme.of(context).colorScheme.secondary,
            ),
            onTap: () {
              HapticFeedback.lightImpact();
              ExportDataDialog.show(context);
            },
          ),
        ),

        // Info Card
        Container(
          margin: const EdgeInsets.all(16),
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: Theme.of(context).colorScheme.surfaceContainerHighest,
            borderRadius: BorderRadius.circular(12),
            border: Border.all(
              color: Theme.of(context).colorScheme.outline.withOpacity(0.2),
            ),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Icon(
                    Icons.info_outline,
                    size: 20,
                    color: Theme.of(context).colorScheme.primary,
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Text(
                      'Export Options',
                      style: Theme.of(context).textTheme.titleSmall,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              Text(
                '• Export All: Quick ZIP with all your data\n'
                '• Custom Export: Choose specific data types and date ranges\n'
                '• Files can be opened in Excel, Google Sheets, or any spreadsheet app',
                style: Theme.of(context).textTheme.bodySmall,
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _SettingsSectionCard extends StatelessWidget {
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

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: colors.card,
        borderRadius: BorderRadius.circular(LifeFlowTheme.radius),
        border: Border.all(color: Theme.of(context).dividerColor, width: 1),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(isDark ? 0.12 : 0.03),
            blurRadius: 14,
            offset: const Offset(0, 6),
          ),
        ],
      ),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(title, style: Theme.of(context).textTheme.titleMedium),
            const SizedBox(height: 12),
            ...children,
          ],
        ),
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
                color: accent.withOpacity(0.12),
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
  final ValueChanged<bool> onChanged;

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
              color: accent.withOpacity(0.12),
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
              ? primary.withOpacity(0.14)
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
