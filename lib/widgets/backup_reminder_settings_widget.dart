import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:lifeflow/services/backup_reminder_service.dart';

/// Widget to add to Settings screen for backup reminder settings
///
/// Add this in your Settings screen under the Data Management section
class BackupReminderSettingsWidget extends StatefulWidget {
  const BackupReminderSettingsWidget({super.key});

  @override
  State<BackupReminderSettingsWidget> createState() =>
      _BackupReminderSettingsWidgetState();
}

class _BackupReminderSettingsWidgetState
    extends State<BackupReminderSettingsWidget> {
  bool _reminderEnabled = true;
  int _frequencyDays = 7;
  String _statusMessage = 'Loading...';
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _loadSettings();
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    // Reload when returning to this screen
    _loadSettings();
  }

  Future<void> _loadSettings() async {
    final settings = await BackupReminderService.instance.getSettings();

    if (!mounted) return;

    setState(() {
      _reminderEnabled = settings.enabled;
      _frequencyDays = settings.frequencyDays;
      _statusMessage = _getStatusMessage(settings);
      _loading = false;
    });
  }

  String _getStatusMessage(BackupReminderSettings settings) {
    if (settings.lastBackupDate == null) {
      return 'No backup created yet';
    }

    final days = settings.daysSinceLastBackup ?? 0;

    if (days == 0) {
      return 'Last backup: Today ✅';
    } else if (days == 1) {
      return 'Last backup: Yesterday';
    } else if (days < settings.frequencyDays) {
      return 'Last backup: $days days ago';
    } else {
      return 'Last backup: $days days ago ⚠️ Backup recommended';
    }
  }

  Future<void> _toggleReminder(bool value) async {
    HapticFeedback.lightImpact();
    setState(() => _reminderEnabled = value);
    await BackupReminderService.instance.setReminderEnabled(value);

    if (!mounted) return;

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          value ? '✅ Backup reminders enabled' : '🔕 Backup reminders disabled',
        ),
        duration: const Duration(seconds: 2),
      ),
    );
  }

  Future<void> _changeFrequency() async {
    HapticFeedback.lightImpact();

    final isDark = Theme.of(context).brightness == Brightness.dark;

    final newFrequency = await showDialog<int>(
      context: context,
      builder: (context) => AlertDialog(
        backgroundColor: isDark ? Colors.grey[900] : Colors.white,
        surfaceTintColor: Colors.transparent,
        title: Text(
          'Reminder Frequency',
          style: TextStyle(
            fontSize: 20,
            fontWeight: FontWeight.w600,
            color: isDark ? Colors.white : Colors.black87,
          ),
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            // _FrequencyOption(
            //   label: 'EveryDay (Only for testing)',
            //   subtitle: 'Remind me every day',
            //   days: 0,
            //   selected: _frequencyDays == 0,
            //   onTap: () => Navigator.pop(context, 0),
            // ),
            _FrequencyOption(
              label: 'Weekly',
              subtitle: 'Remind me every 7 days',
              days: 7,
              selected: _frequencyDays == 7,
              onTap: () => Navigator.pop(context, 7),
            ),
            const SizedBox(height: 8),
            _FrequencyOption(
              label: 'Bi-weekly',
              subtitle: 'Remind me every 14 days',
              days: 14,
              selected: _frequencyDays == 14,
              onTap: () => Navigator.pop(context, 14),
            ),
            const SizedBox(height: 8),
            _FrequencyOption(
              label: 'Monthly',
              subtitle: 'Remind me every 30 days',
              days: 30,
              selected: _frequencyDays == 30,
              onTap: () => Navigator.pop(context, 30),
            ),
          ],
        ),
      ),
    );

    if (newFrequency != null && newFrequency != _frequencyDays) {
      setState(() => _frequencyDays = newFrequency);
      await BackupReminderService.instance.setReminderFrequency(newFrequency);

      // Reload status
      await _loadSettings();

      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            '✅ Reminder frequency set to ${_getFrequencyLabel(newFrequency)}',
          ),
          duration: const Duration(seconds: 2),
        ),
      );
    }
  }

  String _getFrequencyLabel(int days) {
    switch (days) {
      case 7:
        return 'Weekly';
      case 14:
        return 'Bi-weekly';
      case 30:
        return 'Monthly';
      default:
        return '$days days';
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_loading) {
      return const SizedBox(
        height: 60,
        child: Center(child: CircularProgressIndicator()),
      );
    }

    return Column(
      children: [
        // Backup Status Card
        Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: Theme.of(
              context,
            ).colorScheme.primaryContainer.withValues(alpha: 0.3),
            borderRadius: BorderRadius.circular(12),
            border: Border.all(
              color: Theme.of(context).colorScheme.primary.withValues(alpha: 0.3),
            ),
          ),
          child: Row(
            children: [
              Icon(
                Icons.info_outline,
                color: Theme.of(context).colorScheme.primary,
                size: 20,
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Text(
                  _statusMessage,
                  style: TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w500,
                    color: Theme.of(context).colorScheme.onSurface,
                  ),
                ),
              ),
            ],
          ),
        ),

        const SizedBox(height: 12),

        // Enable/Disable Reminders
        _SettingsSwitchTile(
          icon: Icons.notifications_active,
          title: 'Backup Reminders',
          subtitle: _reminderEnabled
              ? 'Enabled - You\'ll be reminded to backup'
              : 'Disabled - No reminders',
          value: _reminderEnabled,
          onChanged: _toggleReminder,
        ),

        if (_reminderEnabled) ...[
          const SizedBox(height: 8),

          // Frequency Setting
          _SettingsTile(
            icon: Icons.schedule,
            title: 'Reminder Frequency',
            subtitle: _getFrequencyLabel(_frequencyDays),
            onTap: _changeFrequency,
          ),
        ],
      ],
    );
  }
}

// ══════════════════════════════════════════════════════════════════════════
// HELPER WIDGETS
// ══════════════════════════════════════════════════════════════════════════

class _FrequencyOption extends StatelessWidget {
  final String label;
  final String subtitle;
  final int days;
  final bool selected;
  final VoidCallback onTap;

  const _FrequencyOption({
    required this.label,
    required this.subtitle,
    required this.days,
    required this.selected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final primaryColor = Theme.of(context).colorScheme.primary;

    final backgroundColor = selected
        ? primaryColor.withValues(alpha: isDark ? 0.2 : 0.1)
        : (isDark ? Colors.grey[850] : Colors.grey[50]);

    final borderColor = selected
        ? primaryColor
        : (isDark ? Colors.grey[700]! : Colors.grey[300]!);

    final textColor = selected
        ? primaryColor
        : (isDark ? Colors.white : Colors.black87);

    final subtitleColor = isDark ? Colors.grey[400] : Colors.grey[600];

    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(12),
      child: Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: backgroundColor,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: borderColor, width: selected ? 2 : 1),
        ),
        child: Row(
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    label,
                    style: TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.w600,
                      color: textColor,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    subtitle,
                    style: TextStyle(fontSize: 13, color: subtitleColor),
                  ),
                ],
              ),
            ),
            if (selected)
              Icon(Icons.check_circle, color: primaryColor, size: 24),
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

class _SettingsTile extends StatelessWidget {
  final IconData icon;
  final String title;
  final String subtitle;
  final VoidCallback? onTap;

  const _SettingsTile({
    required this.icon,
    required this.title,
    required this.subtitle,
    this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final accent = Theme.of(context).colorScheme.primary;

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
                  Text(title, style: Theme.of(context).textTheme.labelLarge),
                  const SizedBox(height: 2),
                  Text(subtitle, style: Theme.of(context).textTheme.bodySmall),
                ],
              ),
            ),
            Icon(
              Icons.arrow_forward_ios,
              size: 16,
              color: Theme.of(context).textTheme.bodySmall?.color,
            ),
          ],
        ),
      ),
    );
  }
}
