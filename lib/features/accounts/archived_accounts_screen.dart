import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import 'account_balance.dart';

import 'package:lifeflow/app/theme/lifeflow_theme.dart';
import 'package:lifeflow/core/config/premium_config.dart';
import 'package:lifeflow/core/utils/error_handler.dart';
import 'package:lifeflow/core/widgets/currency_symbol.dart';
import 'package:lifeflow/core/widgets/icon_picker.dart';
import 'package:lifeflow/core/widgets/life_button.dart';
import 'package:lifeflow/core/widgets/life_dialog.dart';
import 'package:lifeflow/data/models/account.dart';
import 'package:lifeflow/providers/premium_status_provider.dart';

import 'account_history_screen.dart';
import 'accounts_controller.dart';
import 'widgets/account_card.dart';

/// Accounts the user archived: hidden from the cards, totals and pickers but
/// kept with all their history. Each one can be restored or have its
/// history opened.
class ArchivedAccountsScreen extends ConsumerWidget {
  const ArchivedAccountsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final state = ref.watch(accountsProvider);
    final colors = LifeFlowScreenTheme.accounts(context);
    final archived = state.archived;

    return Scaffold(
      backgroundColor: colors.body,
      appBar: AppBar(
        backgroundColor: colors.header,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        scrolledUnderElevation: 0,
        title: const Text('Archived accounts'),
      ),
      body: archived.isEmpty
          ? const _Empty()
          : ListView(
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 32),
              children: [
                const LifeTipBox(
                  icon: Icons.info_outline_rounded,
                  text:
                      'Archived accounts are hidden from your cards, totals '
                      'and account lists. Their history is kept — restore '
                      'one to use it again.',
                ),
                const SizedBox(height: 12),
                for (final a in archived)
                  _ArchivedTile(
                    account: a,
                    balance: state.balances[a.id] ?? 0,
                    colors: colors,
                    onRestore: () => _restore(context, ref, a),
                    onHistory: () => Navigator.push<void>(
                      context,
                      MaterialPageRoute(
                        builder: (_) => AccountHistoryScreen(account: a),
                      ),
                    ),
                  ),
              ],
            ),
    );
  }

  Future<void> _restore(
    BuildContext context,
    WidgetRef ref,
    Account account,
  ) async {
    HapticFeedback.lightImpact();
    final active = ref.read(accountsProvider).accounts.length;
    final premium = ref.read(premiumStatusProvider).valueOrNull;
    if (premium != null &&
        !premium.hasFullAccess &&
        active >= PremiumConfig.freeAccountLimit) {
      final upgrade = await showLifeConfirm(
        context,
        icon: Icons.workspace_premium_rounded,
        title: 'Account limit reached',
        message:
            'The free plan has ${PremiumConfig.freeAccountLimit} active '
            'accounts. Archive another one first, or upgrade to restore '
            '${account.name}.',
        confirmLabel: 'See Premium',
        cancelLabel: 'Not now',
      );
      if (upgrade && context.mounted) {
        Navigator.pushNamed(context, '/upgrade');
      }
      return;
    }

    await ref.read(accountsProvider.notifier).unarchive(account.id);
    if (!context.mounted) return;
    context.showSuccess('${account.name} is back in your accounts');
    if (ref.read(accountsProvider).archived.isEmpty) Navigator.pop(context);
  }
}

class _ArchivedTile extends StatelessWidget {
  final Account account;
  final double balance;
  final LifeFlowScreenColors colors;
  final VoidCallback onRestore;
  final VoidCallback onHistory;

  const _ArchivedTile({
    required this.account,
    required this.balance,
    required this.colors,
    required this.onRestore,
    required this.onHistory,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final accent = Color(account.color);
    final archivedAt = account.archivedAt;
    final isCard = account.type == AccountType.creditCard;

    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.fromLTRB(14, 14, 14, 14),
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
              Container(
                width: 44,
                height: 44,
                decoration: BoxDecoration(
                  color: accent.withValues(alpha: 0.14),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Icon(
                  IconPicker.getIcon(account.iconKey),
                  color: accent,
                  size: 22,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      account.name,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: theme.textTheme.titleSmall?.copyWith(
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      archivedAt == null
                          ? accountTypeLabel(account.type)
                          : '${accountTypeLabel(account.type)} · archived '
                                '${DateFormat('d MMM yyyy').format(archivedAt)}',
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: theme.textTheme.bodySmall,
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              Column(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  Text(
                    isCard ? cardBalanceLabel(balance).$1 : 'Balance',
                    style: theme.textTheme.bodySmall,
                  ),
                  MoneyText(
                    account.currency,
                    isCard ? cardBalanceLabel(balance).$2 : balance,
                    style: theme.textTheme.titleSmall?.copyWith(
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ],
              ),
            ],
          ),
          const SizedBox(height: 14),
          Row(
            children: [
              Expanded(
                child: LifeButton(
                  label: 'History',
                  icon: Icons.history_rounded,
                  kind: LifeButtonKind.tonal,
                  height: 44,
                  onPressed: onHistory,
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: LifeButton(
                  label: 'Restore',
                  icon: Icons.unarchive_outlined,
                  height: 44,
                  onPressed: onRestore,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _Empty extends StatelessWidget {
  const _Empty();

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              Icons.inventory_2_outlined,
              size: 64,
              color: theme.colorScheme.primary.withValues(alpha: 0.35),
            ),
            const SizedBox(height: 12),
            Text('No archived accounts', style: theme.textTheme.titleMedium),
            const SizedBox(height: 4),
            Text(
              'Accounts you archive will show here, ready to restore.',
              textAlign: TextAlign.center,
              style: theme.textTheme.bodySmall,
            ),
          ],
        ),
      ),
    );
  }
}
