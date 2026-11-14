import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:lifeflow/app/theme/lifeflow_theme.dart';

import '../../../core/widgets/currency_symbol.dart';
import '../../../core/widgets/motion.dart';
import '../../../data/models/currency_model.dart';

enum CashFlowTone { good, warning, bad, neutral }

/// The one-line verdict under the balance, e.g. "Saved 23% of income".
class CashFlowStatus {
  final String text;
  final CashFlowTone tone;

  /// Share of income already spent (0–1+), or null when there is no income.
  final double? spentShare;

  const CashFlowStatus(this.text, this.tone, this.spentShare);

  static CashFlowStatus of({required double income, required double expense}) {
    if (income <= 0 && expense <= 0) {
      return const CashFlowStatus(
        'Nothing recorded yet',
        CashFlowTone.neutral,
        null,
      );
    }
    if (income <= 0) {
      return const CashFlowStatus(
        'No income recorded yet',
        CashFlowTone.warning,
        null,
      );
    }
    final share = expense / income;
    final pct = (share * 100).round();
    if (share > 1) {
      return CashFlowStatus(
        'Spent ${pct - 100}% more than income',
        CashFlowTone.bad,
        share,
      );
    }
    final saved = 100 - pct;
    if (saved == 0) {
      return CashFlowStatus(
        'Spent all your income',
        CashFlowTone.warning,
        share,
      );
    }
    return CashFlowStatus(
      'Saved $saved% of income',
      share >= 0.9 ? CashFlowTone.warning : CashFlowTone.good,
      share,
    );
  }
}

/// Dashboard money summary: this month's balance with a verdict and a
/// "how much of income is spent" bar, then Income and Expense tiles.
class CashFlowCard extends StatelessWidget {
  final String currency;
  final double income;
  final double expense;
  final double balance;
  final LifeFlowScreenColors colors;
  final VoidCallback onIncomeTap;
  final VoidCallback onExpenseTap;
  final VoidCallback onBalanceTap;

  const CashFlowCard({
    super.key,
    required this.currency,
    required this.income,
    required this.expense,
    required this.balance,
    required this.colors,
    required this.onIncomeTap,
    required this.onExpenseTap,
    required this.onBalanceTap,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final success = isDark
        ? LifeFlowPalette.darkSuccess
        : LifeFlowPalette.lightSuccess;
    final danger = isDark
        ? LifeFlowPalette.darkDanger
        : LifeFlowPalette.lightDanger;
    final warning = isDark
        ? LifeFlowPalette.darkWarning
        : LifeFlowPalette.lightWarning;
    final status = CashFlowStatus.of(income: income, expense: expense);
    final toneColor = switch (status.tone) {
      CashFlowTone.good => success,
      CashFlowTone.warning => warning,
      CashFlowTone.bad => danger,
      CashFlowTone.neutral => theme.textTheme.bodySmall?.color ?? Colors.grey,
    };
    final balanceColor = balance < 0
        ? danger
        : balance > 0
        ? success
        : theme.colorScheme.onSurface;
    final curr = Currencies.fromCode(currency);

    return Container(
      decoration: BoxDecoration(
        color: colors.card,
        borderRadius: BorderRadius.circular(LifeFlowTheme.radius),
        border: Border.all(color: theme.dividerColor),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: isDark ? 0.14 : 0.05),
            blurRadius: 18,
            offset: const Offset(0, 8),
          ),
        ],
      ),
      clipBehavior: Clip.antiAlias,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // ── Balance ────────────────────────────────────────────────
          Material(
            color: Colors.transparent,
            child: InkWell(
              onTap: () {
                HapticFeedback.lightImpact();
                onBalanceTap();
              },
              child: Ink(
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                    colors: [
                      balanceColor.withValues(alpha: isDark ? 0.12 : 0.07),
                      balanceColor.withValues(alpha: 0),
                    ],
                  ),
                ),
                padding: const EdgeInsets.fromLTRB(16, 14, 12, 14),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            'THIS MONTH\'S BALANCE',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: theme.textTheme.bodySmall?.copyWith(
                              fontWeight: FontWeight.w800,
                              letterSpacing: 0.8,
                              fontSize: 11.5,
                            ),
                          ),
                        ),
                        Text(
                          'Reports',
                          style: theme.textTheme.bodySmall?.copyWith(
                            fontWeight: FontWeight.w700,
                            color: theme.colorScheme.primary,
                          ),
                        ),
                        Icon(
                          Icons.chevron_right_rounded,
                          size: 18,
                          color: theme.colorScheme.primary,
                        ),
                      ],
                    ),
                    const SizedBox(height: 6),
                    Row(
                      children: [
                        if (balance < 0)
                          Text(
                            '−',
                            style: TextStyle(
                              color: balanceColor,
                              fontSize: 28,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                        CurrencySymbol(
                          currency,
                          size: 24,
                          color: balanceColor,
                          fontWeight: FontWeight.w800,
                        ),
                        const SizedBox(width: 6),
                        Flexible(
                          child: FittedBox(
                            fit: BoxFit.scaleDown,
                            alignment: Alignment.centerLeft,
                            child: CountUp(
                              value: balance.abs(),
                              builder: (context, v) => Text(
                                curr.format(v, showSymbol: false),
                                style: TextStyle(
                                  color: balanceColor,
                                  fontSize: 32,
                                  fontWeight: FontWeight.w800,
                                  letterSpacing: -0.5,
                                  fontFeatures: const [
                                    FontFeature.tabularFigures(),
                                  ],
                                ),
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 10),
                    _SpentBar(
                      share: status.spentShare,
                      color: toneColor,
                      track: theme.dividerColor,
                    ),
                    const SizedBox(height: 8),
                    Row(
                      children: [
                        Icon(
                          switch (status.tone) {
                            CashFlowTone.good => Icons.savings_outlined,
                            CashFlowTone.warning => Icons.error_outline_rounded,
                            CashFlowTone.bad => Icons.trending_down_rounded,
                            CashFlowTone.neutral => Icons.edit_note_rounded,
                          },
                          size: 16,
                          color: toneColor,
                        ),
                        const SizedBox(width: 6),
                        Expanded(
                          child: Text(
                            status.text,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: theme.textTheme.bodySmall?.copyWith(
                              color: toneColor,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
          ),
          Divider(height: 1, color: theme.dividerColor),
          // ── Income | Expense ───────────────────────────────────────
          IntrinsicHeight(
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Expanded(
                  child: _FlowTile(
                    label: 'Income',
                    amount: income,
                    currency: currency,
                    icon: Icons.south_west_rounded,
                    color: success,
                    onTap: onIncomeTap,
                  ),
                ),
                VerticalDivider(width: 1, color: theme.dividerColor),
                Expanded(
                  child: _FlowTile(
                    label: 'Expense',
                    amount: expense,
                    currency: currency,
                    icon: Icons.north_east_rounded,
                    color: danger,
                    onTap: onExpenseTap,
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

/// How much of this month's income is spent; grows in from empty when
/// first seen and slides when the month changes.
class _SpentBar extends StatelessWidget {
  final double? share;
  final Color color;
  final Color track;

  const _SpentBar({
    required this.share,
    required this.color,
    required this.track,
  });

  @override
  Widget build(BuildContext context) {
    final target = (share ?? 0).clamp(0.0, 1.0);
    return Semantics(
      label: share == null
          ? 'No income to compare'
          : '${(share! * 100).round()}% of income spent',
      excludeSemantics: true,
      child: GrowIn(
        builder: (context, p) => TweenAnimationBuilder<double>(
          tween: Tween(begin: 0, end: target * p),
          duration: LifeFlowMotion.enabled(context)
              ? const Duration(milliseconds: 1100)
              : Duration.zero,
          curve: Curves.easeOutCubic,
          builder: (context, v, _) => Container(
            height: 8,
            decoration: BoxDecoration(
              color: track.withValues(alpha: 0.6),
              borderRadius: BorderRadius.circular(4),
            ),
            alignment: Alignment.centerLeft,
            child: FractionallySizedBox(
              widthFactor: v,
              child: Container(
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    colors: [color.withValues(alpha: 0.65), color],
                  ),
                  borderRadius: BorderRadius.circular(4),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _FlowTile extends StatelessWidget {
  final String label;
  final double amount;
  final String currency;
  final IconData icon;
  final Color color;
  final VoidCallback onTap;

  const _FlowTile({
    required this.label,
    required this.amount,
    required this.currency,
    required this.icon,
    required this.color,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final curr = Currencies.fromCode(currency);
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: () {
          HapticFeedback.lightImpact();
          onTap();
        },
        child: Padding(
          padding: const EdgeInsets.fromLTRB(14, 12, 10, 12),
          child: Row(
            children: [
              Container(
                width: 34,
                height: 34,
                decoration: BoxDecoration(
                  color: color.withValues(alpha: 0.14),
                  shape: BoxShape.circle,
                ),
                child: Icon(icon, size: 18, color: color),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Text(
                      label,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: theme.textTheme.bodySmall?.copyWith(
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Row(
                      children: [
                        CurrencySymbol(
                          currency,
                          size: 14,
                          color: color,
                          fontWeight: FontWeight.w800,
                        ),
                        const SizedBox(width: 3),
                        Flexible(
                          child: FittedBox(
                            fit: BoxFit.scaleDown,
                            alignment: Alignment.centerLeft,
                            child: CountUp(
                              value: amount,
                              builder: (context, v) => Text(
                                curr.format(v, showSymbol: false),
                                style: TextStyle(
                                  color: color,
                                  fontSize: 17,
                                  fontWeight: FontWeight.w800,
                                  fontFeatures: const [
                                    FontFeature.tabularFigures(),
                                  ],
                                ),
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              Icon(
                Icons.chevron_right_rounded,
                size: 18,
                color: theme.textTheme.bodySmall?.color,
              ),
            ],
          ),
        ),
      ),
    );
  }
}
