import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lifeflow/app/theme/theme_provider.dart';
import 'package:lifeflow/features/recurring/recurring_screen.dart';
import 'package:url_launcher/url_launcher.dart';
import '../../data/repositories/auth_repository.dart';
import '../../services/security/secure_storage_service.dart';
import '../../services/security/biometric_service.dart';
import '../../app/app.dart';
import '../auth/login_screen.dart';
import '../auth/pin_setup_screen.dart';
import 'package:package_info_plus/package_info_plus.dart';
import '../../services/notifications/notification_service.dart';
import '../categories/categories_screen.dart';
import 'help_screen.dart';
import 'about_screen.dart';
import 'privacy_policy_screen.dart';
import 'terms_of_service_screen.dart';

// Rest of your settings_screen.dart stays the same

class SettingsScreen extends ConsumerStatefulWidget {
  const SettingsScreen({super.key});

  @override
  ConsumerState<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends ConsumerState<SettingsScreen> {
  String _appVersion = '';
  bool _biometricEnabled = false;
  final _storage = SecureStorageService.instance;
  final _biometric = BiometricService.instance;

  @override
  void initState() {
    super.initState();
    _loadAppVersion();
    _loadBiometricStatus();
  }

  Future<void> _loadAppVersion() async {
    try {
      final packageInfo = await PackageInfo.fromPlatform();
      setState(() {
        _appVersion = '${packageInfo.version} (${packageInfo.buildNumber})';
      });
    } catch (e) {
      setState(() {
        _appVersion = '1.0.0';
      });
    }
  }

  Future<void> _loadBiometricStatus() async {
    final enabled = await _storage.isBiometricEnabled();
    setState(() {
      _biometricEnabled = enabled;
    });
  }

  Future<void> _changePin() async {
    // First verify current PIN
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

    // Now setup new PIN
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
      // Check if biometric is available
      final available = await _biometric.canCheckBiometrics();
      if (!available) {
        _showError('Biometric authentication not available');
        return;
      }

      // Authenticate to enable
      final result = await _biometric.authenticate();
      if (result == BiometricAuthResult.success) {
        await _storage.setBiometricEnabled(true);
        setState(() {
          _biometricEnabled = true;
        });
        if (mounted) {
          ScaffoldMessenger.of(
            context,
          ).showSnackBar(const SnackBar(content: Text('Biometric enabled')));
        }
      } else {
        _showError('Authentication failed');
      }
    } else {
      await _storage.setBiometricEnabled(false);
      setState(() {
        _biometricEnabled = false;
      });
      if (mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(const SnackBar(content: Text('Biometric disabled')));
      }
    }
  }

  void _showError(String message) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(message), backgroundColor: Colors.red),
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

  // Add this method
  void _showThemeDialog() {
    final currentTheme = ref.read(themeProvider);

    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Choose Theme'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            RadioListTile<ThemeMode>(
              title: const Text('Light'),
              subtitle: const Text('Always use light theme'),
              value: ThemeMode.light,
              groupValue: currentTheme,
              onChanged: (value) {
                if (value != null) {
                  ref.read(themeProvider.notifier).setTheme(value);
                  Navigator.pop(context);
                }
              },
            ),
            RadioListTile<ThemeMode>(
              title: const Text('Dark'),
              subtitle: const Text('Always use dark theme'),
              value: ThemeMode.dark,
              groupValue: currentTheme,
              onChanged: (value) {
                if (value != null) {
                  ref.read(themeProvider.notifier).setTheme(value);
                  Navigator.pop(context);
                }
              },
            ),
            RadioListTile<ThemeMode>(
              title: const Text('System'),
              subtitle: const Text('Follow device settings'),
              value: ThemeMode.system,
              groupValue: currentTheme,
              onChanged: (value) {
                if (value != null) {
                  ref.read(themeProvider.notifier).setTheme(value);
                  Navigator.pop(context);
                }
              },
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _testNotification() async {
    try {
      await NotificationService.instance.showTestNotification();

      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
            '✅ Test notification sent! Check your notification tray.',
          ),
          backgroundColor: Colors.green,
          duration: Duration(seconds: 2),
        ),
      );
    } catch (e) {
      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('❌ Failed: $e'), backgroundColor: Colors.red),
      );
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
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Error: $e'), backgroundColor: Colors.red),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Settings')),
      body: ListView(
        children: [
          // App Section
          _buildSectionHeader('App Settings'),
          _buildListTile(
            icon: Icons.palette_outlined,
            title: 'Theme',
            subtitle: _getThemeLabel(ref.watch(themeProvider)),
            onTap: () => _showThemeDialog(),
          ),
          // Manage Categories
          _buildListTile(
            icon: Icons.category,
            title: 'Manage Categories',
            subtitle: 'Add and edit custom categories',
            onTap: () {
              Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (context) => const CategoriesScreen(),
                ),
              );
            },
          ),
          _buildListTile(
            icon: Icons.language,
            title: 'Language',
            subtitle: 'English',
            onTap: () {
              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(content: Text('Language settings coming soon!')),
              );
            },
          ),
          _buildListTile(
            icon: Icons.attach_money,
            title: 'Currency',
            subtitle: 'AED - Dirham',
            onTap: () {
              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(content: Text('Currency settings coming soon!')),
              );
            },
          ),

          const Divider(height: 32),

          // Security Section
          _buildSectionHeader('Security'),
          _buildListTile(
            icon: Icons.pin,
            title: 'Change PIN',
            subtitle: 'Update your security PIN',
            onTap: _changePin,
          ),
          _buildListTile(
            icon: Icons.fingerprint,
            title: 'Biometric Authentication',
            subtitle: _biometricEnabled ? 'Enabled' : 'Disabled',
            trailing: Switch(
              value: _biometricEnabled,
              onChanged: _toggleBiometric,
            ),
          ),

          const Divider(height: 32),

          // Data Section
          _buildSectionHeader('Data & Privacy'),
          _buildListTile(
            icon: Icons.repeat,
            title: 'Recurring Transactions',
            subtitle: 'Manage automatic transactions',
            onTap: () {
              Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (context) => const RecurringScreen(),
                ),
              );
            },
          ),
          _buildListTile(
            icon: Icons.backup_outlined,
            title: 'Backup Data',
            subtitle: 'Export your data',
            onTap: () {
              _showBackupDialog();
            },
          ),
          _buildListTile(
            icon: Icons.cloud_upload_outlined,
            title: 'Cloud Sync',
            subtitle: 'Coming in Phase 2',
            trailing: Chip(
              label: const Text('Pro', style: TextStyle(fontSize: 11)),
              backgroundColor: Colors.orange.withOpacity(0.2),
              padding: EdgeInsets.zero,
            ),
            onTap: () {
              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(
                  content: Text('Cloud sync will be available in Phase 2!'),
                ),
              );
            },
          ),
          _buildListTile(
            icon: Icons.delete_outline,
            title: 'Clear All Data',
            subtitle: 'Delete all app data',
            textColor: Colors.red,
            onTap: () {
              _showClearDataDialog();
            },
          ),

          const Divider(height: 32),

          // Notifications Section
          _buildSectionHeader('Notifications'),

          Card(
            margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
            color: Colors.blue.withOpacity(0.1),
            child: ListTile(
              leading: const Icon(
                Icons.notifications_active,
                color: Colors.blue,
              ),
              title: const Text(
                'Test Notifications',
                style: TextStyle(fontWeight: FontWeight.bold),
              ),
              subtitle: const Text('Send a test notification now'),
              trailing: ElevatedButton(
                onPressed: _testNotification,
                child: const Text('Test'),
              ),
            ),
          ),
          // Card(
          //   margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
          //   color: Colors.orange.withOpacity(0.1),
          //   child: ListTile(
          //     leading: const Icon(Icons.bug_report, color: Colors.orange),
          //     title: const Text(
          //       'Notification Diagnostics',
          //       style: TextStyle(fontWeight: FontWeight.bold),
          //     ),
          //     subtitle: const Text('View notification status and pending'),
          //     trailing: ElevatedButton(
          //       onPressed: _showNotificationDiagnostics,
          //       child: const Text('View'),
          //     ),
          //   ),
          // ),
          const SizedBox(height: 8),

          _buildListTile(
            icon: Icons.notifications_outlined,
            title: 'Bill Reminders',
            subtitle: 'Get notified about upcoming bills',
            trailing: Switch(
              value: true,
              onChanged: (value) {
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(
                    content: Text('Notification settings coming soon!'),
                  ),
                );
              },
            ),
          ),
          _buildListTile(
            icon: Icons.task_outlined,
            title: 'Task Reminders',
            subtitle: 'Get notified about due tasks',
            trailing: Switch(
              value: true,
              onChanged: (value) {
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(
                    content: Text('Notification settings coming soon!'),
                  ),
                );
              },
            ),
          ),
          _buildListTile(
            icon: Icons.build_outlined,
            title: 'Service Reminders',
            subtitle: 'Get notified about service due dates',
            trailing: Switch(
              value: true,
              onChanged: (value) {
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(
                    content: Text('Notification settings coming soon!'),
                  ),
                );
              },
            ),
          ),

          const Divider(height: 32),

          // About Section
          _buildSectionHeader('About'),
          _buildListTile(
            icon: Icons.info_outline,
            title: 'About LifeFlow',
            subtitle: 'Version, credits, and information',
            onTap: () {
              Navigator.push(
                context,
                MaterialPageRoute(builder: (context) => const AboutScreen()),
              );
            },
          ),

          _buildListTile(
            icon: Icons.policy,
            title: 'Privacy Policy',
            subtitle: 'How we handle your data',
            onTap: () {
              Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (context) => const PrivacyPolicyScreen(),
                ),
              );
            },
          ),

          _buildListTile(
            icon: Icons.description,
            title: 'Terms of Service',
            subtitle: 'Terms and conditions',
            onTap: () {
              Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (context) => const TermsOfServiceScreen(),
                ),
              );
            },
          ),
          _buildListTile(
            icon: Icons.help_outline,
            title: 'Help & Support',
            subtitle: 'User guide and tutorials',
            onTap: () {
              Navigator.push(
                context,
                MaterialPageRoute(builder: (context) => const HelpScreen()),
              );
            },
          ),
          const Divider(height: 32),

          // Logout
          Padding(
            padding: const EdgeInsets.all(16),
            child: OutlinedButton.icon(
              onPressed: _logout,
              icon: const Icon(Icons.logout, color: Colors.red),
              label: const Text('Logout', style: TextStyle(color: Colors.red)),
              style: OutlinedButton.styleFrom(
                side: const BorderSide(color: Colors.red),
                padding: const EdgeInsets.symmetric(vertical: 16),
              ),
            ),
          ),

          const SizedBox(height: 32),
        ],
      ),
    );
  }

  Widget _buildSectionHeader(String title) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
      child: Text(
        title,
        style: TextStyle(
          fontSize: 14,
          fontWeight: FontWeight.bold,
          color: Theme.of(context).colorScheme.primary,
        ),
      ),
    );
  }

  Widget _buildListTile({
    required IconData icon,
    required String title,
    String? subtitle,
    Widget? trailing,
    VoidCallback? onTap,
    Color? textColor,
  }) {
    return ListTile(
      leading: Icon(icon, color: textColor),
      title: Text(title, style: TextStyle(color: textColor)),
      subtitle: subtitle != null ? Text(subtitle) : null,
      trailing:
          trailing ?? (onTap != null ? const Icon(Icons.chevron_right) : null),
      onTap: onTap,
    );
  }

  void _showBackupDialog() {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Backup Data'),
        content: const Text(
          'Export your data as a backup file.\n\n'
          'This feature will be available soon!',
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
          'Are you sure you want to delete all app data?\n\n'
          'This action cannot be undone!',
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
            child: const Text('Delete', style: TextStyle(color: Colors.red)),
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
}

// PIN Input Dialog Widget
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
