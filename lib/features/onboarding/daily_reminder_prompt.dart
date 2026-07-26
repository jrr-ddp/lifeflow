import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../services/notifications/notification_service.dart';

/// Decides whether the daily-reminder prompt should be shown: only once,
/// after the user has logged a few transactions — not during onboarding,
/// since the "helped X% of users" framing reads as an earned suggestion
/// rather than a first-run setup step.
class DailyReminderPromptPolicy {
  const DailyReminderPromptPolicy._();

  static bool shouldShow({
    required bool alreadyResolved,
    required int transactionCount,
    int threshold = 3,
  }) => !alreadyResolved && transactionCount >= threshold;
}

/// One-time bottom-sheet prompt asking the user to opt into a daily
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

    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      isDismissible: false,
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
    final primary = Theme.of(context).colorScheme.primary;
    final timeLabel = _time.format(context);

    return Container(
      decoration: BoxDecoration(
        color: Theme.of(context).scaffoldBackgroundColor,
        borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
      ),
      padding: EdgeInsets.fromLTRB(
        24,
        20,
        24,
        24 + MediaQuery.of(context).viewInsets.bottom,
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Center(
            child: Container(
              width: 40,
              height: 4,
              decoration: BoxDecoration(
                color: Theme.of(context).dividerColor,
                borderRadius: BorderRadius.circular(2),
              ),
            ),
          ),
          const SizedBox(height: 20),

          Row(
            children: [
              Container(
                width: 52,
                height: 52,
                decoration: BoxDecoration(
                  color: primary.withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(16),
                ),
                child: Icon(
                  Icons.notifications_active_outlined,
                  color: primary,
                  size: 28,
                ),
              ),
              const SizedBox(width: 16),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Set a reminder?',
                      style: Theme.of(context).textTheme.titleLarge?.copyWith(
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      'Daily reminder — Time to add your expenses!',
                      style: Theme.of(context).textTheme.bodySmall,
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 20),

          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: primary.withValues(alpha: 0.08),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Icon(
                  Icons.groups_outlined,
                  size: 18,
                  color: primary.withValues(alpha: 0.85),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(
                    'Daily reminders helped 46% of our users avoid '
                    'forgetting to add their expenses.',
                    style: Theme.of(
                      context,
                    ).textTheme.bodySmall?.copyWith(height: 1.3),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 20),

          InkWell(
            onTap: _pickTime,
            borderRadius: BorderRadius.circular(12),
            child: Container(
              width: double.infinity,
              padding: const EdgeInsets.symmetric(
                vertical: 14,
                horizontal: 16,
              ),
              decoration: BoxDecoration(
                border: Border.all(color: Theme.of(context).dividerColor),
                borderRadius: BorderRadius.circular(12),
              ),
              child: Row(
                children: [
                  Icon(Icons.access_time, size: 18, color: primary),
                  const SizedBox(width: 10),
                  Text(
                    'Daily at $timeLabel',
                    style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  const Spacer(),
                  const Icon(Icons.edit_outlined, size: 16),
                ],
              ),
            ),
          ),
          const SizedBox(height: 24),

          SizedBox(
            width: double.infinity,
            child: FilledButton(
              onPressed: _confirm,
              style: FilledButton.styleFrom(
                padding: const EdgeInsets.symmetric(vertical: 14),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
              ),
              child: const Text('Yes, remind me'),
            ),
          ),
          const SizedBox(height: 10),
          SizedBox(
            width: double.infinity,
            child: TextButton(
              onPressed: _skip,
              child: const Text('Skip for now'),
            ),
          ),
        ],
      ),
    );
  }
}
