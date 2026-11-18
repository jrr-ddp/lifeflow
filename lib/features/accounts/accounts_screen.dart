import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lifeflow/app/theme/lifeflow_theme.dart';
import 'package:lifeflow/core/config/premium_config.dart';
import 'package:lifeflow/core/utils/error_handler.dart';
import 'package:lifeflow/core/utils/category_colors.dart';
import 'package:lifeflow/core/widgets/icon_picker.dart';
import 'package:lifeflow/core/widgets/lifeflow_fab.dart';
import 'package:lifeflow/core/widgets/currency_symbol.dart';
import 'package:lifeflow/core/widgets/life_dialog.dart';
import 'package:lifeflow/core/widgets/motion.dart';
import 'package:lifeflow/core/widgets/premium_gate.dart';
import 'package:lifeflow/data/models/account.dart';
import 'package:lifeflow/providers/premium_status_provider.dart';
import 'account_history_screen.dart';
import 'account_month_summary.dart';
import 'accounts_controller.dart';
import 'add_edit_account_screen.dart';
import 'add_transfer_screen.dart';
import 'archived_accounts_screen.dart';
import 'widgets/account_card.dart';

class AccountsScreen extends ConsumerStatefulWidget {
  const AccountsScreen({super.key});

  @override
  ConsumerState<AccountsScreen> createState() => _AccountsScreenState();
}

class _AccountsScreenState extends ConsumerState<AccountsScreen> {
  final PageController _pager = PageController(viewportFraction: 0.86);
  int _page = 0;

  /// +1 when the last swipe went forward (to the right-hand card), -1 when
  /// it went back — decides which way the details below slide.
  int _direction = 1;

  @override
  void initState() {
    super.initState();
    Future.microtask(() => ref.read(accountsProvider.notifier).loadData());
  }

  @override
  void dispose() {
    _pager.dispose();
    super.dispose();
  }

  Future<void> _reload() => ref.read(accountsProvider.notifier).loadData();

  void _onPageChanged(int index) {
    HapticFeedback.selectionClick();
    setState(() {
      _direction = index >= _page ? 1 : -1;
      _page = index;
    });
  }

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(accountsProvider);
    final colors = LifeFlowScreenTheme.accounts(context);

    return Scaffold(
      backgroundColor: colors.body,
      appBar: AppBar(
        backgroundColor: colors.header,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        scrolledUnderElevation: 0,
        title: const Text('My Accounts'),
        actions: [
          if (state.archived.isNotEmpty)
            IconButton(
              tooltip: 'Archived accounts',
              onPressed: () => _openArchived(context),
              icon: Badge.count(
                count: state.archived.length,
                child: const Icon(Icons.inventory_2_outlined),
              ),
            ),
          IconButton(
            icon: const Icon(Icons.swap_horiz),
            tooltip: 'New Transfer',
            onPressed: state.accounts.length >= 2
                ? () => _openTransfer(context)
                : null,
          ),
        ],
      ),
      body: state.isLoading && state.accounts.isEmpty
          ? const Center(child: CircularProgressIndicator())
          : state.accounts.isEmpty
          ? _buildEmptyState(context)
          : RefreshIndicator(
              onRefresh: _reload,
              child: _buildContent(context, state, colors),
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
            if (result == true) _reload();
          },
        ),
      ),
    );
  }

  Widget _buildContent(
    BuildContext context,
    AccountsState state,
    LifeFlowScreenColors colors,
  ) {
    final theme = Theme.of(context);
    final accounts = state.accounts;
    final page = _page.clamp(0, accounts.length - 1);
    final account = accounts[page];
    final summaries = ref.watch(accountMonthSummariesProvider);

    return ListView(
      padding: const EdgeInsets.fromLTRB(0, 12, 0, 104),
      children: [
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16),
          child: EntranceMotion(
            style: EntranceStyle.flip,
            child: NetWorthCardFace(
              netWorth: state.netWorthByCurrency,
              assets: state.totalAssetsByCurrency,
              debt: state.totalDebtByCurrency,
              accountCount: accounts.length,
            ),
          ),
        ),
        const SizedBox(height: 24),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 20),
          child: Row(
            children: [
              Expanded(
                child: Text(
                  'Your accounts',
                  style: theme.textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
              if (accounts.length > 1)
                Text(
                  '${page + 1} of ${accounts.length}',
                  style: theme.textTheme.bodySmall,
                ),
            ],
          ),
        ),
        const SizedBox(height: 8),
        Center(
          child: ConstrainedBox(
            // Keeps cards bank-card sized on tablets and in landscape.
            constraints: const BoxConstraints(maxWidth: 460),
            child: _buildCarousel(context, state, page),
          ),
        ),
        if (accounts.length > 1) ...[
          const SizedBox(height: 2),
          _PageDots(
            count: accounts.length,
            index: page,
            color: Color(account.color),
          ),
        ],
        const SizedBox(height: 16),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16),
          child: AnimatedSwitcher(
            duration: const Duration(milliseconds: 420),
            switchInCurve: Curves.easeOutCubic,
            switchOutCurve: Curves.easeInCubic,
            layoutBuilder: (current, previous) => Stack(
              alignment: Alignment.topCenter,
              children: [...previous, ?current],
            ),
            transitionBuilder: (child, animation) {
              final incoming = child.key == ValueKey(account.id);
              final dx = (incoming ? 0.22 : -0.22) * _direction;
              return FadeTransition(
                opacity: animation,
                child: SlideTransition(
                  position: Tween<Offset>(
                    begin: Offset(dx, 0),
                    end: Offset.zero,
                  ).animate(animation),
                  child: child,
                ),
              );
            },
            child: _AccountDetails(
              key: ValueKey(account.id),
              account: account,
              balance: state.balances[account.id] ?? 0,
              committed: state.committedAmounts[account.id] ?? 0,
              summary: summaries.isLoading
                  ? null
                  : (summaries.valueOrNull?[account.id] ??
                        AccountMonthSummary.empty),
              colors: colors,
              onHistory: () => _openHistory(context, account),
              onEdit: () => _openEdit(context, account),
              onTransfer: accounts.length >= 2
                  ? () => _openTransfer(context, fromAccount: account)
                  : null,
              onMore: () => _showAccountOptions(context, account),
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildCarousel(BuildContext context, AccountsState state, int page) {
    return LayoutBuilder(
      builder: (context, constraints) {
        const hPad = 7.0;
        final cardWidth = constraints.maxWidth * 0.86 - hPad * 2;
        // Card + room below for its shadow.
        final height = cardWidth / kBankCardAspectRatio + 28;
        final reduceMotion = !LifeFlowMotion.enabled(context);

        return SizedBox(
          height: height,
          child: PageView.builder(
            controller: _pager,
            itemCount: state.accounts.length,
            onPageChanged: _onPageChanged,
            itemBuilder: (context, i) {
              final account = state.accounts[i];
              final card = Padding(
                padding: const EdgeInsets.fromLTRB(hPad, 6, hPad, 22),
                child: Semantics(
                  button: true,
                  label:
                      '${account.name}, ${accountTypeLabel(account.type)}. '
                      'Tap for history, long press for options.',
                  child: GestureDetector(
                    onTap: () {
                      if (i != page) {
                        _pager.animateToPage(
                          i,
                          duration: const Duration(milliseconds: 380),
                          curve: Curves.easeOutCubic,
                        );
                      } else {
                        _openHistory(context, account);
                      }
                    },
                    onLongPress: () => _showAccountOptions(context, account),
                    child: AccountCardFace.fromAccount(
                      account,
                      balance: state.balances[account.id] ?? 0,
                    ),
                  ),
                ),
              );
              if (reduceMotion) return card;

              // Side cards sit slightly smaller, dimmer and turned away;
              // they straighten up as they slide to the centre.
              return AnimatedBuilder(
                animation: _pager,
                child: card,
                builder: (context, child) {
                  var delta = (page - i).toDouble();
                  if (_pager.hasClients && _pager.position.haveDimensions) {
                    delta = (_pager.page ?? page.toDouble()) - i;
                  }
                  final t = delta.abs().clamp(0.0, 1.0);
                  return Opacity(
                    opacity: 1 - 0.35 * t,
                    child: Transform(
                      alignment: Alignment.center,
                      transform: Matrix4.identity()
                        ..setEntry(3, 2, 0.0012)
                        ..rotateY(delta.clamp(-1.0, 1.0) * 0.22),
                      child: Transform.scale(scale: 1 - 0.08 * t, child: child),
                    ),
                  );
                },
              );
            },
          ),
        );
      },
    );
  }

  // ─── Actions ─────────────────────────────────────────────────────────────

  Future<void> _openEdit(BuildContext context, Account account) async {
    final result = await Navigator.push<bool>(
      context,
      MaterialPageRoute(builder: (_) => AddEditAccountScreen(account: account)),
    );
    if (result == true) _reload();
  }

  Future<void> _openHistory(BuildContext context, Account account) async {
    await Navigator.push<void>(
      context,
      MaterialPageRoute(builder: (_) => AccountHistoryScreen(account: account)),
    );
    // History may have edited an underlying transaction/transfer.
    if (mounted) _reload();
  }

  Future<void> _openArchived(BuildContext context) async {
    await Navigator.push<void>(
      context,
      MaterialPageRoute(builder: (_) => const ArchivedAccountsScreen()),
    );
    if (mounted) _reload();
  }

  Future<void> _archive(BuildContext context, Account account) async {
    final ok = await showLifeConfirm(
      context,
      icon: Icons.inventory_2_outlined,
      tone: LifeTone.warning,
      title: 'Archive ${account.name}?',
      message: 'It will be hidden from your cards, totals and account lists.',
      bullets: const [
        'All its transactions and transfers are kept',
        'You can restore it anytime from Archived accounts '
            '(the box icon at the top)',
      ],
      confirmLabel: 'Archive',
      confirmIcon: Icons.inventory_2_outlined,
    );
    if (!ok || !mounted) return;
    final notifier = ref.read(accountsProvider.notifier);
    await notifier.archive(account.id);
    if (!context.mounted) return;
    setState(() => _page = 0);
    if (_pager.hasClients) _pager.jumpToPage(0);
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: Text('${account.name} archived'),
          duration: const Duration(seconds: 5),
          // With an action a snackbar stays until tapped by default.
          persist: false,
          action: SnackBarAction(
            label: 'Undo',
            onPressed: () => notifier.unarchive(account.id),
          ),
        ),
      );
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
    if (result == true) _reload();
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
                'Hidden from active list — all data is kept, restore anytime',
              ),
              onTap: () {
                Navigator.pop(ctx);
                _archive(context, account);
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
              color: Theme.of(
                context,
              ).colorScheme.primary.withValues(alpha: 0.35),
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
                if (result == true) _reload();
              },
              icon: const Icon(Icons.add),
              label: const Text('Add Your First Account'),
            ),
            if (ref.watch(accountsProvider).archived.isNotEmpty) ...[
              const SizedBox(height: 8),
              TextButton.icon(
                onPressed: () => _openArchived(context),
                icon: const Icon(Icons.inventory_2_outlined),
                label: Text(
                  'View archived accounts '
                  '(${ref.watch(accountsProvider).archived.length})',
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

// ─── Page dots ─────────────────────────────────────────────────────────────

class _PageDots extends StatelessWidget {
  final int count;
  final int index;
  final Color color;

  const _PageDots({
    required this.count,
    required this.index,
    required this.color,
  });

  @override
  Widget build(BuildContext context) {
    final idle = Theme.of(context).dividerColor;
    return Center(
      child: FittedBox(
        fit: BoxFit.scaleDown,
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            for (var i = 0; i < count; i++)
              AnimatedContainer(
                duration: const Duration(milliseconds: 300),
                curve: Curves.easeOutCubic,
                margin: const EdgeInsets.symmetric(horizontal: 3),
                width: i == index ? 20 : 7,
                height: 7,
                decoration: BoxDecoration(
                  color: i == index ? color : idle,
                  borderRadius: BorderRadius.circular(4),
                ),
              ),
          ],
        ),
      ),
    );
  }
}

// ─── Details under the selected card ────────────────────────────────────────

class _AccountDetails extends StatelessWidget {
  final Account account;
  final double balance;
  final double committed;

  /// Null while this month's figures are still loading.
  final AccountMonthSummary? summary;
  final LifeFlowScreenColors colors;
  final VoidCallback onHistory;
  final VoidCallback onEdit;
  final VoidCallback? onTransfer;
  final VoidCallback onMore;

  const _AccountDetails({
    super.key,
    required this.account,
    required this.balance,
    required this.committed,
    required this.summary,
    required this.colors,
    required this.onHistory,
    required this.onEdit,
    required this.onTransfer,
    required this.onMore,
  });

  static const _months = [
    'January', 'February', 'March', 'April', 'May', 'June', 'July', //
    'August', 'September', 'October', 'November', 'December',
  ];

  bool get _isCredit => account.type == AccountType.creditCard;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final accent = Color(account.color);
    final s = summary ?? AccountMonthSummary.empty;
    final isDark = theme.brightness == Brightness.dark;
    final income = isDark
        ? LifeFlowPalette.darkSuccess
        : LifeFlowPalette.lightSuccess;
    final expense = isDark
        ? LifeFlowPalette.darkDanger
        : LifeFlowPalette.lightDanger;
    final limit = account.creditLimit;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        // ── Quick actions ──
        Row(
          children: [
            Expanded(
              child: _ActionButton(
                icon: Icons.history_rounded,
                label: 'History',
                color: accent,
                onTap: onHistory,
              ),
            ),
            const SizedBox(width: 8),
            Expanded(
              child: _ActionButton(
                icon: Icons.swap_horiz_rounded,
                label: 'Transfer',
                color: accent,
                onTap: onTransfer,
              ),
            ),
            const SizedBox(width: 8),
            Expanded(
              child: _ActionButton(
                icon: Icons.edit_outlined,
                label: 'Edit',
                color: accent,
                onTap: onEdit,
              ),
            ),
            const SizedBox(width: 8),
            _ActionButton(
              icon: Icons.more_horiz_rounded,
              color: accent,
              onTap: onMore,
              tooltip: 'More options',
            ),
          ],
        ),
        const SizedBox(height: 12),

        // ── This month ──
        _Panel(
          colors: colors,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              _PanelTitle(
                title: 'This month',
                trailing: _months[DateTime.now().month - 1],
              ),
              const SizedBox(height: 12),
              Row(
                children: [
                  Expanded(
                    child: _MonthStat(
                      label: _isCredit ? 'Spent on card' : 'Money out',
                      icon: Icons.arrow_upward_rounded,
                      color: expense,
                      currency: account.currency,
                      value: s.spent,
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: _MonthStat(
                      label: _isCredit ? 'Refunds' : 'Money in',
                      icon: Icons.arrow_downward_rounded,
                      color: income,
                      currency: account.currency,
                      value: s.received,
                    ),
                  ),
                ],
              ),
              if (_isCredit && limit != null && limit > 0) ...[
                const SizedBox(height: 16),
                _ProgressBlock(
                  label: 'Credit used',
                  share: (balance / limit).clamp(0.0, 1.0),
                  color: balance / limit > 0.8 ? expense : accent,
                  footer: Row(
                    children: [
                      Flexible(
                        child: FittedBox(
                          fit: BoxFit.scaleDown,
                          alignment: Alignment.centerLeft,
                          child: Row(
                            children: [
                              Text(
                                'Available ',
                                style: theme.textTheme.bodySmall,
                              ),
                              MoneyText(
                                account.currency,
                                math.max(0, limit - balance),
                                style: theme.textTheme.bodySmall?.copyWith(
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                      const SizedBox(width: 12),
                      Flexible(
                        child: FittedBox(
                          fit: BoxFit.scaleDown,
                          alignment: Alignment.centerRight,
                          child: Row(
                            children: [
                              Text('Limit ', style: theme.textTheme.bodySmall),
                              MoneyText(
                                account.currency,
                                limit,
                                decimals: 0,
                                style: theme.textTheme.bodySmall,
                              ),
                            ],
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ] else if (!_isCredit && s.received > 0) ...[
                const SizedBox(height: 16),
                _ProgressBlock(
                  label: 'Spent of money in',
                  share: s.spent / s.received,
                  color: s.spent > s.received ? expense : accent,
                ),
              ],
              if (!_isCredit && committed > 0) ...[
                const SizedBox(height: 12),
                Row(
                  children: [
                    Icon(Icons.schedule_rounded, size: 15, color: expense),
                    const SizedBox(width: 6),
                    MoneyText(
                      account.currency,
                      committed,
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: expense,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    Flexible(
                      child: Text(
                        ' in bills due in the next 30 days',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: theme.textTheme.bodySmall,
                      ),
                    ),
                  ],
                ),
              ],
            ],
          ),
        ),
        const SizedBox(height: 12),

        // ── Where it went ──
        _Panel(
          colors: colors,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              _PanelTitle(
                title: 'Where it went',
                trailing: s.transactionCount > 0
                    ? '${s.transactionCount} entr${s.transactionCount == 1 ? 'y' : 'ies'}'
                    : null,
              ),
              const SizedBox(height: 12),
              if (summary == null)
                const Padding(
                  padding: EdgeInsets.symmetric(vertical: 12),
                  child: Center(
                    child: SizedBox(
                      width: 20,
                      height: 20,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    ),
                  ),
                )
              else if (s.categories.isEmpty)
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: 8),
                  child: Text(
                    'No spending from this account yet this month.',
                    style: theme.textTheme.bodySmall,
                  ),
                )
              else
                for (var i = 0; i < math.min(5, s.categories.length); i++)
                  _CategoryRow(
                    spend: s.categories[i],
                    share: s.spent > 0 ? s.categories[i].amount / s.spent : 0,
                    currency: account.currency,
                    fallbackColor: accent,
                    index: i,
                  ),
              if (s.categories.length > 5)
                Padding(
                  padding: const EdgeInsets.only(top: 2),
                  child: Text(
                    '+ ${s.categories.length - 5} more categories',
                    style: theme.textTheme.bodySmall,
                  ),
                ),
            ],
          ),
        ),
      ],
    );
  }
}

class _Panel extends StatelessWidget {
  final Widget child;
  final LifeFlowScreenColors colors;

  const _Panel({required this.child, required this.colors});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.fromLTRB(16, 14, 16, 16),
      decoration: BoxDecoration(
        color: colors.card,
        borderRadius: BorderRadius.circular(LifeFlowTheme.radius),
        border: Border.all(color: Theme.of(context).dividerColor),
      ),
      child: child,
    );
  }
}

class _PanelTitle extends StatelessWidget {
  final String title;
  final String? trailing;

  const _PanelTitle({required this.title, this.trailing});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Row(
      children: [
        Expanded(
          child: Text(
            title,
            style: theme.textTheme.titleSmall?.copyWith(
              fontWeight: FontWeight.w700,
            ),
          ),
        ),
        if (trailing != null) Text(trailing!, style: theme.textTheme.bodySmall),
      ],
    );
  }
}

class _ActionButton extends StatelessWidget {
  final IconData icon;
  final String? label;
  final Color color;
  final VoidCallback? onTap;
  final String? tooltip;

  const _ActionButton({
    required this.icon,
    this.label,
    required this.color,
    required this.onTap,
    this.tooltip,
  });

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final enabled = onTap != null;
    final fg = isDark ? Color.lerp(color, Colors.white, 0.45)! : color;
    final content = Container(
      height: 44,
      padding: EdgeInsets.symmetric(horizontal: label == null ? 12 : 6),
      decoration: BoxDecoration(
        color: color.withValues(alpha: isDark ? 0.20 : 0.10),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: color.withValues(alpha: 0.22)),
      ),
      child: Center(
        child: FittedBox(
          fit: BoxFit.scaleDown,
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(icon, size: 18, color: fg),
              if (label != null) ...[
                const SizedBox(width: 6),
                Text(
                  label!,
                  style: TextStyle(
                    color: fg,
                    fontWeight: FontWeight.w700,
                    fontSize: 13,
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
    );

    final button = Opacity(
      opacity: enabled ? 1 : 0.4,
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          borderRadius: BorderRadius.circular(14),
          onTap: enabled
              ? () {
                  HapticFeedback.lightImpact();
                  onTap!();
                }
              : null,
          child: content,
        ),
      ),
    );
    return tooltip == null ? button : Tooltip(message: tooltip!, child: button);
  }
}

/// Rolls a number from 0 (or its previous value) to [value] — quicker than
/// the dashboard count-up, since it replays on every swipe.
class _RollingMoney extends StatelessWidget {
  final String currency;
  final double value;
  final TextStyle? style;

  const _RollingMoney({
    required this.currency,
    required this.value,
    this.style,
  });

  @override
  Widget build(BuildContext context) {
    final animate = LifeFlowMotion.enabled(context);
    return TweenAnimationBuilder<double>(
      tween: Tween<double>(begin: 0, end: value),
      duration: animate ? const Duration(milliseconds: 900) : Duration.zero,
      curve: Curves.easeOutQuart,
      builder: (context, v, _) => MoneyText(currency, v, style: style),
    );
  }
}

class _MonthStat extends StatelessWidget {
  final String label;
  final IconData icon;
  final Color color;
  final String currency;
  final double value;

  const _MonthStat({
    required this.label,
    required this.icon,
    required this.color,
    required this.currency,
    required this.value,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Container(
      padding: const EdgeInsets.fromLTRB(12, 10, 12, 12),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.08),
        borderRadius: BorderRadius.circular(14),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(icon, size: 14, color: color),
              const SizedBox(width: 4),
              Flexible(
                child: Text(
                  label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: theme.textTheme.bodySmall,
                ),
              ),
            ],
          ),
          const SizedBox(height: 4),
          FittedBox(
            fit: BoxFit.scaleDown,
            alignment: Alignment.centerLeft,
            child: _RollingMoney(
              currency: currency,
              value: value,
              style: theme.textTheme.titleMedium?.copyWith(
                fontWeight: FontWeight.w800,
                color: color,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _ProgressBlock extends StatelessWidget {
  final String label;
  final double share;
  final Color color;
  final Widget? footer;

  const _ProgressBlock({
    required this.label,
    required this.share,
    required this.color,
    this.footer,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final clamped = share.isFinite ? share.clamp(0.0, 1.0) : 0.0;
    final animate = LifeFlowMotion.enabled(context);
    return TweenAnimationBuilder<double>(
      tween: Tween<double>(begin: 0, end: clamped),
      duration: animate ? const Duration(milliseconds: 900) : Duration.zero,
      curve: Curves.easeOutCubic,
      builder: (context, v, _) => Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  label,
                  style: theme.textTheme.bodySmall?.copyWith(
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
              Text(
                '${(share.isFinite ? share * 100 : 0).round()}%',
                style: theme.textTheme.bodySmall?.copyWith(
                  fontWeight: FontWeight.w800,
                  color: color,
                ),
              ),
            ],
          ),
          const SizedBox(height: 6),
          ClipRRect(
            borderRadius: BorderRadius.circular(4),
            child: LinearProgressIndicator(
              value: v,
              minHeight: 8,
              backgroundColor: color.withValues(alpha: 0.14),
              valueColor: AlwaysStoppedAnimation(color),
            ),
          ),
          if (footer != null) ...[const SizedBox(height: 6), footer!],
        ],
      ),
    );
  }
}

class _CategoryRow extends StatelessWidget {
  final AccountCategorySpend spend;
  final double share;
  final String currency;
  final Color fallbackColor;
  final int index;

  const _CategoryRow({
    required this.spend,
    required this.share,
    required this.currency,
    required this.fallbackColor,
    required this.index,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final color = categoryColorFor(
      id: spend.categoryId,
      colorValue: spend.colorValue,
    );
    final animate = LifeFlowMotion.enabled(context);

    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Row(
        children: [
          Container(
            width: 34,
            height: 34,
            decoration: BoxDecoration(
              color: color.withValues(alpha: 0.14),
              borderRadius: BorderRadius.circular(10),
            ),
            child: Icon(
              IconPicker.getIcon(spend.iconKey),
              size: 17,
              color: color,
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        spend.name,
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
                      spend.amount,
                      style: theme.textTheme.bodyMedium?.copyWith(
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 6),
                // Bars grow one after another each time a card is shown.
                TweenAnimationBuilder<double>(
                  tween: Tween<double>(begin: 0, end: share.clamp(0.0, 1.0)),
                  duration: animate
                      ? Duration(milliseconds: 650 + index * 140)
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
              ],
            ),
          ),
        ],
      ),
    );
  }
}
