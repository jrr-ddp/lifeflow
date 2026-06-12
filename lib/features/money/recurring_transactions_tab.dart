import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lifeflow/data/models/currency_model.dart';
import 'package:lifeflow/data/models/transaction.dart';
import 'package:lifeflow/services/currency_service.dart';
import '../recurring/recurring_controller.dart';
import '../recurring/add_recurring_screen.dart';
import '../recurring/recurring_screen.dart';
import '../../data/models/recurring_transaction.dart';
import '../../core/widgets/icon_picker.dart';
import '../../data/models/account.dart';
import '../../data/repositories/account_repository.dart';
import '../../data/repositories/category_repository.dart';
import '../../data/models/category.dart';
import '../money/money_controller.dart';
import '../money/widgets/confirm_transaction_sheet.dart';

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
    if (mounted) setState(() => _categoryCache = {for (var c in categories) c.id: c});
  }

  Future<void> _loadAccounts() async {
    final accounts = await _accountRepo.getAll();
    if (mounted) setState(() => _accountCache = {for (var a in accounts) a.id: a});
  }

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(recurringProvider);
    final activeRecurring = state.activeRecurring;

    if (state.isLoading) {
      return const Center(child: CircularProgressIndicator());
    }

    if (activeRecurring.isEmpty) {
      return Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const Icon(Icons.repeat, size: 64, color: Colors.grey),
            const SizedBox(height: 16),
            const Text(
              'No recurring transactions',
              style: TextStyle(color: Colors.grey, fontSize: 16),
            ),
            const SizedBox(height: 8),
            const Text(
              'Set up automatic income or expenses',
              style: TextStyle(color: Colors.grey, fontSize: 12),
            ),
            const SizedBox(height: 24),
            FilledButton.icon(
              onPressed: () async {
                final result = await Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (context) => const AddRecurringScreen(),
                  ),
                );
                if (result == true) {
                  ref.read(recurringProvider.notifier).loadData();
                }
              },
              icon: const Icon(Icons.add),
              label: const Text('Add Recurring'),
            ),
          ],
        ),
      );
    }

    return Column(
      children: [
        // Header with manage button
        Padding(
          padding: const EdgeInsets.all(16),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                '${activeRecurring.length} Active',
                style: const TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.bold,
                ),
              ),
              TextButton.icon(
                onPressed: () {
                  Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (context) => const RecurringScreen(),
                    ),
                  );
                },
                icon: const Icon(Icons.settings),
                label: const Text('Manage All'),
              ),
            ],
          ),
        ),

        // List of recurring transactions
        Expanded(
          child: ListView.builder(
            padding: const EdgeInsets.symmetric(horizontal: 8),
            itemCount: activeRecurring.length,
            itemBuilder: (context, index) {
              final recurring = activeRecurring[index];
              return _buildRecurringCard(recurring);
            },
          ),
        ),
      ],
    );
  }

  Widget _buildRecurringCard(RecurringTransaction recurring) {
    final category = _categoryCache[recurring.categoryId];
    final isIncome = recurring.type == TransactionType.income;
    final accentColor = isIncome ? Colors.green : Colors.red;

    return Card(
      margin: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          ListTile(
            leading: CircleAvatar(
              backgroundColor: accentColor.withValues(alpha: 0.2),
              child: Icon(
                category != null
                    ? IconPicker.getIcon(category.iconKey)
                    : (isIncome ? Icons.add : Icons.remove),
                color: accentColor,
                size: 20,
              ),
            ),
            title: Row(
              children: [
                Expanded(
                  child: Text(
                    recurring.title,
                    style: const TextStyle(fontWeight: FontWeight.w600),
                  ),
                ),
                if (recurring.requiresConfirmation)
                  Tooltip(
                    message: 'Requires confirmation',
                    child: Icon(
                      Icons.pending_actions,
                      size: 14,
                      color: Colors.amber[700],
                    ),
                  ),
              ],
            ),
            subtitle: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  '${_getFrequencyName(recurring.frequency)} • '
                  'Next: ${_formatDate(recurring.nextDueDate!)}',
                  style: const TextStyle(fontSize: 12),
                ),
                if (recurring.accountId != null &&
                    _accountCache[recurring.accountId] != null) ...[
                  const SizedBox(height: 2),
                  Row(
                    children: [
                      Icon(
                        IconPicker.getIcon(
                          _accountCache[recurring.accountId]!.iconKey,
                        ),
                        size: 10,
                        color: Color(
                          _accountCache[recurring.accountId]!.color,
                        ).withValues(alpha: 0.85),
                      ),
                      const SizedBox(width: 3),
                      Text(
                        _accountCache[recurring.accountId]!.name,
                        style: TextStyle(
                          fontSize: 10,
                          color: Color(
                            _accountCache[recurring.accountId]!.color,
                          ).withValues(alpha: 0.85),
                        ),
                      ),
                    ],
                  ),
                ],
              ],
            ),
            trailing: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    _buildCurrencySymbol(recurring.currency, isIncome),
                    const SizedBox(width: 4),
                    Text(
                      Currencies.fromCode(
                        recurring.currency,
                      ).format(recurring.amount, showSymbol: false),
                      style: TextStyle(
                        fontWeight: FontWeight.bold,
                        color: accentColor,
                        fontSize: 16,
                      ),
                    ),
                  ],
                ),
                if (recurring.currency != CurrencyService.instance.code)
                  Text(
                    recurring.currency,
                    style: TextStyle(
                      fontSize: 10,
                      color: accentColor.withValues(alpha: 0.7),
                    ),
                  ),
              ],
            ),
            onTap: () async {
              final result = await Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (context) =>
                      AddRecurringScreen(recurring: recurring),
                ),
              );
              if (result == true) {
                ref.read(recurringProvider.notifier).loadData();
              }
            },
          ),

          // Record Now button
          Padding(
            padding: const EdgeInsets.fromLTRB(12, 0, 12, 10),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.end,
              children: [
                TextButton.icon(
                  onPressed: () async {
                    final result = await showModalBottomSheet<bool>(
                      context: context,
                      isScrollControlled: true,
                      backgroundColor: Colors.transparent,
                      builder: (_) => Container(
                        decoration: BoxDecoration(
                          color: Theme.of(context).scaffoldBackgroundColor,
                          borderRadius: const BorderRadius.vertical(
                            top: Radius.circular(20),
                          ),
                        ),
                        child: ConfirmTransactionSheet(recurring: recurring),
                      ),
                    );
                    if (result == true) {
                      ref.read(recurringProvider.notifier).loadData();
                      ref.read(moneyProvider.notifier).loadData();
                    }
                  },
                  icon: Icon(
                    Icons.play_circle_outline,
                    size: 16,
                    color: accentColor,
                  ),
                  label: Text(
                    'Record Now',
                    style: TextStyle(fontSize: 12, color: accentColor),
                  ),
                  style: TextButton.styleFrom(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 4,
                    ),
                    minimumSize: const Size(0, 28),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  String _getFrequencyName(RecurringFrequency frequency) {
    switch (frequency) {
      case RecurringFrequency.daily:
        return 'Daily';
      case RecurringFrequency.weekly:
        return 'Weekly';
      case RecurringFrequency.biWeekly:
        return 'Bi-weekly';
      case RecurringFrequency.monthly:
        return 'Monthly';
      case RecurringFrequency.quarterly:
        return 'Quarterly';
      case RecurringFrequency.semiAnnually:
        return 'Semi-annual';
      case RecurringFrequency.yearly:
        return 'Yearly';
    }
  }

  String _formatDate(DateTime date) {
    return '${date.day}/${date.month}/${date.year}';
  }

  Widget _buildCurrencySymbol(String currencyCode, bool isIncome) {
    final currency = Currencies.fromCode(currencyCode);
    final color = isIncome ? Colors.green : Colors.red;

    if (currency.pngAsset != null) {
      return Image.asset(
        currency.pngAsset!,
        width: 14,
        height: 14,
        color: color,
        colorBlendMode: BlendMode.srcIn,
      );
    } else {
      return Text(
        currency.symbol,
        style: TextStyle(
          fontSize: 14,
          fontWeight: FontWeight.bold,
          color: color,
        ),
      );
    }
  }
}
