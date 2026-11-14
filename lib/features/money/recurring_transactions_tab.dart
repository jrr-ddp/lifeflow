import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import 'package:lifeflow/app/theme/lifeflow_theme.dart';
import 'package:lifeflow/data/models/currency_model.dart';
import 'package:lifeflow/data/models/transaction.dart';
import 'package:lifeflow/services/currency_service.dart';

import '../../core/utils/category_colors.dart';
import '../../core/widgets/card_kit.dart';
import '../../core/widgets/currency_symbol.dart';
import '../../core/widgets/icon_picker.dart';
import '../../core/widgets/motion.dart';
import '../../core/widgets/floating_nav_bar.dart' show navListBottomSpace;
import '../../data/models/account.dart';
import '../../data/models/category.dart';
import '../../data/models/recurring_transaction.dart';
import '../../data/repositories/account_repository.dart';
import '../../data/repositories/category_repository.dart';
import '../dashboard/widgets/dashboard_panel.dart' show dueLabel, DueTone;
import '../money/money_controller.dart';
import '../money/widgets/confirm_transaction_sheet.dart';
import '../money/widgets/money_list_parts.dart' show moneyTypeColor;
import '../recurring/add_recurring_screen.dart';
import '../recurring/recurring_controller.dart';
import '../recurring/recurring_screen.dart';

/// Short name of a repeat frequency, e.g. "Monthly".
String recurringFrequencyName(RecurringFrequency f) => switch (f) {
  RecurringFrequency.daily => 'Daily',
  RecurringFrequency.weekly => 'Weekly',
  RecurringFrequency.biWeekly => 'Every 2 weeks',
  RecurringFrequency.monthly => 'Monthly',
  RecurringFrequency.quarterly => 'Quarterly',
  RecurringFrequency.semiAnnually => 'Every 6 months',
  RecurringFrequency.yearly => 'Yearly',
};

/// How many times a frequency happens in an average month.
double timesPerMonth(RecurringFrequency f) => switch (f) {
  RecurringFrequency.daily => 365 / 12,
  RecurringFrequency.weekly => 52 / 12,
  RecurringFrequency.biWeekly => 26 / 12,
  RecurringFrequency.monthly => 1,
  RecurringFrequency.quarterly => 1 / 3,
  RecurringFrequency.semiAnnually => 1 / 6,
  RecurringFrequency.yearly => 1 / 12,
};

/// Money in and out per average month from [items] in [currency].
({double income, double expense}) monthlyRecurringTotals(
  Iterable<RecurringTransaction> items,
  String currency,
) {
  var income = 0.0;
  var expense = 0.0;
  for (final r in items) {
    if (r.currency != currency) continue;
    final m = r.amount * timesPerMonth(r.frequency);
    if (r.type == TransactionType.income) {
      income += m;
    } else {
      expense += m;
    }
  }
  return (income: income, expense: expense);
}

/// Money → Recurring: what repeats each month, then every active
/// recurring entry (soonest first) with "Record now".
class RecurringTransactionsTab extends ConsumerStatefulWidget {
  const RecurringTransactionsTab({super.key});

  @override
  ConsumerState<RecurringTransactionsTab> createState() =>
      _RecurringTransactionsTabState();
}

class _RecurringTransactionsTabState
    extends ConsumerState<RecurringTransactionsTab> {
  final _categoryRepo = CategoryRepository();
  final _accountRepo = AccountRepository();
  Map<int, Category> _categoryCache = {};
  Map<int, Account> _accountCache = {};

  @override
  void initState() {
    super.initState();
    _loadCategories();
    _loadAccounts();
    Future.microtask(() {
      ref.read(recurringProvider.notifier).loadData();
    });
  }

  Future<void> _loadCategories() async {
    final categories = await _categoryRepo.getAll();
    if (mounted) {
      setState(() => _categoryCache = {for (var c in categories) c.id: c});
    }
  }

  Future<void> _loadAccounts() async {
    final accounts = await _accountRepo.getAll();
    if (mounted) {
      setState(() => _accountCache = {for (var a in accounts) a.id: a});
    }
  }

  Future<void> _openAdd([RecurringTransaction? recurring]) async {
    final result = await Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => AddRecurringScreen(recurring: recurring),
      ),
    );
    if (result == true) ref.read(recurringProvider.notifier).loadData();
  }

  Future<void> _recordNow(RecurringTransaction recurring) async {
    final result = await showModalBottomSheet<bool>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => Container(
        decoration: BoxDecoration(
          color: Theme.of(context).scaffoldBackgroundColor,
          borderRadius: const BorderRadius.vertical(top: Radius.circular(20)),
        ),
        child: ConfirmTransactionSheet(recurring: recurring),
      ),
    );
    if (result == true) {
      ref.read(recurringProvider.notifier).loadData();
      ref.read(moneyProvider.notifier).loadData();
    }
  }

  void _openManage() {
    HapticFeedback.lightImpact();
    Navigator.push(
      context,
      MaterialPageRoute(builder: (context) => const RecurringScreen()),
    );
  }

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(recurringProvider);
    final colors = LifeFlowScreenTheme.money(context);
    final active = [...state.activeRecurring]
      ..sort((a, b) {
        final ad = a.nextDueDate, bd = b.nextDueDate;
        if (ad == null && bd == null) return 0;
        if (ad == null) return 1;
        if (bd == null) return -1;
        return ad.compareTo(bd);
      });

    if (state.isLoading && active.isEmpty) {
      return const Center(child: CircularProgressIndicator());
    }

    if (active.isEmpty) {
      return _EmptyRecurring(
        onAdd: () => _openAdd(),
        onManage: state.inactiveRecurring.isEmpty ? null : _openManage,
      );
    }

    return ListView(
      padding: EdgeInsets.fromLTRB(16, 8, 16, 24 + navListBottomSpace(context)),
      children: [
        EntranceMotion(
          style: EntranceStyle.flip,
          child: _RecurringSummary(
            items: active,
            colors: colors,
            paused: state.inactiveRecurring.length,
            onManage: _openManage,
          ),
        ),
        const SizedBox(height: 14),
        for (final (i, r) in active.indexed)
          Padding(
            padding: const EdgeInsets.only(bottom: 10),
            child: EntranceMotion(
              index: i.clamp(0, 5) + 1,
              style: EntranceStyle.fromRight,
              child: _RecurringCard(
                recurring: r,
                category: _categoryCache[r.categoryId],
                account: r.accountId == null
                    ? null
                    : _accountCache[r.accountId],
                colors: colors,
                onTap: () => _openAdd(r),
                onRecord: () => _recordNow(r),
              ),
            ),
          ),
      ],
    );
  }
}

class _RecurringSummary extends StatelessWidget {
  final List<RecurringTransaction> items;
  final LifeFlowScreenColors colors;
  final int paused;
  final VoidCallback onManage;

  const _RecurringSummary({
    required this.items,
    required this.colors,
    required this.paused,
    required this.onManage,
  });

  @override
  Widget build(BuildContext context) {
    final code = CurrencyService.instance.code;
    final curr = Currencies.fromCode(code);
    final t = monthlyRecurringTotals(items, code);
    final net = t.income - t.expense;
    final income = moneyTypeColor(context, TransactionType.income);
    final expense = moneyTypeColor(context, TransactionType.expense);
    String fmt(double v) =>
        '${v < 0 ? '−' : ''}${curr.format(v.abs(), showSymbol: false)}';

    return Container(
      decoration: lifeCardDecoration(context, colors.card),
      clipBehavior: Clip.antiAlias,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          CardHeader(
            icon: Icons.repeat_rounded,
            color: LifeFlowPalette.brandEndOf(context),
            title: 'Every month',
            subtitle:
                '${items.length} active'
                '${paused > 0 ? ' · $paused paused' : ''} · '
                'estimate in $code',
            trailing: TextButton(
              onPressed: onManage,
              style: TextButton.styleFrom(
                visualDensity: VisualDensity.compact,
                padding: const EdgeInsets.symmetric(horizontal: 8),
              ),
              child: const Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text('Manage'),
                  Icon(Icons.chevron_right_rounded, size: 18),
                ],
              ),
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(14, 0, 14, 14),
            child: StatTiles(
              tiles: [
                StatTile('Money in', fmt(t.income), income),
                StatTile('Money out', fmt(t.expense), expense),
                StatTile('Net', fmt(net), net >= 0 ? income : expense),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _RecurringCard extends StatelessWidget {
  final RecurringTransaction recurring;
  final Category? category;
  final Account? account;
  final LifeFlowScreenColors colors;
  final VoidCallback onTap;
  final VoidCallback onRecord;

  const _RecurringCard({
    required this.recurring,
    required this.category,
    required this.account,
    required this.colors,
    required this.onTap,
    required this.onRecord,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final r = recurring;
    final tone = moneyTypeColor(context, r.type);
    final catColor = categoryColorFor(
      id: r.categoryId,
      colorValue: category?.colorValue,
    );
    final curr = Currencies.fromCode(r.currency);
    final next = r.nextDueDate;
    final due = next == null ? null : dueLabel(next, DateTime.now());
    final dueColor = due == null
        ? theme.textTheme.bodySmall?.color
        : switch (due.$2) {
            DueTone.overdue => moneyTypeColor(context, TransactionType.expense),
            DueTone.today || DueTone.soon =>
              isDark
                  ? LifeFlowPalette.darkWarning
                  : LifeFlowPalette.lightWarning,
            DueTone.later => theme.textTheme.bodySmall?.color,
          };
    final amber = isDark
        ? LifeFlowPalette.darkWarning
        : LifeFlowPalette.lightWarning;

    return Pressable(
      child: Material(
        color: colors.card,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(LifeFlowTheme.radius),
          side: BorderSide(color: theme.dividerColor),
        ),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: () {
            HapticFeedback.lightImpact();
            onTap();
          },
          child: Padding(
            padding: const EdgeInsets.fromLTRB(14, 12, 12, 10),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  children: [
                    Container(
                      width: 42,
                      height: 42,
                      decoration: BoxDecoration(
                        color: catColor.withValues(alpha: 0.15),
                        borderRadius: BorderRadius.circular(13),
                      ),
                      child: Icon(
                        category != null
                            ? IconPicker.getIcon(category!.iconKey)
                            : Icons.repeat_rounded,
                        color: catColor,
                        size: 21,
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            r.title,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: theme.textTheme.titleSmall?.copyWith(
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            [
                              recurringFrequencyName(r.frequency),
                              if (category != null) category!.name,
                            ].join(' · '),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: theme.textTheme.bodySmall,
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(width: 8),
                    ConstrainedBox(
                      constraints: const BoxConstraints(maxWidth: 130),
                      child: FittedBox(
                        fit: BoxFit.scaleDown,
                        alignment: Alignment.centerRight,
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Text(
                              r.type == TransactionType.income ? '+' : '−',
                              style: TextStyle(
                                color: tone,
                                fontSize: 16,
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                            const SizedBox(width: 2),
                            CurrencySymbol(
                              r.currency,
                              size: 14,
                              color: tone,
                              fontWeight: FontWeight.w800,
                            ),
                            const SizedBox(width: 3),
                            Text(
                              curr.format(r.amount, showSymbol: false),
                              style: TextStyle(
                                color: tone,
                                fontSize: 16,
                                fontWeight: FontWeight.w800,
                                fontFeatures: const [
                                  FontFeature.tabularFigures(),
                                ],
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 10),
                Row(
                  children: [
                    Icon(Icons.event_rounded, size: 15, color: dueColor),
                    const SizedBox(width: 5),
                    Flexible(
                      child: Text(
                        next == null
                            ? 'No next date'
                            : '${due!.$1} · ${DateFormat('d MMM').format(next)}',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: theme.textTheme.bodySmall?.copyWith(
                          color: dueColor,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                    if (r.requiresConfirmation) ...[
                      const SizedBox(width: 8),
                      Tooltip(
                        message: 'Asks you to confirm before it is added',
                        child: Icon(
                          Icons.pending_actions_rounded,
                          size: 16,
                          color: amber,
                        ),
                      ),
                    ],
                    if (account != null) ...[
                      const SizedBox(width: 8),
                      Container(
                        width: 7,
                        height: 7,
                        decoration: BoxDecoration(
                          color: Color(account!.color),
                          shape: BoxShape.circle,
                        ),
                      ),
                      const SizedBox(width: 4),
                      Flexible(
                        child: Text(
                          account!.name,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: theme.textTheme.bodySmall?.copyWith(
                            fontSize: 11,
                          ),
                        ),
                      ),
                    ],
                    const Spacer(),
                    FilledButton.tonalIcon(
                      onPressed: () {
                        HapticFeedback.mediumImpact();
                        onRecord();
                      },
                      style: FilledButton.styleFrom(
                        backgroundColor: tone.withValues(alpha: 0.14),
                        foregroundColor: tone,
                        minimumSize: const Size(0, 34),
                        padding: const EdgeInsets.symmetric(horizontal: 12),
                        textStyle: const TextStyle(
                          fontSize: 12.5,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                      icon: const Icon(Icons.play_arrow_rounded, size: 18),
                      label: const Text('Record now'),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _EmptyRecurring extends StatelessWidget {
  final VoidCallback onAdd;
  final VoidCallback? onManage;

  const _EmptyRecurring({required this.onAdd, this.onManage});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final accent = LifeFlowPalette.brandEndOf(context);
    return Center(
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(28),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            EntranceMotion(
              style: EntranceStyle.pop,
              child: Container(
                width: 80,
                height: 80,
                decoration: BoxDecoration(
                  color: accent.withValues(alpha: 0.12),
                  shape: BoxShape.circle,
                ),
                child: Icon(Icons.repeat_rounded, size: 38, color: accent),
              ),
            ),
            const SizedBox(height: 14),
            Text(
              'Nothing repeating yet',
              style: theme.textTheme.titleMedium?.copyWith(
                fontWeight: FontWeight.w800,
              ),
            ),
            const SizedBox(height: 4),
            Text(
              'Salary, rent, subscriptions — add them once and LifeFlow '
              'records them for you.',
              textAlign: TextAlign.center,
              style: theme.textTheme.bodySmall,
            ),
            const SizedBox(height: 16),
            FilledButton.icon(
              onPressed: onAdd,
              icon: const Icon(Icons.add_rounded),
              label: const Text('Add recurring'),
            ),
            if (onManage != null)
              TextButton(
                onPressed: onManage,
                child: const Text('See paused ones'),
              ),
          ],
        ),
      ),
    );
  }
}
