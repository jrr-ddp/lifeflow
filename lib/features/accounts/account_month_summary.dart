import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/utils/category_allocations.dart';
import '../../data/models/account.dart';
import '../../data/models/category.dart';
import '../../data/models/transaction.dart';
import '../../data/repositories/category_repository.dart';
import '../../data/repositories/transaction_repository.dart';
import 'accounts_controller.dart';

/// One category's share of an account's spending this month.
class AccountCategorySpend {
  final int categoryId;
  final String name;
  final String iconKey;
  final int? colorValue;
  final double amount;

  const AccountCategorySpend({
    required this.categoryId,
    required this.name,
    required this.iconKey,
    required this.colorValue,
    required this.amount,
  });
}

/// What one account did in one month: money out, money in, and where the
/// money went (by category). Shown under the account card.
class AccountMonthSummary {
  final double spent;
  final double received;
  final int transactionCount;

  /// Spending by category, largest first.
  final List<AccountCategorySpend> categories;

  const AccountMonthSummary({
    required this.spent,
    required this.received,
    required this.transactionCount,
    required this.categories,
  });

  static const empty = AccountMonthSummary(
    spent: 0,
    received: 0,
    transactionCount: 0,
    categories: [],
  );

  /// Builds the summary for [account] from [transactions] (any set — they
  /// are filtered to this account, [month], confirmed entries and the
  /// account's currency, matching how the account balance is calculated).
  ///
  /// Category totals go through [categoryAllocationsFor] so split
  /// transactions are counted per split, not all under their first category.
  static AccountMonthSummary compute({
    required Account account,
    required DateTime month,
    required Iterable<Transaction> transactions,
    required Map<int, Category> categoriesById,
  }) {
    final start = DateTime(month.year, month.month);
    final end = DateTime(month.year, month.month + 1);

    var spent = 0.0;
    var received = 0.0;
    var count = 0;
    final byCategory = <int, double>{};

    for (final t in transactions) {
      if (t.accountId != account.id) continue;
      if (t.isPending) continue;
      if (t.currency != account.currency) continue;
      if (t.date.isBefore(start) || !t.date.isBefore(end)) continue;

      count++;
      if (t.type == TransactionType.income) {
        received += t.amount;
      } else {
        spent += t.amount;
        for (final a in categoryAllocationsFor(t)) {
          byCategory[a.categoryId] = (byCategory[a.categoryId] ?? 0) + a.amount;
        }
      }
    }

    final categories = [
      for (final e in byCategory.entries)
        if (e.value > 0)
          AccountCategorySpend(
            categoryId: e.key,
            name: categoriesById[e.key]?.name ?? 'Other',
            iconKey: categoriesById[e.key]?.iconKey ?? 'category',
            colorValue: categoriesById[e.key]?.colorValue,
            amount: e.value,
          ),
    ]..sort((a, b) => b.amount.compareTo(a.amount));

    return AccountMonthSummary(
      spent: spent,
      received: received,
      transactionCount: count,
      categories: categories,
    );
  }
}

/// This month's summary for every active account, keyed by account id.
/// Re-computed whenever the accounts list reloads (after an edit, transfer
/// or pull-to-refresh).
final accountMonthSummariesProvider =
    FutureProvider.autoDispose<Map<int, AccountMonthSummary>>((ref) async {
      final accounts = ref.watch(accountsProvider.select((s) => s.accounts));
      if (accounts.isEmpty) return const {};
      final now = DateTime.now();
      final transactions = await TransactionRepository().getByMonth(now);
      final categories = await CategoryRepository().getAll();
      final byId = {for (final c in categories) c.id: c};
      return {
        for (final a in accounts)
          a.id: AccountMonthSummary.compute(
            account: a,
            month: now,
            transactions: transactions,
            categoriesById: byId,
          ),
      };
    });
