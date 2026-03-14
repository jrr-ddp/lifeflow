import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:lifeflow/services/csv_export_service.dart';
import 'package:lifeflow/app/theme/lifeflow_theme.dart';

/// Professional Export Dialog
/// Allows users to select what to export and apply date filters
class ExportDataDialog extends StatefulWidget {
  const ExportDataDialog({super.key});

  @override
  State<ExportDataDialog> createState() => _ExportDataDialogState();

  /// Show the dialog
  static Future<void> show(BuildContext context) async {
    await showDialog(
      context: context,
      builder: (context) => const ExportDataDialog(),
    );
  }
}

class _ExportDataDialogState extends State<ExportDataDialog> {
  final Set<ExportDataType> _selectedTypes = {
    ExportDataType.transactions,
    ExportDataType.bills,
    ExportDataType.tasks,
    ExportDataType.services,
  };

  DateFilterType _dateFilter = DateFilterType.allTime;
  DateTime? _startDate;
  DateTime? _endDate;
  bool _exporting = false;

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return AlertDialog(
      title: const Text('Export Data'),
      content: SizedBox(
        width: double.maxFinite,
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Info text
              Text(
                'Select data to export',
                style: Theme.of(context).textTheme.bodySmall,
              ),
              const SizedBox(height: 16),

              // Data type checkboxes
              _buildCheckbox(
                'Transactions',
                Icons.monetization_on_outlined,
                ExportDataType.transactions,
              ),
              _buildCheckbox(
                'Bills',
                Icons.receipt_long_outlined,
                ExportDataType.bills,
              ),
              _buildCheckbox(
                'Tasks',
                Icons.task_outlined,
                ExportDataType.tasks,
              ),
              _buildCheckbox(
                'Services',
                Icons.build_outlined,
                ExportDataType.services,
              ),

              const SizedBox(height: 24),
              const Divider(),
              const SizedBox(height: 16),

              // Date filter section
              Text(
                'Date Filter',
                style: Theme.of(context).textTheme.titleSmall,
              ),
              const SizedBox(height: 12),

              _buildDateFilterOption(
                'All Time',
                'Export all data',
                DateFilterType.allTime,
              ),
              _buildDateFilterOption(
                'This Month',
                _getMonthYearLabel(),
                DateFilterType.thisMonth,
              ),
              _buildDateFilterOption(
                'This Year',
                DateTime.now().year.toString(),
                DateFilterType.thisYear,
              ),
              _buildDateFilterOption(
                'Custom Range',
                _getCustomRangeLabel(),
                DateFilterType.customRange,
              ),

              // Custom date pickers (shown when custom range selected)
              if (_dateFilter == DateFilterType.customRange) ...[
                const SizedBox(height: 12),
                _buildCustomDatePickers(),
              ],
            ],
          ),
        ),
      ),
      actions: [
        TextButton(
          onPressed: _exporting ? null : () => Navigator.pop(context),
          child: const Text('Cancel'),
        ),
        FilledButton.icon(
          onPressed: _exporting || _selectedTypes.isEmpty ? null : _export,
          icon: _exporting
              ? const SizedBox(
                  width: 16,
                  height: 16,
                  child: CircularProgressIndicator(strokeWidth: 2),
                )
              : const Icon(Icons.download, size: 18),
          label: Text(_exporting ? 'Exporting...' : 'Export'),
        ),
      ],
    );
  }

  Widget _buildCheckbox(String label, IconData icon, ExportDataType type) {
    final isSelected = _selectedTypes.contains(type);
    final primaryColor = Theme.of(context).colorScheme.primary;

    return InkWell(
      onTap: () {
        HapticFeedback.lightImpact();
        setState(() {
          if (isSelected) {
            _selectedTypes.remove(type);
          } else {
            _selectedTypes.add(type);
          }
        });
      },
      borderRadius: BorderRadius.circular(8),
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 8, horizontal: 4),
        child: Row(
          children: [
            Checkbox(
              value: isSelected,
              onChanged: (value) {
                HapticFeedback.lightImpact();
                setState(() {
                  if (value == true) {
                    _selectedTypes.add(type);
                  } else {
                    _selectedTypes.remove(type);
                  }
                });
              },
            ),
            Icon(icon, size: 20, color: primaryColor),
            const SizedBox(width: 8),
            Text(label, style: Theme.of(context).textTheme.bodyMedium),
          ],
        ),
      ),
    );
  }

  Widget _buildDateFilterOption(
    String label,
    String subtitle,
    DateFilterType type,
  ) {
    final isSelected = _dateFilter == type;

    return InkWell(
      onTap: () {
        HapticFeedback.lightImpact();
        setState(() => _dateFilter = type);
      },
      borderRadius: BorderRadius.circular(8),
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 8, horizontal: 4),
        child: Row(
          children: [
            Radio<DateFilterType>(
              value: type,
              groupValue: _dateFilter,
              onChanged: (value) {
                HapticFeedback.lightImpact();
                setState(() => _dateFilter = value!);
              },
            ),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(label, style: Theme.of(context).textTheme.bodyMedium),
                  Text(
                    subtitle,
                    style: Theme.of(context).textTheme.bodySmall?.copyWith(
                      color: Theme.of(
                        context,
                      ).textTheme.bodySmall?.color?.withOpacity(0.7),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildCustomDatePickers() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Expanded(
              child: OutlinedButton.icon(
                onPressed: () async {
                  final date = await showDatePicker(
                    context: context,
                    initialDate: _startDate ?? DateTime.now(),
                    firstDate: DateTime(2020),
                    lastDate: DateTime.now(),
                  );
                  if (date != null) {
                    setState(() => _startDate = date);
                  }
                },
                icon: const Icon(Icons.calendar_today, size: 16),
                label: Text(
                  _startDate != null ? _formatDate(_startDate!) : 'Start Date',
                  style: const TextStyle(fontSize: 12),
                ),
              ),
            ),
            const SizedBox(width: 8),
            Expanded(
              child: OutlinedButton.icon(
                onPressed: () async {
                  final date = await showDatePicker(
                    context: context,
                    initialDate: _endDate ?? DateTime.now(),
                    firstDate: _startDate ?? DateTime(2020),
                    lastDate: DateTime.now(),
                  );
                  if (date != null) {
                    setState(() => _endDate = date);
                  }
                },
                icon: const Icon(Icons.calendar_today, size: 16),
                label: Text(
                  _endDate != null ? _formatDate(_endDate!) : 'End Date',
                  style: const TextStyle(fontSize: 12),
                ),
              ),
            ),
          ],
        ),
      ],
    );
  }

  String _getMonthYearLabel() {
    final now = DateTime.now();
    const months = [
      'Jan',
      'Feb',
      'Mar',
      'Apr',
      'May',
      'Jun',
      'Jul',
      'Aug',
      'Sep',
      'Oct',
      'Nov',
      'Dec',
    ];
    return '${months[now.month - 1]} ${now.year}';
  }

  String _getCustomRangeLabel() {
    if (_startDate != null && _endDate != null) {
      return '${_formatDate(_startDate!)} - ${_formatDate(_endDate!)}';
    }
    return 'Select date range';
  }

  String _formatDate(DateTime date) {
    const months = [
      'Jan',
      'Feb',
      'Mar',
      'Apr',
      'May',
      'Jun',
      'Jul',
      'Aug',
      'Sep',
      'Oct',
      'Nov',
      'Dec',
    ];
    return '${months[date.month - 1]} ${date.day}, ${date.year}';
  }

  Future<void> _export() async {
    if (_selectedTypes.isEmpty) return;

    // Validate custom range
    if (_dateFilter == DateFilterType.customRange) {
      if (_startDate == null || _endDate == null) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Please select both start and end dates'),
            backgroundColor: Colors.orange,
          ),
        );
        return;
      }
      if (_endDate!.isBefore(_startDate!)) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('End date must be after start date'),
            backgroundColor: Colors.orange,
          ),
        );
        return;
      }
    }

    setState(() => _exporting = true);

    try {
      final config = ExportConfig(
        dataTypes: _selectedTypes,
        dateFilter: _dateFilter,
        startDate: _startDate,
        endDate: _endDate,
      );

      await CsvExportService().exportData(config);

      if (!mounted) return;

      Navigator.pop(context);

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('✅ Data exported successfully!'),
          backgroundColor: Colors.green,
          duration: Duration(seconds: 3),
        ),
      );
    } catch (e) {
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
}
