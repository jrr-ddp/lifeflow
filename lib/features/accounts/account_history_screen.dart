import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import 'account_balance.dart';

import 'package:lifeflow/app/theme/lifeflow_theme.dart';
import 'package:lifeflow/core/utils/category_colors.dart';
import 'package:lifeflow/core/widgets/currency_symbol.dart';
import 'package:lifeflow/core/widgets/form_section.dart';
import 'package:lifeflow/core/widgets/icon_picker.dart';
import 'package:lifeflow/data/models/account.dart';
import 'package:lifeflow/data/models/currency_model.dart';
import 'package:lifeflow/data/repositories/transaction_repository.dart';
import 'package:lifeflow/data/repositories/transfer_repository.dart';

import '../money/add_transaction_screen.dart';
import 'account_history_controller.dart';
import 'account_history_entry.dart';
import 'accounts_controller.dart';
import 'add_edit_account_screen.dart';
import 'add_transfer_screen.dart';
import 'widgets/account_card.dart';

enum _HistoryFilter { all, inflow, outflow }

/// Time-ordered list of every transaction and transfer leg that touched one
/// account, with a running balance. Reached from the account card, the
/// History button and the account options sheet.
class AccountHistoryScreen extends ConsumerStatefulWidget {
  const AccountHistoryScreen({super.key, required this.account});

  final Account account;

  @override
  ConsumerState<AccountHistoryScreen> createState() =>
      _AccountHistoryScreenState();
}

class _AccountHistoryScreenState extends ConsumerState<AccountHistoryScreen> {
  _HistoryFilter _filter = _HistoryFilter.all;
  final _search = TextEditingController();
  String _query = '';

  Account get _account => widget.account;
  bool get _isCard => _account.type == AccountType.creditCard;

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final colors = LifeFlowScreenTheme.accounts(context);
    final async = ref.watch(accountHistoryProvider(_account.id));

    return Scaffold(
      backgroundColor: colors.body,
      appBar: AppBar(
        backgroundColor: colors.header,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        scrolledUnderElevation: 0,
        title: Text(
          '${_account.name} · History',
          overflow: TextOverflow.ellipsis,
        ),
      ),
      body: async.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (e, _) => Center(
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Text(
              'Could not load history.\n$e',
              textAlign: TextAlign.center,
            ),
          ),
        ),
        data: (entries) => _buildContent(context, colors, entries),
      ),
    );
  }

  Widget _buildContent(
    BuildContext context,
    LifeFlowScreenColors colors,
    List<AccountHistoryEntry> entries,
  ) {
    // Totals always come from the full list, not the current filter.
    double totalIn = 0;
    double totalOut = 0;
    for (final e in entries) {
      if (e.kind == AccountHistoryKind.opening || !e.countedInBalance) {
        continue;
      }
      if (e.isInflow) {
        totalIn += e.amount;
      } else {
        totalOut += e.amount;
      }
    }
    final current =
        entries
            .where((e) => e.runningBalance != null)
            .firstOrNull
            ?.runningBalance ??
        _account.initialBalance;

    final filtered = entries.where(_matches).toList();

    return RefreshIndicator(
      onRefresh: () async =>
          ref.invalidate(accountHistoryProvider(_account.id)),
      child: ListView(
        keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
        padding: const EdgeInsets.fromLTRB(16, 12, 16, 40),
        children: [
          _Header(
            account: _account,
            current: current,
            totalIn: totalIn,
            totalOut: totalOut,
            count: entries
                .where((e) => e.kind != AccountHistoryKind.opening)
                .length,
          ),
          const SizedBox(height: 16),
          _SearchBox(
            controller: _search,
            colors: colors,
            onChanged: (v) => setState(() => _query = v.trim().toLowerCase()),
          ),
          const SizedBox(height: 10),
          FormToggle<_HistoryFilter>(
            colors: colors,
            selected: _filter,
            onChanged: (f) {
              HapticFeedback.selectionClick();
              setState(() => _filter = f);
            },
            options: [
              const FormToggleOption(
                value: _HistoryFilter.all,
                label: 'All',
                icon: Icons.list_rounded,
              ),
              FormToggleOption(
                value: _HistoryFilter.inflow,
                label: _isCard ? 'Payments' : 'In',
                icon: Icons.south_west_rounded,
                color: _inColor(context),
              ),
              FormToggleOption(
                value: _HistoryFilter.outflow,
                label: _isCard ? 'Charges' : 'Out',
                icon: Icons.north_east_rounded,
                color: _outColor(context),
              ),
            ],
          ),
          const SizedBox(height: 4),
          if (filtered.isEmpty)
            _buildEmpty(context, hasAny: entries.isNotEmpty)
          else
            ..._buildMonths(context, colors, filtered),
        ],
      ),
    );
  }

  bool _matches(AccountHistoryEntry e) {
    final byFilter = switch (_filter) {
      _HistoryFilter.all => true,
      _HistoryFilter.inflow =>
        e.kind != AccountHistoryKind.opening && e.isInflow,
      _HistoryFilter.outflow =>
        e.kind != AccountHistoryKind.opening && !e.isInflow,
    };
    if (!byFilter) return false;
    if (_query.isEmpty) return true;
    final haystack = [
      e.title,
      e.note ?? '',
      e.counterpartyName ?? '',
      e.amount.toStringAsFixed(2),
    ].join(' ').toLowerCase();
    return haystack.contains(_query);
  }

  Color _inColor(BuildContext context) =>
      Theme.of(context).brightness == Brightness.dark
      ? LifeFlowPalette.darkSuccess
      : LifeFlowPalette.lightSuccess;

  Color _outColor(BuildContext context) =>
      Theme.of(context).brightness == Brightness.dark
      ? LifeFlowPalette.darkDanger
      : LifeFlowPalette.lightDanger;

  // ─── Month groups ───────────────────────────────────────────────────────

  List<Widget> _buildMonths(
    BuildContext context,
    LifeFlowScreenColors colors,
    List<AccountHistoryEntry> entries,
  ) {
    final groups = <String, List<AccountHistoryEntry>>{};
    final fmt = DateFormat('MMMM yyyy');
    for (final e in entries) {
      final key = e.kind == AccountHistoryKind.opening
          ? 'Opening'
          : fmt.format(e.date);
      (groups[key] ??= []).add(e);
    }

    double sum(List<AccountHistoryEntry> items, {required bool inflow}) => items
        .where((e) => e.countedInBalance && e.isInflow == inflow)
        .fold(0.0, (s, e) => s + e.amount);

    return [
      for (final MapEntry(key: month, value: items) in groups.entries) ...[
        _MonthHeader(
          title: month,
          currency: _account.currency,
          moneyIn: month == 'Opening' ? 0 : sum(items, inflow: true),
          moneyOut: month == 'Opening' ? 0 : sum(items, inflow: false),
          inColor: _inColor(context),
          outColor: _outColor(context),
        ),
        Container(
          clipBehavior: Clip.antiAlias,
          decoration: BoxDecoration(
            color: colors.card,
            borderRadius: BorderRadius.circular(LifeFlowTheme.radius),
            border: Border.all(color: Theme.of(context).dividerColor),
          ),
          child: Material(
            type: MaterialType.transparency,
            child: Column(
              children: [
                for (var i = 0; i < items.length; i++) ...[
                  if (i > 0)
                    Divider(
                      height: 1,
                      indent: 64,
                      color: Theme.of(context).dividerColor,
                    ),
                  _buildRow(context, items[i]),
                ],
              ],
            ),
          ),
        ),
      ],
    ];
  }

  Widget _buildRow(BuildContext context, AccountHistoryEntry e) {
    final theme = Theme.of(context);
    final muted = theme.textTheme.bodySmall?.color;
    final isOpening = e.kind == AccountHistoryKind.opening;
    final amountColor = isOpening
        ? muted
        : (e.isInflow ? _inColor(context) : _outColor(context));

    // Icon: the category for transactions, the account colour for transfers.
    final Color badge;
    final IconData icon;
    if (e.categoryId != null) {
      badge = categoryColorFor(
        id: e.categoryId!,
        colorValue: e.categoryColorValue,
      );
      icon = e.categoryIconKey != null
          ? IconPicker.getIcon(e.categoryIconKey!)
          : (e.isInflow ? Icons.south_west_rounded : Icons.north_east_rounded);
    } else if (e.isTransfer) {
      badge = Color(_account.color);
      icon = e.kind == AccountHistoryKind.transferIn
          ? Icons.call_received_rounded
          : Icons.call_made_rounded;
    } else {
      badge = muted ?? Colors.grey;
      icon = Icons.flag_outlined;
    }

    final subtitle = [
      if (isOpening)
        'Added ${DateFormat('d MMM yyyy').format(e.date)}'
      else
        DateFormat('EEE, d MMM').format(e.date),
      if (e.note != null) e.note!,
    ].join(' · ');

    final sign = isOpening ? '' : (e.isInflow ? '+' : '−');
    final amountStyle = theme.textTheme.bodyMedium?.copyWith(
      fontWeight: FontWeight.w800,
      color: amountColor,
    );

    final row = InkWell(
      onTap: () => _openEntry(e),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(12, 12, 14, 12),
        child: Row(
          children: [
            Container(
              width: 40,
              height: 40,
              decoration: BoxDecoration(
                color: badge.withValues(alpha: 0.14),
                borderRadius: BorderRadius.circular(12),
              ),
              child: Icon(icon, color: badge, size: 20),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    e.title,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: theme.textTheme.bodyMedium?.copyWith(
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    subtitle,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: theme.textTheme.bodySmall,
                  ),
                  if (!e.countedInBalance) ...[
                    const SizedBox(height: 4),
                    _ExcludedPill(reason: e.exclusion),
                  ],
                ],
              ),
            ),
            const SizedBox(width: 10),
            Column(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    if (sign.isNotEmpty) Text(sign, style: amountStyle),
                    MoneyText(e.currency, e.amount, style: amountStyle),
                  ],
                ),
                if (e.runningBalance != null) ...[
                  const SizedBox(height: 2),
                  Text(
                    _isCard
                        ? '${cardBalanceLabel(e.runningBalance!).$1} '
                              '${Currencies.fromCode(_account.currency).format(cardBalanceLabel(e.runningBalance!).$2, showSymbol: false)}'
                        : 'Bal '
                              '${Currencies.fromCode(_account.currency).format(e.runningBalance!, showSymbol: false)}',
                    style: theme.textTheme.bodySmall?.copyWith(fontSize: 11),
                  ),
                ],
              ],
            ),
          ],
        ),
      ),
    );

    return e.countedInBalance ? row : Opacity(opacity: 0.6, child: row);
  }

  // ─── Navigation ─────────────────────────────────────────────────────────

  Future<void> _openEntry(AccountHistoryEntry e) async {
    HapticFeedback.selectionClick();
    bool? changed;

    switch (e.source) {
      case AccountHistorySource.opening:
        changed = await Navigator.push<bool>(
          context,
          MaterialPageRoute(
            builder: (_) => AddEditAccountScreen(account: _account),
          ),
        );
      case AccountHistorySource.transaction:
        final txn = await TransactionRepository().getById(e.sourceId);
        if (!mounted) return;
        if (txn == null) return _notFound('transaction');
        changed = await Navigator.push<bool>(
          context,
          MaterialPageRoute(
            builder: (_) => AddTransactionScreen(transaction: txn),
          ),
        );
      case AccountHistorySource.transfer:
        final tr = await TransferRepository().getById(e.sourceId);
        if (!mounted) return;
        if (tr == null) return _notFound('transfer');
        changed = await Navigator.push<bool>(
          context,
          MaterialPageRoute(builder: (_) => AddTransferScreen(transfer: tr)),
        );
    }

    if (changed == true && mounted) {
      ref.invalidate(accountHistoryProvider(_account.id));
      ref.read(accountsProvider.notifier).loadData();
    }
  }

  void _notFound(String what) {
    ScaffoldMessenger.of(
      context,
    ).showSnackBar(SnackBar(content: Text('This $what no longer exists.')));
    ref.invalidate(accountHistoryProvider(_account.id));
  }

  Widget _buildEmpty(BuildContext context, {required bool hasAny}) {
    final theme = Theme.of(context);
    return Padding(
      padding: const EdgeInsets.only(top: 48),
      child: Column(
        children: [
          Icon(
            hasAny ? Icons.search_off_rounded : Icons.receipt_long_outlined,
            size: 56,
            color: theme.colorScheme.primary.withValues(alpha: 0.35),
          ),
          const SizedBox(height: 12),
          Text(
            hasAny ? 'Nothing matches' : 'No activity yet',
            style: theme.textTheme.titleMedium,
          ),
          const SizedBox(height: 4),
          Text(
            hasAny
                ? 'Try another word or filter.'
                : 'Transactions and transfers for this account will show '
                      'here.',
            textAlign: TextAlign.center,
            style: theme.textTheme.bodySmall,
          ),
        ],
      ),
    );
  }
}

// ─── Header in the account's colour ─────────────────────────────────────────

class _Header extends StatelessWidget {
  final Account account;
  final double current;
  final double totalIn;
  final double totalOut;
  final int count;

  const _Header({
    required this.account,
    required this.current,
    required this.totalIn,
    required this.totalOut,
    required this.count,
  });

  @override
  Widget build(BuildContext context) {
    final base = Color(account.color);
    final isCard = account.type == AccountType.creditCard;
    const white70 = Color(0xB3FFFFFF);

    return Container(
      padding: const EdgeInsets.fromLTRB(18, 16, 18, 16),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(LifeFlowTheme.radius + 4),
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [base, Color.lerp(base, Colors.black, 0.38)!],
        ),
        boxShadow: [
          BoxShadow(
            color: base.withValues(alpha: 0.30),
            blurRadius: 18,
            offset: const Offset(0, 8),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 34,
                height: 34,
                decoration: BoxDecoration(
                  color: Colors.white.withValues(alpha: 0.18),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Icon(
                  IconPicker.getIcon(account.iconKey),
                  color: Colors.white,
                  size: 19,
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      account.name,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        color: Colors.white,
                        fontWeight: FontWeight.w700,
                        fontSize: 15,
                      ),
                    ),
                    Text(
                      '${accountTypeLabel(account.type)} · $count '
                      '${count == 1 ? 'entry' : 'entries'}',
                      style: const TextStyle(color: white70, fontSize: 12),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          Text(
            !isCard
                ? 'Current balance'
                : current < 0
                ? 'In credit'
                : 'Currently owed',
            style: const TextStyle(color: white70, fontSize: 12),
          ),
          const SizedBox(height: 2),
          FittedBox(
            fit: BoxFit.scaleDown,
            alignment: Alignment.centerLeft,
            child: MoneyText(
              account.currency,
              isCard ? cardBalanceLabel(current).$2 : current,
              signed: !isCard,
              animate: true,
              style: const TextStyle(
                color: Colors.white,
                fontSize: 28,
                fontWeight: FontWeight.w800,
              ),
            ),
          ),
          const SizedBox(height: 14),
          Row(
            children: [
              Expanded(
                child: _HeaderStat(
                  label: isCard ? 'Payments' : 'Money in',
                  icon: Icons.south_west_rounded,
                  currency: account.currency,
                  value: totalIn,
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: _HeaderStat(
                  label: isCard ? 'Charges' : 'Money out',
                  icon: Icons.north_east_rounded,
                  currency: account.currency,
                  value: totalOut,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _HeaderStat extends StatelessWidget {
  final String label;
  final IconData icon;
  final String currency;
  final double value;

  const _HeaderStat({
    required this.label,
    required this.icon,
    required this.currency,
    required this.value,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.fromLTRB(10, 8, 10, 9),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.14),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(icon, size: 13, color: Colors.white),
              const SizedBox(width: 4),
              Flexible(
                child: Text(
                  label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    color: Color(0xD9FFFFFF),
                    fontSize: 11.5,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 2),
          FittedBox(
            fit: BoxFit.scaleDown,
            alignment: Alignment.centerLeft,
            child: MoneyText(
              currency,
              value,
              style: const TextStyle(
                color: Colors.white,
                fontWeight: FontWeight.w700,
                fontSize: 15,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

// ─── Small parts ────────────────────────────────────────────────────────────

class _SearchBox extends StatelessWidget {
  final TextEditingController controller;
  final LifeFlowScreenColors colors;
  final ValueChanged<String> onChanged;

  const _SearchBox({
    required this.controller,
    required this.colors,
    required this.onChanged,
  });

  @override
  Widget build(BuildContext context) {
    return TextField(
      controller: controller,
      onChanged: onChanged,
      textInputAction: TextInputAction.search,
      decoration: InputDecoration(
        hintText: 'Search category, note or amount',
        prefixIcon: const Icon(Icons.search_rounded),
        suffixIcon: ValueListenableBuilder<TextEditingValue>(
          valueListenable: controller,
          builder: (context, v, _) => v.text.isEmpty
              ? const SizedBox.shrink()
              : IconButton(
                  tooltip: 'Clear',
                  icon: const Icon(Icons.close_rounded),
                  onPressed: () {
                    controller.clear();
                    onChanged('');
                  },
                ),
        ),
        filled: true,
        fillColor: colors.card,
        isDense: true,
        contentPadding: const EdgeInsets.symmetric(vertical: 12),
      ),
    );
  }
}

class _MonthHeader extends StatelessWidget {
  final String title;
  final String currency;
  final double moneyIn;
  final double moneyOut;
  final Color inColor;
  final Color outColor;

  const _MonthHeader({
    required this.title,
    required this.currency,
    required this.moneyIn,
    required this.moneyOut,
    required this.inColor,
    required this.outColor,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final small = theme.textTheme.bodySmall?.copyWith(
      fontWeight: FontWeight.w700,
    );
    return Padding(
      padding: const EdgeInsets.fromLTRB(4, 18, 4, 8),
      child: Row(
        children: [
          Expanded(
            child: Text(
              title,
              style: theme.textTheme.titleSmall?.copyWith(
                fontWeight: FontWeight.w800,
              ),
            ),
          ),
          if (moneyIn > 0) ...[
            Text('+', style: small?.copyWith(color: inColor)),
            MoneyText(
              currency,
              moneyIn,
              decimals: 0,
              style: small?.copyWith(color: inColor),
            ),
          ],
          if (moneyIn > 0 && moneyOut > 0) const SizedBox(width: 10),
          if (moneyOut > 0) ...[
            Text('−', style: small?.copyWith(color: outColor)),
            MoneyText(
              currency,
              moneyOut,
              decimals: 0,
              style: small?.copyWith(color: outColor),
            ),
          ],
        ],
      ),
    );
  }
}

class _ExcludedPill extends StatelessWidget {
  final AccountHistoryExclusion? reason;

  const _ExcludedPill({required this.reason});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final text = switch (reason) {
      AccountHistoryExclusion.pending => 'Pending — not in balance',
      AccountHistoryExclusion.otherCurrency =>
        'Other currency — not in balance',
      AccountHistoryExclusion.notApplicable => 'Not applied to balance',
      null => 'Not in balance',
    };
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
      decoration: BoxDecoration(
        color: theme.colorScheme.surfaceContainerHighest,
        borderRadius: BorderRadius.circular(6),
      ),
      child: Text(
        text,
        style: theme.textTheme.bodySmall?.copyWith(fontSize: 10.5),
      ),
    );
  }
}
