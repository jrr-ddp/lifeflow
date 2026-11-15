import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../core/widgets/life_button.dart';
import '../core/widgets/life_dialog.dart';
import '../services/backup_service.dart';

/// Shows what a backup file holds and lets the user Merge it into the
/// current data or Replace everything with it.
class RestorePreviewDialog extends StatelessWidget {
  final BackupData backupData;
  final Function(RestoreMode) onRestore;

  const RestorePreviewDialog({
    super.key,
    required this.backupData,
    required this.onRestore,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final rows = <(IconData, String, int, Color)>[
      (
        Icons.receipt_long_rounded,
        'Transactions',
        backupData.transactions,
        const Color(0xFF22C55E),
      ),
      (
        Icons.payments_rounded,
        'Bills',
        backupData.bills,
        const Color(0xFFF59E0B),
      ),
      (
        Icons.task_alt_rounded,
        'Tasks',
        backupData.tasks,
        const Color(0xFF3B82F6),
      ),
      (
        Icons.build_rounded,
        'Services',
        backupData.services,
        const Color(0xFF8B5CF6),
      ),
      (
        Icons.autorenew_rounded,
        'Recurring',
        backupData.recurring,
        const Color(0xFF14B8A6),
      ),
      (
        Icons.category_rounded,
        'Categories',
        backupData.categories,
        const Color(0xFFEC4899),
      ),
      (
        Icons.inventory_2_rounded,
        'Assets',
        backupData.assets,
        const Color(0xFFA16207),
      ),
      (
        Icons.account_balance_wallet_rounded,
        'Accounts',
        backupData.accounts,
        const Color(0xFF0EA5E9),
      ),
      (
        Icons.swap_horiz_rounded,
        'Transfers',
        backupData.transfers,
        const Color(0xFF6366F1),
      ),
    ].where((r) => r.$3 > 0).toList();

    return LifeDialog(
      icon: Icons.settings_backup_restore_rounded,
      title: 'Restore backup',
      message:
          'Made ${_formatDate(backupData.exportDate)} · '
          'version ${backupData.appVersion}',
      body: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // What's inside, as small count tiles.
          Wrap(
            spacing: 8,
            runSpacing: 8,
            alignment: WrapAlignment.center,
            children: [
              for (final (icon, label, count, color) in rows)
                Container(
                  padding: const EdgeInsets.fromLTRB(8, 6, 10, 6),
                  decoration: BoxDecoration(
                    color: color.withValues(alpha: 0.10),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(icon, size: 16, color: color),
                      const SizedBox(width: 6),
                      Text(
                        '$count',
                        style: TextStyle(
                          color: color,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                      const SizedBox(width: 4),
                      Text(label, style: theme.textTheme.bodySmall),
                    ],
                  ),
                ),
            ],
          ),
          const SizedBox(height: 14),
          const LifeTipBox(
            icon: Icons.merge_rounded,
            text:
                'Merge keeps your current data and adds only what is '
                'missing — nothing is duplicated.',
          ),
          const SizedBox(height: 8),
          LifeTipBox(
            icon: Icons.sync_rounded,
            color: lifeToneColor(context, LifeTone.warning),
            text:
                'Replace all deletes your current data and restores the '
                'backup exactly. If anything goes wrong, your current data '
                'is put back automatically.',
          ),
        ],
      ),
      actions: [
        LifeButton(
          label: 'Merge',
          icon: Icons.merge_rounded,
          onPressed: () => onRestore(RestoreMode.merge),
        ),
        LifeSecondaryButton(
          label: 'Replace all',
          icon: Icons.sync_rounded,
          color: lifeToneColor(context, LifeTone.warning),
          onPressed: () => onRestore(RestoreMode.replace),
        ),
        LifeSecondaryButton(
          label: 'Cancel',
          onPressed: () => Navigator.pop(context),
        ),
      ],
    );
  }

  String _formatDate(String dateStr) {
    try {
      return DateFormat('d MMM y, h:mm a').format(DateTime.parse(dateStr));
    } catch (e) {
      return dateStr;
    }
  }
}
