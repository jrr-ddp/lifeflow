import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lifeflow/app/theme/lifeflow_theme.dart';
import 'package:lifeflow/core/config/premium_config.dart';
import 'package:lifeflow/core/utils/error_handler.dart';
import 'package:lifeflow/core/widgets/icon_picker.dart';
import 'package:lifeflow/core/widgets/lifeflow_fab.dart';
import 'package:lifeflow/core/widgets/currency_symbol.dart';
import 'package:lifeflow/core/widgets/premium_gate.dart';
import 'package:lifeflow/data/models/account.dart';
import 'package:lifeflow/providers/premium_status_provider.dart';
import 'package:lifeflow/services/currency_service.dart';
import 'account_history_screen.dart';
import 'accounts_controller.dart';
import 'add_edit_account_screen.dart';
import 'add_transfer_screen.dart';

class AccountsScreen extends ConsumerStatefulWidget {
  const AccountsScreen({super.key});

  @override
  ConsumerState<AccountsScreen> createState() => _AccountsScreenState();
}

class _AccountsScreenState extends ConsumerState<AccountsScreen> {
  @override
  void initState() {
    super.initState();
    Future.microtask(() => ref.read(accountsProvider.notifier).loadData());
  }

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(accountsProvider);
    final colors = LifeFlowScreenTheme.accounts(context);
    final currencyCode = CurrencyService.instance.code;

    return Scaffold(
      backgroundColor: colors.body,
      appBar: AppBar(
        backgroundColor: colors.header,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        scrolledUnderElevation: 0,
        title: const Text('My Accounts'),
        actions: [
          IconButton(
            icon: const Icon(Icons.swap_horiz),
            tooltip: 'New Transfer',
            onPressed: state.accounts.length >= 2
                ? () => _openTransfer(context)
                : null,
          ),
        ],
      ),
      body: state.isLoading
          ? const Center(child: CircularProgressIndicator())
          : state.accounts.isEmpty
              ? _buildEmptyState(context)
              : RefreshIndicator(
                  onRefresh: () =>
                      ref.read(accountsProvider.notifier).loadData(),
                  child: ListView(
                    padding: const EdgeInsets.all(16),
                    children: [
                      _buildNetWorthCard(context, state, currencyCode),
                      const SizedBox(height: 16),
                      ...state.accounts.map(
                        (account) => Padding(
                          padding: const EdgeInsets.only(bottom: 10),
                          child: _buildAccountCard(context, account, state),
                        ),
                      ),
                      const SizedBox(height: 80),
                    ],
                  ),
                ),
      floatingActionButton: PremiumLimitGate(
        featureName: 'accounts',
        currentCount: state.accounts.length,
        freeLimit: PremiumConfig.freeAccountLimit,
        child: LifeFlowFab(
          icon: Icons.add,
          label: 'Add Account',
          onPressed: () async {
            final result = await Navigator.push<bool>(
              context,
              MaterialPageRoute(builder: (_) => const AddEditAccountScreen()),
            );
            if (result == true) {
              ref.read(accountsProvider.notifier).loadData();
            }
          },
        ),
      ),
    );
  }

  // ─── Net worth summary card ──────────────────────────────────────────────

  Widget _buildNetWorthCard(
    BuildContext context,
    AccountsState state,
    String currencyCode,
  ) {
    final colorScheme = Theme.of(context).colorScheme;

    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: [
            colorScheme.primary,
            colorScheme.primary.withValues(alpha: 0.75),
          ],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(LifeFlowTheme.radius),
        boxShadow: [
          BoxShadow(
            color: colorScheme.primary.withValues(alpha: 0.25),
            blurRadius: 12,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: state.isMultiCurrency
          ? _buildMultiCurrencyNetWorth(context, state)
          : _buildSingleCurrencyNetWorth(context, state, currencyCode),
    );
  }

  Widget _buildSingleCurrencyNetWorth(
    BuildContext context,
    AccountsState state,
    String currencyCode,
  ) {
    final netWorth = state.netWorth;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          'Net Worth',
          style: TextStyle(
            color: Colors.white70,
            fontSize: 13,
            fontWeight: FontWeight.w500,
          ),
        ),
        const SizedBox(height: 4),
        MoneyText(
          currencyCode,
          netWorth,
          signed: true,
          style: const TextStyle(
            color: Colors.white,
            fontSize: 28,
            fontWeight: FontWeight.w700,
            letterSpacing: -0.5,
          ),
        ),
        const SizedBox(height: 16),
        Row(
          children: [
            Expanded(
              child: _buildNetWorthStat(
                label: 'Total Assets',
                value: state.totalAssets,
                currencyCode: currencyCode,
                icon: Icons.trending_up,
              ),
            ),
            Container(width: 1, height: 40, color: Colors.white24),
            Expanded(
              child: _buildNetWorthStat(
                label: 'Total Debt',
                value: state.totalDebt,
                currencyCode: currencyCode,
                icon: Icons.credit_card,
                isDebt: true,
              ),
            ),
          ],
        ),
      ],
    );
  }

  Widget _buildMultiCurrencyNetWorth(
    BuildContext context,
    AccountsState state,
  ) {
    final netWorthByCur = state.netWorthByCurrency;
    final assetsByCur = state.totalAssetsByCurrency;
    final debtByCur = state.totalDebtByCurrency;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            const Text(
              'Net Worth',
              style: TextStyle(
                color: Colors.white70,
                fontSize: 13,
                fontWeight: FontWeight.w500,
              ),
            ),
            const SizedBox(width: 8),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
              decoration: BoxDecoration(
                color: Colors.white24,
                borderRadius: BorderRadius.circular(99),
              ),
              child: const Text(
                'Multi-currency',
                style: TextStyle(color: Colors.white70, fontSize: 10),
              ),
            ),
          ],
        ),
        const SizedBox(height: 12),
        ...netWorthByCur.entries.map((entry) {
          final cur = entry.key;
          final nw = entry.value;
          final assets = assetsByCur[cur] ?? 0;
          final debt = debtByCur[cur] ?? 0;
          return Padding(
            padding: const EdgeInsets.only(bottom: 10),
            child: Row(
              children: [
                Expanded(
                  child: MoneyText(
                    cur,
                    nw,
                    signed: true,
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 18,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
                Column(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    Row(
                      children: [
                        const Icon(Icons.arrow_upward,
                            size: 10, color: Colors.white60),
                        const SizedBox(width: 2),
                        MoneyText(
                          cur,
                          assets,
                          decimals: 0,
                          gap: 2,
                          style: const TextStyle(
                              fontSize: 10, color: Colors.white70),
                        ),
                      ],
                    ),
                    if (debt > 0)
                      Row(
                        children: [
                          const Icon(Icons.arrow_downward,
                              size: 10, color: Color(0xFFFFCDD2)),
                          const SizedBox(width: 2),
                          MoneyText(
                            cur,
                            debt,
                            decimals: 0,
                            gap: 2,
                            style: const TextStyle(
                                fontSize: 10, color: Color(0xFFFFCDD2)),
                          ),
                        ],
                      ),
                  ],
                ),
              ],
            ),
          );
        }),
      ],
    );
  }

  Widget _buildNetWorthStat({
    required String label,
    required double value,
    required String currencyCode,
    required IconData icon,
    bool isDebt = false,
  }) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(icon, size: 14, color: Colors.white60),
              const SizedBox(width: 4),
              Flexible(
                child: Text(
                  label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(color: Colors.white60, fontSize: 11),
                ),
              ),
            ],
          ),
          const SizedBox(height: 2),
          MoneyText(
            currencyCode,
            value,
            style: TextStyle(
              color: isDebt && value > 0
                  ? const Color(0xFFFFCDD2)
                  : Colors.white,
              fontSize: 14,
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
      ),
    );
  }

  // ─── Account card ────────────────────────────────────────────────────────

  Widget _buildAccountCard(
    BuildContext context,
    Account account,
    AccountsState state,
  ) {
    final balance = state.balances[account.id] ?? 0;
    final accentColor = Color(account.color);
    final isCreditCard = account.type == AccountType.creditCard;
    final colors = LifeFlowScreenTheme.accounts(context);

    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: () => _openEdit(context, account),
        onLongPress: () => _showAccountOptions(context, account),
        borderRadius: BorderRadius.circular(LifeFlowTheme.radius),
        child: Container(
          decoration: BoxDecoration(
            color: colors.card,
            borderRadius: BorderRadius.circular(LifeFlowTheme.radius),
            border: Border.all(color: Theme.of(context).dividerColor),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withValues(alpha: 0.04),
                blurRadius: 8,
                offset: const Offset(0, 2),
              ),
            ],
          ),
          child: ClipRRect(
            borderRadius: BorderRadius.circular(LifeFlowTheme.radius),
            child: Row(
              children: [
                // Left accent bar
                Container(width: 4, height: 84, color: accentColor),

                // Icon
                Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 14,
                    vertical: 16,
                  ),
                  child: Container(
                    width: 46,
                    height: 46,
                    decoration: BoxDecoration(
                      color: accentColor.withValues(alpha: 0.12),
                      borderRadius: BorderRadius.circular(14),
                    ),
                    child: Icon(
                      IconPicker.getIcon(account.iconKey),
                      color: accentColor,
                      size: 22,
                    ),
                  ),
                ),

                // Name + type badge
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        account.name,
                        style: const TextStyle(
                          fontSize: 15,
                          fontWeight: FontWeight.w600,
                        ),
                        overflow: TextOverflow.ellipsis,
                      ),
                      const SizedBox(height: 4),
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 8,
                          vertical: 2,
                        ),
                        decoration: BoxDecoration(
                          color: accentColor.withValues(alpha: 0.10),
                          borderRadius: BorderRadius.circular(99),
                        ),
                        child: Text(
                          _typeLabel(account.type),
                          style: TextStyle(
                            fontSize: 11,
                            color: accentColor,
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),

                // Balance — tap to open this account's history
                GestureDetector(
                  behavior: HitTestBehavior.opaque,
                  onTap: () => _openHistory(context, account),
                  child: Padding(
                  padding: const EdgeInsets.only(right: 16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: [
                      MoneyText(
                        account.currency,
                        balance,
                        style: TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.w700,
                          color: _balanceColor(context, balance, isCreditCard),
                        ),
                      ),
                      Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Text(
                            isCreditCard ? 'Owed' : 'Balance',
                            style: TextStyle(
                              fontSize: 11,
                              color:
                                  Theme.of(context).textTheme.bodySmall?.color,
                            ),
                          ),
                          const SizedBox(width: 2),
                          Icon(
                            Icons.history,
                            size: 11,
                            color:
                                Theme.of(context).textTheme.bodySmall?.color,
                          ),
                        ],
                      ),
                      if (isCreditCard && account.creditLimit != null) ...[
                        const SizedBox(height: 2),
                        Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Text(
                              'of ',
                              style: TextStyle(
                                fontSize: 11,
                                color: Theme.of(
                                  context,
                                ).textTheme.bodySmall?.color,
                              ),
                            ),
                            MoneyText(
                              account.currency,
                              account.creditLimit!,
                              decimals: 0,
                              gap: 2,
                              style: TextStyle(
                                fontSize: 11,
                                color: Theme.of(
                                  context,
                                ).textTheme.bodySmall?.color,
                              ),
                            ),
                          ],
                        ),
                      ],
                      // Committed bills (next 30 days)
                      Builder(builder: (context) {
                        final committed =
                            state.committedAmounts[account.id] ?? 0;
                        if (committed <= 0 || isCreditCard) {
                          return const SizedBox.shrink();
                        }
                        return Padding(
                          padding: const EdgeInsets.only(top: 3),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Icon(Icons.schedule,
                                  size: 10,
                                  color: Theme.of(context)
                                      .colorScheme
                                      .error
                                      .withValues(alpha: 0.7)),
                              const SizedBox(width: 3),
                              MoneyText(
                                account.currency,
                                committed,
                                decimals: 0,
                                gap: 2,
                                style: TextStyle(
                                  fontSize: 10,
                                  color: Theme.of(context)
                                      .colorScheme
                                      .error
                                      .withValues(alpha: 0.7),
                                ),
                              ),
                              Text(
                                ' due',
                                style: TextStyle(
                                  fontSize: 10,
                                  color: Theme.of(context)
                                      .colorScheme
                                      .error
                                      .withValues(alpha: 0.7),
                                ),
                              ),
                            ],
                          ),
                        );
                      }),
                    ],
                  ),
                ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Color? _balanceColor(
    BuildContext context,
    double balance,
    bool isCreditCard,
  ) {
    if (isCreditCard && balance > 0) {
      return Theme.of(context).colorScheme.error;
    }
    if (!isCreditCard && balance < 0) {
      return Theme.of(context).colorScheme.error;
    }
    return null;
  }

  // ─── Actions ─────────────────────────────────────────────────────────────

  Future<void> _openEdit(BuildContext context, Account account) async {
    final result = await Navigator.push<bool>(
      context,
      MaterialPageRoute(builder: (_) => AddEditAccountScreen(account: account)),
    );
    if (result == true) ref.read(accountsProvider.notifier).loadData();
  }

  Future<void> _openHistory(BuildContext context, Account account) async {
    await Navigator.push<void>(
      context,
      MaterialPageRoute(builder: (_) => AccountHistoryScreen(account: account)),
    );
    // History may have edited an underlying transaction/transfer.
    if (mounted) ref.read(accountsProvider.notifier).loadData();
  }

  Future<void> _openTransfer(
    BuildContext context, {
    Account? fromAccount,
  }) async {
    final premiumStatus = ref.read(premiumStatusProvider).valueOrNull;
    if (premiumStatus != null && !premiumStatus.hasFullAccess) {
      Navigator.pushNamed(context, '/upgrade');
      return;
    }

    final result = await Navigator.push<bool>(
      context,
      MaterialPageRoute(
        builder: (_) => AddTransferScreen(fromAccount: fromAccount),
      ),
    );
    if (result == true) ref.read(accountsProvider.notifier).loadData();
  }

  Future<void> _showAccountOptions(
    BuildContext context,
    Account account,
  ) async {
    HapticFeedback.mediumImpact();
    await showModalBottomSheet<void>(
      context: context,
      builder: (ctx) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const SizedBox(height: 8),
            Container(
              width: 36,
              height: 4,
              decoration: BoxDecoration(
                color: Theme.of(ctx).dividerColor,
                borderRadius: BorderRadius.circular(2),
              ),
            ),
            const SizedBox(height: 12),
            ListTile(
              leading: const Icon(Icons.history),
              title: const Text('View History'),
              subtitle: const Text(
                'Every transaction and transfer, with running balance',
              ),
              onTap: () {
                Navigator.pop(ctx);
                _openHistory(context, account);
              },
            ),
            ListTile(
              leading: const Icon(Icons.edit_outlined),
              title: const Text('Edit Account'),
              onTap: () {
                Navigator.pop(ctx);
                _openEdit(context, account);
              },
            ),
            ListTile(
              leading: const Icon(Icons.swap_horiz),
              title: const Text('Make Transfer'),
              onTap: () async {
                Navigator.pop(ctx);
                _openTransfer(context, fromAccount: account);
              },
            ),
            ListTile(
              leading: const Icon(Icons.archive_outlined),
              title: const Text('Archive Account'),
              subtitle: const Text(
                'Hidden from active list — all data is preserved',
              ),
              onTap: () async {
                Navigator.pop(ctx);
                await ref.read(accountsProvider.notifier).archive(account.id);
                if (!mounted) return;
                context.showSuccess('Account archived');
              },
            ),
            ListTile(
              leading: Icon(
                Icons.delete_outline,
                color: Theme.of(ctx).colorScheme.error,
              ),
              title: Text(
                'Delete Account',
                style: TextStyle(color: Theme.of(ctx).colorScheme.error),
              ),
              subtitle: const Text(
                'Only possible if this account has no transactions or transfers',
              ),
              onTap: () async {
                Navigator.pop(ctx);
                final deleted = await ref
                    .read(accountsProvider.notifier)
                    .deleteIfEmpty(account.id);
                if (!mounted) return;
                if (deleted) {
                  context.showSuccess('Account deleted');
                } else {
                  context.showWarning(
                    'Cannot delete — this account has transactions or transfers. Archive it instead.',
                  );
                }
              },
            ),
            const SizedBox(height: 8),
          ],
        ),
      ),
    );
  }

  // ─── Empty state ─────────────────────────────────────────────────────────

  Widget _buildEmptyState(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              Icons.account_balance_outlined,
              size: 72,
              color: Theme.of(context)
                  .colorScheme
                  .primary
                  .withValues(alpha: 0.35),
            ),
            const SizedBox(height: 16),
            Text(
              'No Accounts Yet',
              style: Theme.of(context).textTheme.titleLarge,
            ),
            const SizedBox(height: 8),
            Text(
              'Add your bank accounts, credit cards, cash, and wallets to track your net worth.',
              textAlign: TextAlign.center,
              style: Theme.of(context).textTheme.bodyMedium,
            ),
            const SizedBox(height: 24),
            FilledButton.icon(
              onPressed: () async {
                final result = await Navigator.push<bool>(
                  context,
                  MaterialPageRoute(
                    builder: (_) => const AddEditAccountScreen(),
                  ),
                );
                if (result == true) {
                  ref.read(accountsProvider.notifier).loadData();
                }
              },
              icon: const Icon(Icons.add),
              label: const Text('Add Your First Account'),
            ),
          ],
        ),
      ),
    );
  }

  // ─── Helpers ─────────────────────────────────────────────────────────────

  String _typeLabel(AccountType type) {
    switch (type) {
      case AccountType.bankAccount:
        return 'Bank Account';
      case AccountType.savings:
        return 'Savings';
      case AccountType.creditCard:
        return 'Credit Card';
      case AccountType.cash:
        return 'Cash';
      case AccountType.wallet:
        return 'Wallet';
    }
  }
}
