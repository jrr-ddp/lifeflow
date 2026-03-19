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
import '../../data/repositories/category_repository.dart';
import '../../data/models/category.dart';

class RecurringTransactionsTab extends ConsumerStatefulWidget {
  const RecurringTransactionsTab({super.key});

  @override
  ConsumerState<RecurringTransactionsTab> createState() =>
      _RecurringTransactionsTabState();
}

class _RecurringTransactionsTabState
    extends ConsumerState<RecurringTransactionsTab> {
  final _categoryRepo = CategoryRepository();
  Map<int, Category> _categoryCache = {};

  @override
  void initState() {
    super.initState();
    _loadCategories();
    Future.microtask(() {
      ref.read(recurringProvider.notifier).loadData();
    });
  }

  Future<void> _loadCategories() async {
    final categories = await _categoryRepo.getAll();
    setState(() {
      _categoryCache = {for (var cat in categories) cat.id: cat};
    });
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

    return Card(
      margin: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      child: ListTile(
        leading: CircleAvatar(
          backgroundColor: isIncome
              ? Colors.green.withOpacity(0.2)
              : Colors.red.withOpacity(0.2),
          child: Icon(
            category != null
                ? IconPicker.getIcon(category.iconKey)
                : (isIncome ? Icons.add : Icons.remove),
            color: isIncome ? Colors.green : Colors.red,
            size: 20,
          ),
        ),
        title: Text(
          recurring.title,
          style: const TextStyle(fontWeight: FontWeight.w600),
        ),
        subtitle: Text(
          '${_getFrequencyName(recurring.frequency)} • '
          'Next: ${_formatDate(recurring.nextDueDate!)}',
          style: const TextStyle(fontSize: 12),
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
                    color: isIncome ? Colors.green : Colors.red,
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
                  color: (isIncome ? Colors.green : Colors.red).withOpacity(
                    0.7,
                  ),
                ),
              ),
          ],
        ),
        onTap: () async {
          final result = await Navigator.push(
            context,
            MaterialPageRoute(
              builder: (context) => AddRecurringScreen(recurring: recurring),
            ),
          );
          if (result == true) {
            ref.read(recurringProvider.notifier).loadData();
          }
        },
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
