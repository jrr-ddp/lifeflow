import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:lifeflow/app/theme/lifeflow_theme.dart';

import '../../../core/widgets/card_kit.dart';
import '../../../core/widgets/currency_symbol.dart';
import '../../../data/models/currency_model.dart';
import '../../../data/models/recurring_transaction.dart';
import '../../../data/models/transaction.dart';
import '../../money/recurring_transactions_tab.dart'
    show recurringFrequencyName, timesPerMonth;
import '../../money/widgets/money_list_parts.dart' show moneyTypeColor;

/// Common titles offered as one-tap chips on the recurring form.
List<String> recurringTitleSuggestions(TransactionType type) =>
    type == TransactionType.income
    ? const ['Salary', 'Rent received', 'Freelance', 'Dividends', 'Allowance']
    : const [
        'Rent',
        'Internet',
        'Mobile plan',
        'Netflix',
        'Gym',
        'School fees',
        'Insurance',
      ];

/// Live preview at the top of the recurring form: what the entry will look
/// like in the list, when it starts, and roughly what it adds up to a
/// month.
class RecurringPreviewCard extends StatelessWidget {
  final String title;
  final double amount;
  final String currency;
  final TransactionType type;
  final RecurringFrequency frequency;
  final DateTime startDate;
  final String? categoryName;
  final IconData categoryIcon;
  final Color categoryColor;
  final LifeFlowScreenColors colors;

  const RecurringPreviewCard({
    super.key,
    required this.title,
    required this.amount,
    required this.currency,
    required this.type,
    required this.frequency,
    required this.startDate,
    required this.categoryName,
    required this.categoryIcon,
    required this.categoryColor,
    required this.colors,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final tone = moneyTypeColor(context, type);
    final curr = Currencies.fromCode(currency);
    final perMonth = amount * timesPerMonth(frequency);
    final showPerMonth = amount > 0 && frequency != RecurringFrequency.monthly;

    return Container(
      decoration: lifeCardDecoration(context, colors.card),
      clipBehavior: Clip.antiAlias,
      child: Container(
        padding: const EdgeInsets.fromLTRB(14, 14, 14, 12),
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [
              tone.withValues(alpha: isDark ? 0.16 : 0.09),
              tone.withValues(alpha: 0),
            ],
          ),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              'PREVIEW',
              style: theme.textTheme.bodySmall?.copyWith(
                fontWeight: FontWeight.w800,
                letterSpacing: 1.1,
                fontSize: 11,
              ),
            ),
            const SizedBox(height: 8),
            Row(
              children: [
                AnimatedContainer(
                  duration: const Duration(milliseconds: 250),
                  width: 44,
                  height: 44,
                  decoration: BoxDecoration(
                    color: categoryColor.withValues(alpha: 0.15),
                    borderRadius: BorderRadius.circular(13),
                  ),
                  child: Icon(categoryIcon, color: categoryColor, size: 22),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        title.isEmpty ? 'Untitled' : title,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: theme.textTheme.titleSmall?.copyWith(
                          fontWeight: FontWeight.w800,
                          color: title.isEmpty
                              ? theme.textTheme.bodySmall?.color
                              : null,
                        ),
                      ),
                      Text(
                        [
                          recurringFrequencyName(frequency),
                          ?categoryName,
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
                          type == TransactionType.income ? '+' : '−',
                          style: TextStyle(
                            color: tone,
                            fontSize: 18,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                        const SizedBox(width: 2),
                        CurrencySymbol(
                          currency,
                          size: 15,
                          color: tone,
                          fontWeight: FontWeight.w800,
                        ),
                        const SizedBox(width: 3),
                        Text(
                          curr.format(amount, showSymbol: false),
                          style: TextStyle(
                            color: tone,
                            fontSize: 18,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 10),
            Wrap(
              spacing: 8,
              runSpacing: 6,
              children: [
                _Pill(
                  icon: Icons.event_rounded,
                  text: 'Starts ${DateFormat('d MMM y').format(startDate)}',
                ),
                if (showPerMonth)
                  _Pill(
                    icon: Icons.calendar_view_month_rounded,
                    text: 'About ${curr.format(perMonth)} a month',
                  ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _Pill extends StatelessWidget {
  final IconData icon;
  final String text;

  const _Pill({required this.icon, required this.text});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 4),
      decoration: BoxDecoration(
        color: theme.colorScheme.onSurface.withValues(alpha: 0.06),
        borderRadius: BorderRadius.circular(99),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 13, color: theme.textTheme.bodySmall?.color),
          const SizedBox(width: 5),
          Text(
            text,
            style: theme.textTheme.bodySmall?.copyWith(
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
      ),
    );
  }
}
