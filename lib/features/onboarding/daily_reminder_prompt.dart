import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../core/widgets/life_button.dart';
import '../../core/widgets/life_dialog.dart';
import '../../services/notifications/notification_service.dart';

/// Decides whether the daily-reminder prompt should be shown: only once,
/// after the user has logged a few transactions — not during onboarding,
/// since it reads better as an earned suggestion than a first-run step.
class DailyReminderPromptPolicy {
  const DailyReminderPromptPolicy._();

  static bool shouldShow({
    required bool alreadyResolved,
    required int transactionCount,
    int threshold = 3,
  }) => !alreadyResolved && transactionCount >= threshold;
}

/// One-time pop-up asking the user to opt into a daily
/// reminder to log their expenses/income. Shared preference keys are public
/// so the Settings screen can read/write the same enabled-state and time
/// after the prompt has already been resolved.
class DailyReminderPrompt {
  const DailyReminderPrompt._();

  static const resolvedKey = 'daily_reminder_prompt_resolved';
  static const enabledKey = 'daily_reminder_enabled';
  static const hourKey = 'daily_reminder_hour';
  static const minuteKey = 'daily_reminder_minute';
  static const defaultTime = TimeOfDay(hour: 21, minute: 0);

  static Future<void> showIfNeeded(
    BuildContext context, {
    required int transactionCount,
  }) async {
    final prefs = await SharedPreferences.getInstance();
    final alreadyResolved = prefs.getBool(resolvedKey) ?? false;
    if (!DailyReminderPromptPolicy.shouldShow(
      alreadyResolved: alreadyResolved,
      transactionCount: transactionCount,
    )) {
      return;
    }
    if (!context.mounted) return;

    await showDialog<void>(
      context: context,
      barrierDismissible: false,
      builder: (_) => const _DailyReminderSheet(),
    );
  }
}

class _DailyReminderSheet extends StatefulWidget {
  const _DailyReminderSheet();

  @override
  State<_DailyReminderSheet> createState() => _DailyReminderSheetState();
}

class _DailyReminderSheetState extends State<_DailyReminderSheet> {
  TimeOfDay _time = DailyReminderPrompt.defaultTime;

  Future<void> _pickTime() async {
    final picked = await showTimePicker(
      context: context,
      initialTime: _time,
      helpText: 'Select reminder time',
    );
    if (picked != null) setState(() => _time = picked);
  }

  Future<void> _confirm() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(DailyReminderPrompt.enabledKey, true);
    await prefs.setInt(DailyReminderPrompt.hourKey, _time.hour);
    await prefs.setInt(DailyReminderPrompt.minuteKey, _time.minute);
    await prefs.setBool(DailyReminderPrompt.resolvedKey, true);
    await NotificationService.instance.scheduleDailyExpenseReminder(_time);
    if (mounted) Navigator.pop(context);
  }

  Future<void> _skip() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(DailyReminderPrompt.resolvedKey, true);
    if (mounted) Navigator.pop(context);
  }

  @override
  Widget build(BuildContext context) {
    final c = lifeToneColor(context, LifeTone.brand);
    final theme = Theme.of(context);
    return LifeDialog(
      icon: Icons.notifications_active_rounded,
      title: 'A daily reminder?',
      message:
          'One gentle nudge a day to add what you spent — so nothing is '
          'forgotten.',
      body: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Material(
            color: c.withValues(alpha: 0.08),
            borderRadius: BorderRadius.circular(16),
            child: InkWell(
              onTap: _pickTime,
              borderRadius: BorderRadius.circular(16),
              child: Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: 16,
                  vertical: 14,
                ),
                child: Row(
                  children: [
                    Icon(Icons.schedule_rounded, color: c),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Every day at',
                            style: theme.textTheme.bodySmall,
                          ),
                          Text(
                            _time.format(context),
                            style: theme.textTheme.titleMedium?.copyWith(
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                        ],
                      ),
                    ),
                    Text(
                      'Change',
                      style: TextStyle(color: c, fontWeight: FontWeight.w700),
                    ),
                  ],
                ),
              ),
            ),
          ),
          const SizedBox(height: 12),
          const LifeTipBox(
            icon: Icons.settings_rounded,
            text: 'You can change or turn it off anytime in Settings.',
          ),
        ],
      ),
      actions: [
        LifeButton(
          label: 'Yes, remind me',
          icon: Icons.notifications_rounded,
          onPressed: _confirm,
        ),
        LifeSecondaryButton(label: 'Not now', onPressed: _skip),
      ],
    );
  }
}
