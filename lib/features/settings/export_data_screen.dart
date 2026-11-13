import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:intl/intl.dart';
import 'package:lifeflow/app/theme/lifeflow_theme.dart';
import 'package:lifeflow/services/csv_export_service.dart';

import '../../core/utils/error_handler.dart';
import '../../core/widgets/form_section.dart';
import '../../core/widgets/motion.dart';
import '../../data/repositories/bill_repository.dart';
import '../../data/repositories/service_repository.dart';
import '../../data/repositories/task_repository.dart';
import '../../data/repositories/transaction_repository.dart';
import '../accounts/widgets/account_card.dart';

/// Dates of every record of each type, used to count what an export
/// will contain. Loaded once when the screen opens.
typedef ExportDates = Map<ExportDataType, List<DateTime>>;

class _TypeStyle {
  final String label;
  final IconData icon;
  final Color color;

  const _TypeStyle(this.label, this.icon, this.color);

  static _TypeStyle of(ExportDataType t) {
    switch (t) {
      case ExportDataType.transactions:
        return const _TypeStyle(
          'Transactions',
          Icons.account_balance_wallet_outlined,
          Color(0xFF3B82F6),
        );
      case ExportDataType.bills:
        return const _TypeStyle(
          'Bills',
          Icons.receipt_long_outlined,
          Color(0xFFF59E0B),
        );
      case ExportDataType.tasks:
        return const _TypeStyle(
          'Tasks',
          Icons.task_alt_rounded,
          Color(0xFF10B981),
        );
      case ExportDataType.services:
        return const _TypeStyle(
          'Services',
          Icons.build_outlined,
          Color(0xFF8B5CF6),
        );
    }
  }
}

/// Settings → Export Data (CSV): pick what and which period, see how many
/// rows you will get, then share the file(s).
class ExportDataScreen extends StatefulWidget {
  /// Replaces the database read — for tests only.
  @visibleForTesting
  final Future<ExportDates> Function()? loadDates;

  const ExportDataScreen({super.key, this.loadDates});

  @override
  State<ExportDataScreen> createState() => _ExportDataScreenState();
}

class _ExportDataScreenState extends State<ExportDataScreen> {
  final Set<ExportDataType> _selected = {...ExportDataType.values};
  DateFilterType _period = DateFilterType.allTime;
  DateTime? _from;
  DateTime? _to;
  bool _exporting = false;
  ExportDates? _dates;

  @override
  void initState() {
    super.initState();
    _loadDates();
  }

  Future<void> _loadDates() async {
    try {
      final ExportDates dates;
      if (widget.loadDates != null) {
        dates = await widget.loadDates!();
      } else {
        final tx = await TransactionRepository().getAll();
        final bills = await BillRepository().getAll();
        final tasks = await TaskRepository().getAll();
        final services = await ServiceRepository().getAll();
        // Same dates the export filters on (see CsvExportService).
        dates = {
          ExportDataType.transactions: [for (final t in tx) t.date],
          ExportDataType.bills: [for (final b in bills) b.nextDueDate],
          ExportDataType.tasks: [
            for (final t in tasks) t.dueDate ?? t.createdAt,
          ],
          ExportDataType.services: [
            for (final s in services) s.lastServiceDate,
          ],
        };
      }
      if (mounted) setState(() => _dates = dates);
    } catch (e) {
      // Counts are only a preview; the export still works without them.
      ErrorHandler.logError('ExportDataScreen._loadDates', e);
    }
  }

  ExportConfig get _config => ExportConfig(
    dataTypes: _selected,
    dateFilter: _period,
    startDate: _from,
    endDate: _to,
  );

  int? _count(ExportDataType t) {
    final list = _dates?[t];
    if (list == null) return null;
    final config = _config;
    return list.where(config.isDateInRange).length;
  }

  bool get _customIncomplete =>
      _period == DateFilterType.customRange && (_from == null || _to == null);

  Future<void> _pickDate({required bool from}) async {
    final initial = (from ? _from : _to) ?? DateTime.now();
    final date = await showDatePicker(
      context: context,
      initialDate: initial,
      firstDate: DateTime(2000),
      lastDate: DateTime(DateTime.now().year + 5),
    );
    if (date == null) return;
    setState(() {
      if (from) {
        _from = date;
        if (_to != null && _to!.isBefore(date)) _to = date;
      } else {
        _to = date;
        if (_from != null && _from!.isAfter(date)) _from = date;
      }
    });
  }

  Future<void> _export() async {
    if (_selected.isEmpty) return;
    if (_customIncomplete) {
      context.showWarning('Pick both a start and an end date');
      return;
    }
    HapticFeedback.mediumImpact();
    setState(() => _exporting = true);
    try {
      await CsvExportService().exportData(_config);
      if (!mounted) return;
      context.showSuccess(
        _selected.length == 1
            ? 'Exported ${_TypeStyle.of(_selected.first).label}'
            : 'Exported ${_selected.length} types as a ZIP file',
      );
      Navigator.pop(context, true);
    } catch (e) {
      if (!mounted) return;
      // Closing the share sheet isn't an error.
      if (e.toString().contains('cancelled')) return;
      ErrorHandler.logError('ExportDataScreen._export', e);
      context.showError(e);
    } finally {
      if (mounted) setState(() => _exporting = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final colors = LifeFlowScreenTheme.services(context);
    final theme = Theme.of(context);
    final accent = LifeFlowPalette.brandEndOf(context);
    final allSelected = _selected.length == ExportDataType.values.length;
    final totalRows = _dates == null
        ? null
        : _selected.fold<int>(0, (sum, t) => sum + (_count(t) ?? 0));

    return Scaffold(
      backgroundColor: colors.body,
      appBar: AppBar(
        backgroundColor: colors.header,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        scrolledUnderElevation: 0,
        title: const Text('Export Data'),
      ),
      bottomNavigationBar: FormSaveBar(
        colors: colors,
        loading: _exporting,
        icon: Icons.ios_share_rounded,
        onPressed: _selected.isEmpty ? null : _export,
        label: _selected.isEmpty
            ? 'Choose what to export'
            : _selected.length == 1
            ? 'Export CSV'
            : 'Export ZIP (${_selected.length} files)',
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 12, 16, 24),
        children: [
          EntranceMotion(
            style: EntranceStyle.flip,
            child: _HeroCard(
              rows: totalRows,
              period: _config.filterDescription,
              files: _selected.length,
            ),
          ),
          const SizedBox(height: 14),

          FormSection(
            colors: colors,
            title: 'What to export',
            icon: Icons.checklist_rounded,
            accent: accent,
            trailing: TextButton(
              onPressed: () => setState(() {
                HapticFeedback.selectionClick();
                if (allSelected) {
                  _selected.clear();
                } else {
                  _selected.addAll(ExportDataType.values);
                }
              }),
              child: Text(allSelected ? 'Clear' : 'Select all'),
            ),
            children: [
              LayoutBuilder(
                builder: (context, constraints) {
                  const gap = 10.0;
                  final width = (constraints.maxWidth - gap) / 2;
                  return Wrap(
                    spacing: gap,
                    runSpacing: gap,
                    children: [
                      for (final t in ExportDataType.values)
                        SizedBox(
                          width: width,
                          child: _TypeTile(
                            type: t,
                            selected: _selected.contains(t),
                            count: _count(t),
                            onTap: () => setState(() {
                              HapticFeedback.selectionClick();
                              if (!_selected.remove(t)) _selected.add(t);
                            }),
                          ),
                        ),
                    ],
                  );
                },
              ),
            ],
          ),

          FormSection(
            colors: colors,
            title: 'Period',
            icon: Icons.date_range_rounded,
            accent: accent,
            children: [
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  for (final p in DateFilterType.values)
                    ChoiceChip(
                      selected: _period == p,
                      showCheckmark: false,
                      label: Text(_periodLabel(p)),
                      labelStyle: TextStyle(
                        fontWeight: FontWeight.w700,
                        color: _period == p ? Colors.white : null,
                      ),
                      selectedColor: accent,
                      onSelected: (_) {
                        HapticFeedback.selectionClick();
                        setState(() => _period = p);
                      },
                    ),
                ],
              ),
              AnimatedSize(
                duration: const Duration(milliseconds: 220),
                curve: Curves.easeOutCubic,
                child: _period != DateFilterType.customRange
                    ? const SizedBox(width: double.infinity)
                    : Padding(
                        padding: const EdgeInsets.only(top: 14),
                        child: Row(
                          children: [
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  const FormFieldLabel('From'),
                                  FormPickerTile(
                                    colors: colors,
                                    value: _from == null
                                        ? 'Start date'
                                        : _fmt(_from!),
                                    isPlaceholder: _from == null,
                                    onTap: () => _pickDate(from: true),
                                  ),
                                ],
                              ),
                            ),
                            const SizedBox(width: 10),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  const FormFieldLabel('To'),
                                  FormPickerTile(
                                    colors: colors,
                                    value: _to == null
                                        ? 'End date'
                                        : _fmt(_to!),
                                    isPlaceholder: _to == null,
                                    onTap: () => _pickDate(from: false),
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                      ),
              ),
            ],
          ),

          FormSection(
            colors: colors,
            title: 'What you get',
            icon: Icons.info_outline_rounded,
            accent: accent,
            children: [
              const _Bullet(
                icon: Icons.table_chart_outlined,
                text:
                    'A CSV file per type — opens in Excel, Google Sheets or Numbers.',
              ),
              const _Bullet(
                icon: Icons.folder_zip_outlined,
                text:
                    'Two or more types come as one ZIP, with your categories, '
                    'accounts, assets and a summary sheet.',
              ),
              const _Bullet(
                icon: Icons.upload_file_outlined,
                text:
                    'You can import these files back later (Settings → Import CSV (Advanced)).',
              ),
              const SizedBox(height: 6),
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: accent.withValues(alpha: 0.08),
                  borderRadius: BorderRadius.circular(14),
                ),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Icon(
                      Icons.lightbulb_outline_rounded,
                      size: 18,
                      color: accent,
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        'Moving to a new phone? Use "Create Backup" instead — '
                        'it keeps everything exactly.',
                        style: theme.textTheme.bodySmall,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  static String _fmt(DateTime d) => DateFormat('d MMM yyyy').format(d);

  String _periodLabel(DateFilterType p) {
    final now = DateTime.now();
    switch (p) {
      case DateFilterType.allTime:
        return 'All time';
      case DateFilterType.thisMonth:
        return DateFormat('MMMM').format(now);
      case DateFilterType.thisYear:
        return '${now.year}';
      case DateFilterType.customRange:
        return 'Custom';
    }
  }
}

class _HeroCard extends StatelessWidget {
  final int? rows;
  final String period;
  final int files;

  const _HeroCard({
    required this.rows,
    required this.period,
    required this.files,
  });

  @override
  Widget build(BuildContext context) {
    const white70 = Color(0xB3FFFFFF);
    return MediaQuery.withClampedTextScaling(
      maxScaleFactor: 1.2,
      child: BankCardSurface(
        colors: [
          LifeFlowPalette.brandStartOf(context),
          LifeFlowPalette.brandEndOf(context),
        ],
        child: Row(
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'EXPORT',
                    style: TextStyle(
                      color: white70,
                      fontSize: 11,
                      fontWeight: FontWeight.w700,
                      letterSpacing: 1.4,
                    ),
                  ),
                  const SizedBox(height: 4),
                  if (rows == null)
                    const Text(
                      'Your data as CSV',
                      style: TextStyle(
                        color: Colors.white,
                        fontSize: 22,
                        fontWeight: FontWeight.w800,
                      ),
                    )
                  else
                    TweenAnimationBuilder<double>(
                      tween: Tween(begin: 0, end: rows!.toDouble()),
                      duration: LifeFlowMotion.enabled(context)
                          ? const Duration(milliseconds: 700)
                          : Duration.zero,
                      curve: Curves.easeOutCubic,
                      builder: (context, v, _) => Text(
                        '${NumberFormat.decimalPattern().format(v.round())} '
                        'row${rows == 1 ? '' : 's'}',
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 26,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                    ),
                  const SizedBox(height: 4),
                  Text(
                    '$period · ${files == 0
                        ? 'nothing chosen'
                        : files == 1
                        ? '1 CSV file'
                        : '$files files in a ZIP'}',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(color: white70, fontSize: 12.5),
                  ),
                ],
              ),
            ),
            const SizedBox(width: 12),
            Container(
              width: 52,
              height: 52,
              decoration: BoxDecoration(
                color: Colors.white.withValues(alpha: 0.16),
                shape: BoxShape.circle,
              ),
              child: Icon(
                files > 1
                    ? Icons.folder_zip_rounded
                    : Icons.table_chart_rounded,
                color: Colors.white,
                size: 26,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _TypeTile extends StatelessWidget {
  final ExportDataType type;
  final bool selected;
  final int? count;
  final VoidCallback onTap;

  const _TypeTile({
    required this.type,
    required this.selected,
    required this.count,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final style = _TypeStyle.of(type);

    return Semantics(
      button: true,
      selected: selected,
      label: '${style.label}${count == null ? '' : ', $count rows'}',
      excludeSemantics: true,
      child: Material(
        color: selected
            ? style.color.withValues(alpha: isDark ? 0.20 : 0.10)
            : Colors.transparent,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(16),
          side: BorderSide(
            color: selected ? style.color : theme.dividerColor,
            width: selected ? 1.6 : 1,
          ),
        ),
        child: InkWell(
          borderRadius: BorderRadius.circular(16),
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.fromLTRB(12, 12, 10, 12),
            child: Row(
              children: [
                Container(
                  width: 36,
                  height: 36,
                  decoration: BoxDecoration(
                    color: style.color.withValues(alpha: selected ? 1 : 0.14),
                    borderRadius: BorderRadius.circular(11),
                  ),
                  child: Icon(
                    selected ? Icons.check_rounded : style.icon,
                    size: 19,
                    color: selected ? Colors.white : style.color,
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        style.label,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: theme.textTheme.titleSmall?.copyWith(
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      Text(
                        count == null
                            ? '…'
                            : '${NumberFormat.decimalPattern().format(count)} row${count == 1 ? '' : 's'}',
                        maxLines: 1,
                        style: theme.textTheme.bodySmall,
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _Bullet extends StatelessWidget {
  final IconData icon;
  final String text;

  const _Bullet({required this.icon, required this.text});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, size: 18, color: theme.textTheme.bodySmall?.color),
          const SizedBox(width: 10),
          Expanded(child: Text(text, style: theme.textTheme.bodyMedium)),
        ],
      ),
    );
  }
}
