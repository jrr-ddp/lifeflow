import 'dart:math' as math;

import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lifeflow/app/theme/lifeflow_theme.dart';
import 'package:lifeflow/data/models/category.dart';
import 'package:lifeflow/services/currency_service.dart';

import '../../core/widgets/currency_symbol.dart';
import '../../core/widgets/floating_nav_bar.dart';
import '../../core/widgets/icon_picker.dart';
import '../../core/widgets/motion.dart';
import '../accounts/widgets/account_card.dart';
import 'money_controller.dart';
import 'month_report.dart';

const _monthNames = [
  'January', 'February', 'March', 'April', 'May', 'June', 'July', //
  'August', 'September', 'October', 'November', 'December',
];

/// Distinct chart colours for categories without their own colour; they
/// read well on both the light and dark theme.
const _chartPalette = [
  Color(0xFF3B82F6),
  Color(0xFFEF4444),
  Color(0xFF10B981),
  Color(0xFFF59E0B),
  Color(0xFF8B5CF6),
  Color(0xFF06B6D4),
  Color(0xFFEC4899),
  Color(0xFF84CC16),
  Color(0xFFF97316),
  Color(0xFF6366F1),
  Color(0xFF14B8A6),
  Color(0xFF64748B),
];

/// Money → Reports: the selected month at a glance — total spent, income
/// and savings, how it compares with last month, and where the money went.
class ReportsScreen extends ConsumerStatefulWidget {
  const ReportsScreen({super.key});

  @override
  ConsumerState<ReportsScreen> createState() => _ReportsScreenState();
}

class _ReportsScreenState extends ConsumerState<ReportsScreen> {
  String? _selectedCurrency;

  /// Empty = all categories. Non-empty = only these category ids.
  Set<int> _selectedCategoryIds = {};

  /// Which currency / month the category filter was made for — it resets
  /// when either changes.
  String? _filterKey;

  /// Category highlighted in the donut (tapped slice or list row).
  int? _highlighted;

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(moneyProvider);
    final month = state.selectedMonth;
    final defaultCurrency = CurrencyService.instance.code;

    final currencies = MonthReport.currenciesIn(
      state.transactions,
      month,
      defaultCurrency: defaultCurrency,
    );
    if (currencies.isEmpty) return _buildNoData(context);

    if (_selectedCurrency == null || !currencies.contains(_selectedCurrency)) {
      _selectedCurrency = currencies.first;
    }
    final currency = _selectedCurrency!;

    final key = '$currency-${month.year}-${month.month}';
    if (_filterKey != key) {
      _filterKey = key;
      _selectedCategoryIds = {};
      _highlighted = null;
    }

    final report = MonthReport.compute(
      transactions: state.transactions,
      month: month,
      currency: currency,
      selectedCategoryIds: _selectedCategoryIds,
    );
    final categoriesById = {for (final c in state.categories) c.id: c};

    // Colours follow the unfiltered ranking, so filtering never recolours
    // a category.
    final colorOf = <int, Color>{
      for (var i = 0; i < report.allCategories.length; i++)
        report.allCategories[i].key: _categoryColor(
          categoriesById[report.allCategories[i].key],
          i,
        ),
    };

    return ListView(
      padding: EdgeInsets.fromLTRB(
        16,
        12,
        16,
        24 + navListBottomSpace(context),
      ),
      children: [
        if (currencies.length > 1) ...[
          _CurrencyChips(
            currencies: currencies,
            selected: currency,
            defaultCurrency: defaultCurrency,
            onSelected: (c) {
              HapticFeedback.selectionClick();
              setState(() => _selectedCurrency = c);
            },
          ),
          const SizedBox(height: 12),
        ],
        EntranceMotion(
          key: ValueKey('hero-$key'),
          style: EntranceStyle.flip,
          child: _SpendHeroCard(report: report),
        ),
        const SizedBox(height: 12),
        EntranceMotion(
          key: ValueKey('insights-$key'),
          index: 1,
          child: _Insights(report: report, categoriesById: categoriesById),
        ),
        const SizedBox(height: 16),
        if (report.hasExpenses)
          EntranceMotion(
            key: ValueKey('breakdown-$key'),
            index: 2,
            child: _buildBreakdown(context, report, categoriesById, colorOf),
          )
        else
          _buildNoExpenses(context, currency),
      ],
    );
  }

  Color _categoryColor(Category? category, int rank) {
    final own = category?.colorValue;
    if (own != null) return Color(own);
    return _chartPalette[rank % _chartPalette.length];
  }

  // ─── Where it went: donut + list ──────────────────────────────────────────

  Widget _buildBreakdown(
    BuildContext context,
    MonthReport report,
    Map<int, Category> categoriesById,
    Map<int, Color> colorOf,
  ) {
    final theme = Theme.of(context);
    final colors = LifeFlowScreenTheme.money(context);
    final highlighted = report.categories.any((e) => e.key == _highlighted)
        ? _highlighted
        : null;
    final filtered = report.isFiltered;

    return Container(
      padding: const EdgeInsets.fromLTRB(16, 14, 16, 8),
      decoration: BoxDecoration(
        color: colors.card,
        borderRadius: BorderRadius.circular(LifeFlowTheme.radius),
        border: Border.all(color: theme.dividerColor),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  'Where it went',
                  style: theme.textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
              if (report.allCategories.length > 1)
                _FilterButton(
                  count: _selectedCategoryIds.length,
                  onTap: () =>
                      _openCategoryFilterSheet(report, categoriesById, colorOf),
                  onClear: filtered
                      ? () {
                          HapticFeedback.lightImpact();
                          setState(() => _selectedCategoryIds = {});
                        }
                      : null,
                ),
            ],
          ),
          const SizedBox(height: 8),
          _Donut(
            key: ValueKey(_filterKey),
            report: report,
            categoriesById: categoriesById,
            colorOf: colorOf,
            highlighted: highlighted,
            onHighlight: (id) => setState(() => _highlighted = id),
          ),
          const SizedBox(height: 12),
          for (var i = 0; i < report.categories.length; i++)
            _CategoryRow(
              key: ValueKey('${_filterKey}_${report.categories[i].key}'),
              category: categoriesById[report.categories[i].key],
              amount: report.categories[i].value,
              share: report.expense > 0
                  ? report.categories[i].value / report.expense
                  : 0,
              currency: report.currency,
              color: colorOf[report.categories[i].key] ?? _chartPalette[0],
              index: i,
              selected: highlighted == report.categories[i].key,
              dimmed:
                  highlighted != null &&
                  highlighted != report.categories[i].key,
              onTap: () {
                HapticFeedback.selectionClick();
                final id = report.categories[i].key;
                setState(() => _highlighted = _highlighted == id ? null : id);
              },
            ),
        ],
      ),
    );
  }

  void _openCategoryFilterSheet(
    MonthReport report,
    Map<int, Category> categoriesById,
    Map<int, Color> colorOf,
  ) {
    HapticFeedback.lightImpact();
    final sortedIds = [for (final e in report.allCategories) e.key];
    final amounts = {for (final e in report.allCategories) e.key: e.value};
    // Inside the sheet always use explicit ids — empty = nothing checked.
    var localSelected = _selectedCategoryIds.isEmpty
        ? Set<int>.from(sortedIds)
        : Set<int>.from(_selectedCategoryIds);

    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (sheetContext) {
        return StatefulBuilder(
          builder: (ctx, setSheetState) {
            final theme = Theme.of(ctx);
            final allChecked = localSelected.length == sortedIds.length;
            final noneChecked = localSelected.isEmpty;

            void toggle(int id) {
              HapticFeedback.lightImpact();
              setSheetState(() {
                localSelected = localSelected.contains(id)
                    ? ({...localSelected}..remove(id))
                    : {...localSelected, id};
              });
            }

            return DraggableScrollableSheet(
              initialChildSize: 0.6,
              minChildSize: 0.4,
              maxChildSize: 0.85,
              expand: false,
              builder: (_, scrollController) {
                return Column(
                  children: [
                    const SizedBox(height: 12),
                    Container(
                      width: 40,
                      height: 4,
                      decoration: BoxDecoration(
                        color: theme.dividerColor,
                        borderRadius: BorderRadius.circular(2),
                      ),
                    ),
                    const SizedBox(height: 12),
                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 20),
                      child: Row(
                        children: [
                          Expanded(
                            child: Text(
                              'Filter by category',
                              style: theme.textTheme.titleLarge?.copyWith(
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                          ),
                          TextButton(
                            onPressed: allChecked
                                ? null
                                : () => setSheetState(
                                    () => localSelected = Set.from(sortedIds),
                                  ),
                            child: const Text('All'),
                          ),
                          TextButton(
                            onPressed: noneChecked
                                ? null
                                : () => setSheetState(() => localSelected = {}),
                            child: const Text('None'),
                          ),
                        ],
                      ),
                    ),
                    const Divider(height: 1),
                    Expanded(
                      child: ListView.builder(
                        controller: scrollController,
                        itemCount: sortedIds.length,
                        itemBuilder: (_, index) {
                          final id = sortedIds[index];
                          final category = categoriesById[id];
                          final color = colorOf[id] ?? _chartPalette[0];
                          final checked = localSelected.contains(id);
                          return InkWell(
                            onTap: () => toggle(id),
                            child: Padding(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 20,
                                vertical: 10,
                              ),
                              child: Row(
                                children: [
                                  _CategoryIcon(
                                    iconKey: category?.iconKey,
                                    color: color,
                                  ),
                                  const SizedBox(width: 14),
                                  Expanded(
                                    child: Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: [
                                        Text(
                                          category?.name ?? 'Other',
                                          maxLines: 1,
                                          overflow: TextOverflow.ellipsis,
                                          style: const TextStyle(
                                            fontWeight: FontWeight.w600,
                                          ),
                                        ),
                                        MoneyText(
                                          report.currency,
                                          amounts[id] ?? 0,
                                          style: theme.textTheme.bodySmall,
                                        ),
                                      ],
                                    ),
                                  ),
                                  Checkbox(
                                    value: checked,
                                    activeColor: color,
                                    shape: RoundedRectangleBorder(
                                      borderRadius: BorderRadius.circular(4),
                                    ),
                                    onChanged: (_) => toggle(id),
                                  ),
                                ],
                              ),
                            ),
                          );
                        },
                      ),
                    ),
                    SafeArea(
                      child: Padding(
                        padding: const EdgeInsets.fromLTRB(20, 8, 20, 16),
                        child: SizedBox(
                          width: double.infinity,
                          child: FilledButton(
                            onPressed: noneChecked
                                ? null
                                : () {
                                    // All checked = no filter.
                                    final toSave = allChecked
                                        ? <int>{}
                                        : localSelected;
                                    setState(() {
                                      _selectedCategoryIds = toSave;
                                      _highlighted = null;
                                    });
                                    Navigator.pop(sheetContext);
                                  },
                            child: Text(
                              noneChecked
                                  ? 'Select at least one'
                                  : allChecked
                                  ? 'Show all'
                                  : 'Show ${localSelected.length} '
                                        'categor${localSelected.length == 1 ? 'y' : 'ies'}',
                            ),
                          ),
                        ),
                      ),
                    ),
                  ],
                );
              },
            );
          },
        );
      },
    );
  }

  // ─── Empty states ─────────────────────────────────────────────────────────

  Widget _buildNoData(BuildContext context) {
    final theme = Theme.of(context);
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              Icons.insights_rounded,
              size: 64,
              color: theme.colorScheme.primary.withValues(alpha: 0.35),
            ),
            const SizedBox(height: 16),
            Text('Nothing to report yet', style: theme.textTheme.titleMedium),
            const SizedBox(height: 8),
            Text(
              'Add income or expenses for this month to see where your money goes.',
              textAlign: TextAlign.center,
              style: theme.textTheme.bodySmall,
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildNoExpenses(BuildContext context, String currency) {
    final theme = Theme.of(context);
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 24),
      child: Column(
        children: [
          Icon(
            Icons.donut_large_rounded,
            size: 48,
            color: theme.colorScheme.primary.withValues(alpha: 0.35),
          ),
          const SizedBox(height: 12),
          Text(
            'No expenses in $currency this month',
            style: theme.textTheme.titleSmall,
          ),
          const SizedBox(height: 4),
          Text(
            'Spending by category will show here.',
            style: theme.textTheme.bodySmall,
          ),
        ],
      ),
    );
  }
}

// ─── Currency chips ─────────────────────────────────────────────────────────

class _CurrencyChips extends StatelessWidget {
  final List<String> currencies;
  final String selected;
  final String defaultCurrency;
  final ValueChanged<String> onSelected;

  const _CurrencyChips({
    required this.currencies,
    required this.selected,
    required this.defaultCurrency,
    required this.onSelected,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      child: Row(
        children: [
          for (final c in currencies)
            Padding(
              padding: const EdgeInsets.only(right: 8),
              child: ChoiceChip(
                selected: c == selected,
                showCheckmark: false,
                label: Text(c == defaultCurrency ? '$c · Default' : c),
                labelStyle: TextStyle(
                  fontWeight: FontWeight.w700,
                  color: c == selected ? Colors.white : null,
                ),
                selectedColor: LifeFlowPalette.brandEndOf(context),
                side: BorderSide(
                  color: c == selected
                      ? Colors.transparent
                      : theme.dividerColor,
                ),
                onSelected: (_) => onSelected(c),
              ),
            ),
        ],
      ),
    );
  }
}

// ─── Hero card ──────────────────────────────────────────────────────────────

class _SpendHeroCard extends StatelessWidget {
  final MonthReport report;

  const _SpendHeroCard({required this.report});

  @override
  Widget build(BuildContext context) {
    const white70 = Color(0xB3FFFFFF);
    final monthName = _monthNames[report.month.month - 1].toUpperCase();
    final rate = report.savingsRate;
    final spentShare = report.income > 0
        ? (report.expense / report.income).clamp(0.0, 1.0)
        : (report.expense > 0 ? 1.0 : 0.0);

    return MediaQuery.withClampedTextScaling(
      maxScaleFactor: 1.2,
      child: BankCardSurface(
        colors: [
          LifeFlowPalette.brandStartOf(context),
          LifeFlowPalette.brandEndOf(context),
        ],
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Expanded(
                  child: Text(
                    'SPENT IN $monthName',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      color: white70,
                      fontSize: 11,
                      fontWeight: FontWeight.w700,
                      letterSpacing: 1.4,
                    ),
                  ),
                ),
                if (report.isFiltered)
                  const _Pill(icon: Icons.filter_alt_rounded, text: 'Filtered'),
              ],
            ),
            const SizedBox(height: 8),
            FittedBox(
              fit: BoxFit.scaleDown,
              alignment: Alignment.centerLeft,
              child: MoneyText(
                report.currency,
                report.expense,
                animate: true,
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 32,
                  fontWeight: FontWeight.w800,
                  letterSpacing: -0.5,
                ),
              ),
            ),
            const SizedBox(height: 14),
            // How much of the income was spent.
            TweenAnimationBuilder<double>(
              tween: Tween<double>(begin: 0, end: spentShare),
              duration: LifeFlowMotion.enabled(context)
                  ? LifeFlowMotion.chartDuration
                  : Duration.zero,
              curve: Curves.easeOutCubic,
              builder: (context, v, _) => ClipRRect(
                borderRadius: BorderRadius.circular(4),
                child: LinearProgressIndicator(
                  value: v,
                  minHeight: 6,
                  backgroundColor: Colors.white.withValues(alpha: 0.18),
                  valueColor: const AlwaysStoppedAnimation(Colors.white),
                ),
              ),
            ),
            const SizedBox(height: 14),
            Row(
              children: [
                Expanded(
                  child: _HeroStat(
                    label: 'Income',
                    currency: report.currency,
                    value: report.income,
                  ),
                ),
                Container(width: 1, height: 34, color: Colors.white24),
                const SizedBox(width: 14),
                Expanded(
                  child: _HeroStat(
                    label: report.balance >= 0 ? 'Saved' : 'Overspent',
                    currency: report.currency,
                    value: report.balance.abs(),
                    color: report.balance >= 0
                        ? Colors.white
                        : const Color(0xFFFFCDD2),
                  ),
                ),
                if (rate != null) ...[
                  const SizedBox(width: 8),
                  _Pill(
                    text: '${rate.round()}% saved',
                    icon: rate >= 0
                        ? Icons.savings_rounded
                        : Icons.warning_amber_rounded,
                  ),
                ],
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _HeroStat extends StatelessWidget {
  final String label;
  final String currency;
  final double value;
  final Color color;

  const _HeroStat({
    required this.label,
    required this.currency,
    required this.value,
    this.color = Colors.white,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: const TextStyle(color: Colors.white60, fontSize: 11),
        ),
        const SizedBox(height: 2),
        FittedBox(
          fit: BoxFit.scaleDown,
          alignment: Alignment.centerLeft,
          child: MoneyText(
            currency,
            value,
            animate: true,
            style: TextStyle(
              color: color,
              fontSize: 15,
              fontWeight: FontWeight.w700,
            ),
          ),
        ),
      ],
    );
  }
}

class _Pill extends StatelessWidget {
  final String text;
  final IconData? icon;

  const _Pill({required this.text, this.icon});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 4),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.16),
        borderRadius: BorderRadius.circular(99),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (icon != null) ...[
            Icon(icon, size: 12, color: Colors.white),
            const SizedBox(width: 4),
          ],
          Text(
            text,
            style: const TextStyle(
              color: Colors.white,
              fontSize: 10.5,
              fontWeight: FontWeight.w700,
            ),
          ),
        ],
      ),
    );
  }
}

// ─── Insights ───────────────────────────────────────────────────────────────

class _Insights extends StatelessWidget {
  final MonthReport report;
  final Map<int, Category> categoriesById;

  const _Insights({required this.report, required this.categoriesById});

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final good = isDark
        ? LifeFlowPalette.darkSuccess
        : LifeFlowPalette.lightSuccess;
    final bad = isDark
        ? LifeFlowPalette.darkDanger
        : LifeFlowPalette.lightDanger;
    final neutral = LifeFlowPalette.brandEndOf(context);

    final prevMonth = _monthNames[(report.month.month + 10) % 12].substring(
      0,
      3,
    );
    final change = report.changeVsPrevious;
    final top = report.categories.isEmpty ? null : report.categories.first;
    final topShare = top == null || report.expense <= 0
        ? 0
        : (top.value / report.expense * 100).round();

    return IntrinsicHeight(
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Expanded(
            child: _InsightTile(
              icon: change == null
                  ? Icons.compare_arrows_rounded
                  : change <= 0
                  ? Icons.trending_down_rounded
                  : Icons.trending_up_rounded,
              color: change == null ? neutral : (change <= 0 ? good : bad),
              label: 'vs $prevMonth',
              value: change == null
                  ? Text('—', style: _valueStyle(context, neutral))
                  : Text(
                      '${change <= 0 ? '↓' : '↑'} ${change.abs().round()}%',
                      style: _valueStyle(context, change <= 0 ? good : bad),
                    ),
            ),
          ),
          const SizedBox(width: 8),
          Expanded(
            child: _InsightTile(
              icon: Icons.calendar_today_rounded,
              color: neutral,
              label: 'Per day',
              value: MoneyText(
                report.currency,
                report.dailyAverage,
                decimals: 0,
                style: _valueStyle(context, null),
              ),
            ),
          ),
          const SizedBox(width: 8),
          Expanded(
            child: _InsightTile(
              icon: top == null
                  ? Icons.star_outline_rounded
                  : IconPicker.getIcon(
                      categoriesById[top.key]?.iconKey ?? 'category',
                    ),
              color: LifeFlowPalette.brandStartOf(context),
              label: top == null ? 'Top category' : 'Top · $topShare%',
              value: Text(
                top == null ? '—' : (categoriesById[top.key]?.name ?? 'Other'),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: _valueStyle(context, null),
              ),
            ),
          ),
        ],
      ),
    );
  }

  TextStyle? _valueStyle(BuildContext context, Color? color) => Theme.of(
    context,
  ).textTheme.titleSmall?.copyWith(fontWeight: FontWeight.w800, color: color);
}

class _InsightTile extends StatelessWidget {
  final IconData icon;
  final Color color;
  final String label;
  final Widget value;

  const _InsightTile({
    required this.icon,
    required this.color,
    required this.label,
    required this.value,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = LifeFlowScreenTheme.money(context);
    final isDark = theme.brightness == Brightness.dark;
    final iconColor = isDark ? Color.lerp(color, Colors.white, 0.35)! : color;
    return Container(
      padding: const EdgeInsets.fromLTRB(12, 12, 12, 12),
      decoration: BoxDecoration(
        color: colors.card,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: theme.dividerColor),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 28,
            height: 28,
            decoration: BoxDecoration(
              color: color.withValues(alpha: isDark ? 0.22 : 0.12),
              borderRadius: BorderRadius.circular(8),
            ),
            child: Icon(icon, size: 16, color: iconColor),
          ),
          const SizedBox(height: 8),
          Text(
            label,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: theme.textTheme.bodySmall,
          ),
          const SizedBox(height: 2),
          FittedBox(
            fit: BoxFit.scaleDown,
            alignment: Alignment.centerLeft,
            child: value,
          ),
        ],
      ),
    );
  }
}

// ─── Filter button ──────────────────────────────────────────────────────────

class _FilterButton extends StatelessWidget {
  final int count;
  final VoidCallback onTap;
  final VoidCallback? onClear;

  const _FilterButton({
    required this.count,
    required this.onTap,
    required this.onClear,
  });

  @override
  Widget build(BuildContext context) {
    final accent = LifeFlowPalette.brandEndOf(context);
    final active = count > 0;
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Material(
          color: active ? accent.withValues(alpha: 0.14) : Colors.transparent,
          shape: StadiumBorder(
            side: BorderSide(
              color: active ? accent : Theme.of(context).dividerColor,
            ),
          ),
          child: InkWell(
            customBorder: const StadiumBorder(),
            onTap: onTap,
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(Icons.tune_rounded, size: 16, color: accent),
                  const SizedBox(width: 6),
                  Text(
                    active ? '$count selected' : 'Filter',
                    style: TextStyle(
                      fontWeight: FontWeight.w700,
                      fontSize: 12.5,
                      color: active ? accent : null,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
        if (onClear != null)
          IconButton(
            visualDensity: VisualDensity.compact,
            tooltip: 'Clear filter',
            icon: const Icon(Icons.close_rounded, size: 18),
            onPressed: onClear,
          ),
      ],
    );
  }
}

// ─── Donut ──────────────────────────────────────────────────────────────────

class _Donut extends StatelessWidget {
  final MonthReport report;
  final Map<int, Category> categoriesById;
  final Map<int, Color> colorOf;
  final int? highlighted;
  final ValueChanged<int?> onHighlight;

  const _Donut({
    super.key,
    required this.report,
    required this.categoriesById,
    required this.colorOf,
    required this.highlighted,
    required this.onHighlight,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final entries = report.categories;
    final selected = highlighted == null
        ? null
        : entries.firstWhere((e) => e.key == highlighted);
    final centreValue = selected?.value ?? report.expense;
    final centreLabel = selected == null
        ? 'Total spent'
        : (categoriesById[selected.key]?.name ?? 'Other');
    final centreShare = selected != null && report.expense > 0
        ? '${(selected.value / report.expense * 100).toStringAsFixed(1)}%'
        : '${entries.length} categor${entries.length == 1 ? 'y' : 'ies'}';

    return SizedBox(
      height: 230,
      child: Stack(
        alignment: Alignment.center,
        children: [
          // Sweeps round and grows in when scrolled into view.
          GrowIn(
            builder: (context, p) => TweenAnimationBuilder<double>(
              tween: Tween<double>(begin: 0, end: p),
              duration: LifeFlowMotion.enabled(context)
                  ? LifeFlowMotion.chartDuration
                  : Duration.zero,
              curve: Curves.easeOutCubic,
              builder: (context, t, _) => Opacity(
                opacity: t.clamp(0.0, 1.0),
                child: Transform.rotate(
                  angle: (1 - t) * -math.pi * 0.6,
                  child: Transform.scale(
                    scale: 0.8 + 0.2 * t,
                    child: PieChart(
                      PieChartData(
                        startDegreeOffset: -90,
                        sectionsSpace: entries.length > 1 ? 2 : 0,
                        centerSpaceRadius: 72,
                        borderData: FlBorderData(show: false),
                        pieTouchData: PieTouchData(
                          touchCallback: (event, response) {
                            if (event is! FlTapUpEvent) return;
                            final i =
                                response?.touchedSection?.touchedSectionIndex;
                            HapticFeedback.selectionClick();
                            if (i == null || i < 0 || i >= entries.length) {
                              onHighlight(null);
                            } else {
                              final id = entries[i].key;
                              onHighlight(highlighted == id ? null : id);
                            }
                          },
                        ),
                        sections: [
                          for (final e in entries)
                            PieChartSectionData(
                              value: e.value,
                              title: '',
                              radius: e.key == highlighted ? 36 : 28,
                              color: (colorOf[e.key] ?? _chartPalette[0])
                                  .withValues(
                                    alpha:
                                        highlighted == null ||
                                            e.key == highlighted
                                        ? 1
                                        : 0.35,
                                  ),
                            ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
          // Centre: total, or the highlighted category.
          SizedBox(
            width: 128,
            child: AnimatedSwitcher(
              duration: const Duration(milliseconds: 250),
              child: Column(
                key: ValueKey(highlighted),
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    centreLabel,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    textAlign: TextAlign.center,
                    style: theme.textTheme.bodySmall,
                  ),
                  const SizedBox(height: 2),
                  FittedBox(
                    fit: BoxFit.scaleDown,
                    child: MoneyText(
                      report.currency,
                      centreValue,
                      animate: true,
                      style: theme.textTheme.titleLarge?.copyWith(
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    centreShare,
                    maxLines: 1,
                    style: theme.textTheme.labelSmall?.copyWith(
                      fontWeight: FontWeight.w700,
                      color: selected == null
                          ? theme.textTheme.bodySmall?.color
                          : colorOf[selected.key],
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

// ─── Category list ──────────────────────────────────────────────────────────

class _CategoryIcon extends StatelessWidget {
  final String? iconKey;
  final Color color;

  const _CategoryIcon({required this.iconKey, required this.color});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 38,
      height: 38,
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.14),
        borderRadius: BorderRadius.circular(11),
      ),
      child: Icon(
        IconPicker.getIcon(iconKey ?? 'category'),
        size: 19,
        color: color,
      ),
    );
  }
}

class _CategoryRow extends StatelessWidget {
  final Category? category;
  final double amount;
  final double share;
  final String currency;
  final Color color;
  final int index;
  final bool selected;
  final bool dimmed;
  final VoidCallback onTap;

  const _CategoryRow({
    super.key,
    required this.category,
    required this.amount,
    required this.share,
    required this.currency,
    required this.color,
    required this.index,
    required this.selected,
    required this.dimmed,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final animate = LifeFlowMotion.enabled(context);

    return AnimatedOpacity(
      duration: const Duration(milliseconds: 200),
      opacity: dimmed ? 0.45 : 1,
      child: InkWell(
        borderRadius: BorderRadius.circular(14),
        onTap: onTap,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 200),
          padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 8),
          decoration: BoxDecoration(
            color: selected ? color.withValues(alpha: 0.10) : null,
            borderRadius: BorderRadius.circular(14),
          ),
          child: Row(
            children: [
              _CategoryIcon(iconKey: category?.iconKey, color: color),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            category?.name ?? 'Other',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: theme.textTheme.bodyMedium?.copyWith(
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ),
                        const SizedBox(width: 8),
                        MoneyText(
                          currency,
                          amount,
                          style: theme.textTheme.bodyMedium?.copyWith(
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 6),
                    Row(
                      children: [
                        Expanded(
                          // Bars grow one after another.
                          child: TweenAnimationBuilder<double>(
                            tween: Tween<double>(
                              begin: 0,
                              end: share.clamp(0.0, 1.0),
                            ),
                            duration: animate
                                ? Duration(
                                    milliseconds:
                                        700 + math.min(index, 8) * 120,
                                  )
                                : Duration.zero,
                            curve: Curves.easeOutCubic,
                            builder: (context, v, _) => ClipRRect(
                              borderRadius: BorderRadius.circular(3),
                              child: LinearProgressIndicator(
                                value: v,
                                minHeight: 5,
                                backgroundColor: color.withValues(alpha: 0.12),
                                valueColor: AlwaysStoppedAnimation(color),
                              ),
                            ),
                          ),
                        ),
                        const SizedBox(width: 10),
                        SizedBox(
                          width: 40,
                          child: Text(
                            '${(share * 100).toStringAsFixed(share < 0.1 ? 1 : 0)}%',
                            textAlign: TextAlign.right,
                            style: theme.textTheme.labelSmall?.copyWith(
                              fontWeight: FontWeight.w700,
                              color: theme.textTheme.bodySmall?.color,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
