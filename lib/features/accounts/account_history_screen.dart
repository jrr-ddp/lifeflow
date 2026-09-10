import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';

import 'package:lifeflow/app/theme/lifeflow_theme.dart';
import 'package:lifeflow/core/widgets/currency_symbol.dart';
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

enum _HistoryFilter { all, inflow, outflow }

/// Time-ordered list of every transaction and transfer leg that touched one
/// account, with a running balance. Reached from the account long-press menu
/// and by tapping an account's balance on the Accounts screen.
class AccountHistoryScreen extends ConsumerStatefulWidget {
  const AccountHistoryScreen({super.key, required this.account});

  final Account account;

  @override
  ConsumerState<AccountHistoryScreen> createState() =>
      _AccountHistoryScreenState();
}

class _AccountHistoryScreenState extends ConsumerState<AccountHistoryScreen> {
  _HistoryFilter _filter = _HistoryFilter.all;

  bool get _isCard => widget.account.type == AccountType.creditCard;

  @override
  Widget build(BuildContext context) {
    final colors = LifeFlowScreenTheme.accounts(context);
    final async = ref.watch(accountHistoryProvider(widget.account.id));

    return Scaffold(
      backgroundColor: colors.body,
      appBar: AppBar(
        backgroundColor: colors.header,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        scrolledUnderElevation: 0,
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              widget.account.name,
              style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w600),
              overflow: TextOverflow.ellipsis,
            ),
            Text(
              'History',
              style: TextStyle(
                fontSize: 12,
                color: Theme.of(context).textTheme.bodySmall?.color,
              ),
            ),
          ],
        ),
      ),
      body: async.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (e, _) => Center(
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Text('Could not load history.\n$e',
                textAlign: TextAlign.center),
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
    // Totals are always computed from the full list, not the current filter.
    double totalIn = 0;
    double totalOut = 0;
    for (final e in entries) {
      if (e.kind == AccountHistoryKind.opening) continue;
      if (!e.countedInBalance) continue;
      if (e.isInflow) {
        totalIn += e.amount;
      } else {
        totalOut += e.amount;
      }
    }
    final current = entries
            .firstWhere(
              (e) => e.runningBalance != null,
              orElse: () => AccountHistoryEntry(
                date: DateTime.now(),
                kind: AccountHistoryKind.opening,
                source: AccountHistorySource.opening,
                sourceId: -1,
                title: '',
                currency: widget.account.currency,
                amount: 0,
                isInflow: true,
                signedDelta: 0,
                countedInBalance: true,
                runningBalance: _isCard ? 0 : widget.account.initialBalance,
              ),
            )
            .runningBalance ??
        (_isCard ? 0 : widget.account.initialBalance);

    final filtered = entries.where(_matchesFilter).toList();

    return RefreshIndicator(
      onRefresh: () async =>
          ref.invalidate(accountHistoryProvider(widget.account.id)),
      child: ListView(
        padding: const EdgeInsets.fromLTRB(16, 16, 16, 96),
        children: [
          _buildSummary(context, colors, current, totalIn, totalOut),
          const SizedBox(height: 16),
          _buildFilterChips(context),
          const SizedBox(height: 8),
          if (filtered.isEmpty)
            _buildEmpty(context)
          else
            ..._buildGroupedRows(context, colors, filtered),
        ],
      ),
    );
  }

  bool _matchesFilter(AccountHistoryEntry e) {
    switch (_filter) {
      case _HistoryFilter.all:
        return true;
      case _HistoryFilter.inflow:
        return e.kind != AccountHistoryKind.opening && e.isInflow;
      case _HistoryFilter.outflow:
        return e.kind != AccountHistoryKind.opening && !e.isInflow;
    }
  }

  // ─── Summary card ────────────────────────────────────────────────────────

  Widget _buildSummary(
    BuildContext context,
    LifeFlowScreenColors colors,
    double current,
    double totalIn,
    double totalOut,
  ) {
    final cur = Currencies.fromCode(widget.account.currency);
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: colors.card,
        borderRadius: BorderRadius.circular(LifeFlowTheme.radius),
        border: Border.all(color: Theme.of(context).dividerColor),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: isDark ? 0.12 : 0.04),
            blurRadius: 16,
            offset: const Offset(0, 6),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            _isCard ? 'Currently owed' : 'Current balance',
            style: Theme.of(context).textTheme.bodySmall,
          ),
          const SizedBox(height: 4),
          MoneyText(
            widget.account.currency,
            current,
            signed: true,
            style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                  fontWeight: FontWeight.w700,
                  color: _figureColor(context, current),
                ),
          ),
          const SizedBox(height: 14),
          Row(
            children: [
              Expanded(
                child: _summaryStat(
                  context,
                  label: 'Total in',
                  value: totalIn,
                  currency: cur,
                  color: isDark
                      ? LifeFlowPalette.darkSuccess
                      : LifeFlowPalette.lightSuccess,
                  icon: Icons.south_west,
                ),
              ),
              Container(width: 1, height: 34, color: Theme.of(context).dividerColor),
              Expanded(
                child: _summaryStat(
                  context,
                  label: 'Total out',
                  value: totalOut,
                  currency: cur,
                  color: isDark
                      ? LifeFlowPalette.darkDanger
                      : LifeFlowPalette.lightDanger,
                  icon: Icons.north_east,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _summaryStat(
    BuildContext context, {
    required String label,
    required double value,
    required Currency currency,
    required Color color,
    required IconData icon,
  }) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 10),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(icon, size: 13, color: color),
              const SizedBox(width: 4),
              Text(label, style: Theme.of(context).textTheme.bodySmall),
            ],
          ),
          const SizedBox(height: 2),
          MoneyText(
            currency.code,
            value,
            style: Theme.of(context)
                .textTheme
                .titleSmall
                ?.copyWith(fontWeight: FontWeight.w600, color: color),
          ),
        ],
      ),
    );
  }

  Color? _figureColor(BuildContext context, double figure) {
    if (_isCard && figure > 0) return Theme.of(context).colorScheme.error;
    if (!_isCard && figure < 0) return Theme.of(context).colorScheme.error;
    return null;
  }

  // ─── Filter chips ───────────────────────────────────────────────────────

  Widget _buildFilterChips(BuildContext context) {
    Widget chip(String label, _HistoryFilter value) {
      final selected = _filter == value;
      return Padding(
        padding: const EdgeInsets.only(right: 8),
        child: ChoiceChip(
          label: Text(label),
          selected: selected,
          onSelected: (_) {
            HapticFeedback.selectionClick();
            setState(() => _filter = value);
          },
        ),
      );
    }

    return Row(
      children: [
        chip('All', _HistoryFilter.all),
        chip('In', _HistoryFilter.inflow),
        chip('Out', _HistoryFilter.outflow),
      ],
    );
  }

  // ─── Rows ───────────────────────────────────────────────────────────────

  List<Widget> _buildGroupedRows(
    BuildContext context,
    LifeFlowScreenColors colors,
    List<AccountHistoryEntry> entries,
  ) {
    final rows = <Widget>[];
    String? currentGroup;
    final groupFmt = DateFormat('MMMM yyyy');

    for (final e in entries) {
      final group = e.kind == AccountHistoryKind.opening
          ? 'Opening'
          : groupFmt.format(e.date);
      if (group != currentGroup) {
        currentGroup = group;
        rows.add(Padding(
          padding: const EdgeInsets.fromLTRB(4, 16, 4, 8),
          child: Text(
            group,
            style: Theme.of(context)
                .textTheme
                .labelMedium
                ?.copyWith(fontWeight: FontWeight.w700),
          ),
        ));
      }
      rows.add(_buildRow(context, colors, e));
    }
    return rows;
  }

  Widget _buildRow(
    BuildContext context,
    LifeFlowScreenColors colors,
    AccountHistoryEntry e,
  ) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final accent = _rowAccent(context, e);
    final cur = Currencies.fromCode(e.currency);
    final muted = Theme.of(context).textTheme.bodySmall?.color;

    final tile = Container(
      margin: const EdgeInsets.only(top: 6),
      decoration: BoxDecoration(
        color: colors.card,
        borderRadius: BorderRadius.circular(LifeFlowTheme.radius),
        border: Border.all(color: Theme.of(context).dividerColor),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: isDark ? 0.10 : 0.03),
            blurRadius: 12,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Material(
        type: MaterialType.transparency,
        child: ListTile(
        contentPadding:
            const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
        onTap: () => _openEntry(e),
        leading: Container(
          width: 40,
          height: 40,
          decoration: BoxDecoration(
            color: accent.withValues(alpha: 0.14),
            borderRadius: BorderRadius.circular(12),
          ),
          child: Icon(_rowIcon(e), color: accent, size: 20),
        ),
        title: Text(
          e.title,
          style: Theme.of(context).textTheme.labelLarge,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
        ),
        subtitle: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const SizedBox(height: 2),
            Text(
              DateFormat('d MMM yyyy').format(e.date),
              style: Theme.of(context).textTheme.bodySmall,
            ),
            if (e.note != null) ...[
              const SizedBox(height: 1),
              Text(
                e.note!,
                style: Theme.of(context).textTheme.bodySmall,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
            ],
            if (!e.countedInBalance) ...[
              const SizedBox(height: 4),
              _excludedPill(context, e.exclusion),
            ],
          ],
        ),
        trailing: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          crossAxisAlignment: CrossAxisAlignment.end,
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              _directionLabel(e),
              style: TextStyle(
                fontSize: 9,
                letterSpacing: 0.5,
                fontWeight: FontWeight.w700,
                color: muted,
              ),
            ),
            const SizedBox(height: 2),
            MoneyText(
              e.currency,
              e.amount,
              style: Theme.of(context).textTheme.labelLarge?.copyWith(
                    fontWeight: FontWeight.w700,
                    color: e.kind == AccountHistoryKind.opening ? muted : accent,
                  ),
            ),
            const SizedBox(height: 2),
            Text(
              e.runningBalance != null
                  ? '${_isCard ? 'Owed' : 'Bal'} '
                      '${cur.format(e.runningBalance!, showSymbol: false)}'
                  : '—',
              style: TextStyle(fontSize: 10, color: muted),
            ),
          ],
        ),
      ),
      ),
    );

    return e.countedInBalance ? tile : Opacity(opacity: 0.55, child: tile);
  }

  Widget _excludedPill(BuildContext context, AccountHistoryExclusion? reason) {
    final text = switch (reason) {
      AccountHistoryExclusion.pending => 'Pending — not in balance',
      AccountHistoryExclusion.otherCurrency => 'Other currency — not in balance',
      AccountHistoryExclusion.notApplicable => 'Not applied to balance',
      null => 'Not in balance',
    };
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
      decoration: BoxDecoration(
        color: Theme.of(context).colorScheme.surfaceContainerHighest,
        borderRadius: BorderRadius.circular(6),
        border: Border.all(color: Theme.of(context).dividerColor),
      ),
      child: Text(
        text,
        style: TextStyle(
          fontSize: 10,
          color: Theme.of(context).textTheme.bodySmall?.color,
        ),
      ),
    );
  }

  Color _rowAccent(BuildContext context, AccountHistoryEntry e) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    if (e.kind == AccountHistoryKind.opening) {
      return Theme.of(context).textTheme.bodySmall?.color ?? Colors.grey;
    }
    if (e.isInflow) {
      return isDark
          ? LifeFlowPalette.darkSuccess
          : LifeFlowPalette.lightSuccess;
    }
    return isDark ? LifeFlowPalette.darkDanger : LifeFlowPalette.lightDanger;
  }

  IconData _rowIcon(AccountHistoryEntry e) {
    switch (e.kind) {
      case AccountHistoryKind.opening:
        return Icons.flag_outlined;
      case AccountHistoryKind.income:
        return Icons.arrow_downward;
      case AccountHistoryKind.expense:
        return Icons.arrow_upward;
      case AccountHistoryKind.transferIn:
        return Icons.call_received;
      case AccountHistoryKind.transferOut:
        return Icons.call_made;
    }
  }

  String _directionLabel(AccountHistoryEntry e) {
    switch (e.kind) {
      case AccountHistoryKind.opening:
        return 'START';
      case AccountHistoryKind.income:
        return 'IN';
      case AccountHistoryKind.expense:
        return _isCard ? 'CHARGE' : 'OUT';
      case AccountHistoryKind.transferIn:
        return _isCard ? 'PAYMENT' : 'IN';
      case AccountHistoryKind.transferOut:
        return 'OUT';
    }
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
            builder: (_) => AddEditAccountScreen(account: widget.account),
          ),
        );
        break;
      case AccountHistorySource.transaction:
        final txn = await TransactionRepository().getById(e.sourceId);
        if (!mounted) return;
        if (txn == null) {
          _notFound('transaction');
          return;
        }
        changed = await Navigator.push<bool>(
          context,
          MaterialPageRoute(
            builder: (_) => AddTransactionScreen(transaction: txn),
          ),
        );
        break;
      case AccountHistorySource.transfer:
        final tr = await TransferRepository().getById(e.sourceId);
        if (!mounted) return;
        if (tr == null) {
          _notFound('transfer');
          return;
        }
        changed = await Navigator.push<bool>(
          context,
          MaterialPageRoute(builder: (_) => AddTransferScreen(transfer: tr)),
        );
        break;
    }

    if (changed == true && mounted) {
      ref.invalidate(accountHistoryProvider(widget.account.id));
      ref.read(accountsProvider.notifier).loadData();
    }
  }

  void _notFound(String what) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text('This $what no longer exists.')),
    );
    ref.invalidate(accountHistoryProvider(widget.account.id));
  }

  // ─── Empty state ────────────────────────────────────────────────────────

  Widget _buildEmpty(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(top: 64),
      child: Column(
        children: [
          Icon(
            Icons.receipt_long_outlined,
            size: 56,
            color: Theme.of(context)
                .colorScheme
                .primary
                .withValues(alpha: 0.35),
          ),
          const SizedBox(height: 12),
          Text(
            _filter == _HistoryFilter.all
                ? 'No activity yet'
                : 'Nothing matches this filter',
            style: Theme.of(context).textTheme.titleMedium,
          ),
          const SizedBox(height: 4),
          Text(
            'Transactions and transfers for this account will show here.',
            textAlign: TextAlign.center,
            style: Theme.of(context).textTheme.bodySmall,
          ),
        ],
      ),
    );
  }
}
