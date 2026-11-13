import 'package:flutter/material.dart';
import '../services/backup_service.dart';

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
    return AlertDialog(
      title: const Row(
        children: [
          Icon(Icons.backup, color: Colors.blue),
          SizedBox(width: 12),
          Text('Restore Backup'),
        ],
      ),
      content: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Backup Info
            _InfoRow(
              icon: Icons.calendar_today,
              label: 'Backup Date',
              value: _formatDate(backupData.exportDate),
            ),
            const SizedBox(height: 8),
            _InfoRow(
              icon: Icons.info_outline,
              label: 'App Version',
              value: backupData.appVersion,
            ),
            const Divider(height: 24),

            // Data Summary
            const Text(
              'Backup Contains:',
              style: TextStyle(fontWeight: FontWeight.bold, fontSize: 14),
            ),
            const SizedBox(height: 12),

            if (backupData.transactions > 0)
              _DataRow(
                icon: Icons.receipt_long,
                label: 'Transactions',
                count: backupData.transactions,
                color: Colors.green,
              ),
            if (backupData.bills > 0)
              _DataRow(
                icon: Icons.payment,
                label: 'Bills',
                count: backupData.bills,
                color: Colors.orange,
              ),
            if (backupData.tasks > 0)
              _DataRow(
                icon: Icons.task_alt,
                label: 'Tasks',
                count: backupData.tasks,
                color: Colors.blue,
              ),
            if (backupData.services > 0)
              _DataRow(
                icon: Icons.build,
                label: 'Services',
                count: backupData.services,
                color: Colors.purple,
              ),
            if (backupData.recurring > 0)
              _DataRow(
                icon: Icons.repeat,
                label: 'Recurring',
                count: backupData.recurring,
                color: Colors.teal,
              ),
            if (backupData.categories > 0)
              _DataRow(
                icon: Icons.category,
                label: 'Categories',
                count: backupData.categories,
                color: Colors.pink,
              ),
            if (backupData.assets > 0)
              _DataRow(
                icon: Icons.inventory,
                label: 'Assets',
                count: backupData.assets,
                color: Colors.brown,
              ),

            const Divider(height: 24),

            // Warning
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: Colors.orange.withValues(alpha: 0.1),
                borderRadius: BorderRadius.circular(8),
                border: Border.all(color: Colors.orange.withValues(alpha: 0.3)),
              ),
              child: const Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Icon(Icons.info_outline, color: Colors.orange, size: 20),
                  SizedBox(width: 8),
                  Expanded(
                    child: Text.rich(
                      TextSpan(
                        style: TextStyle(fontSize: 12),
                        children: [
                          TextSpan(
                            text: 'Merge',
                            style: TextStyle(fontWeight: FontWeight.w700),
                          ),
                          TextSpan(
                            text:
                                ' keeps your current data and adds only what '
                                'is missing. Items you already have are '
                                'skipped, so nothing is duplicated.\n\n',
                          ),
                          TextSpan(
                            text: 'Replace All',
                            style: TextStyle(fontWeight: FontWeight.w700),
                          ),
                          TextSpan(
                            text:
                                ' deletes your current data and restores the '
                                'backup exactly. If anything goes wrong, your '
                                'current data is put back automatically.',
                          ),
                        ],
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
        // Cancel Button
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: const Text('Cancel'),
        ),

        // Merge Button
        OutlinedButton.icon(
          onPressed: () => onRestore(RestoreMode.merge),
          icon: const Icon(Icons.merge, size: 18),
          label: const Text('Merge'),
          style: OutlinedButton.styleFrom(foregroundColor: Colors.blue),
        ),

        // Replace All Button
        FilledButton.icon(
          onPressed: () => onRestore(RestoreMode.replace),
          icon: const Icon(Icons.sync, size: 18),
          label: const Text('Replace All'),
          style: FilledButton.styleFrom(backgroundColor: Colors.orange),
        ),
      ],
      actionsPadding: const EdgeInsets.fromLTRB(24, 0, 24, 16),
    );
  }

  String _formatDate(String dateStr) {
    try {
      final date = DateTime.parse(dateStr);
      return '${date.day}/${date.month}/${date.year} ${date.hour.toString().padLeft(2, '0')}:${date.minute.toString().padLeft(2, '0')}';
    } catch (e) {
      return dateStr;
    }
  }
}

class _InfoRow extends StatelessWidget {
  final IconData icon;
  final String label;
  final String value;

  const _InfoRow({
    required this.icon,
    required this.label,
    required this.value,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Icon(icon, size: 16, color: Colors.grey),
        const SizedBox(width: 8),
        Text(
          '$label: ',
          style: const TextStyle(fontWeight: FontWeight.w500, fontSize: 13),
        ),
        Expanded(
          child: Text(
            value,
            style: const TextStyle(fontSize: 13),
            overflow: TextOverflow.ellipsis,
          ),
        ),
      ],
    );
  }
}

class _DataRow extends StatelessWidget {
  final IconData icon;
  final String label;
  final int count;
  final Color color;

  const _DataRow({
    required this.icon,
    required this.label,
    required this.count,
    required this.color,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Row(
        children: [
          Container(
            width: 32,
            height: 32,
            decoration: BoxDecoration(
              color: color.withValues(alpha: 0.1),
              borderRadius: BorderRadius.circular(8),
            ),
            child: Icon(icon, size: 16, color: color),
          ),
          const SizedBox(width: 12),
          Expanded(child: Text(label, style: const TextStyle(fontSize: 13))),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
            decoration: BoxDecoration(
              color: color.withValues(alpha: 0.1),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Text(
              count.toString(),
              style: TextStyle(
                color: color,
                fontWeight: FontWeight.bold,
                fontSize: 12,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
