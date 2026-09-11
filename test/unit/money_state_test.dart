import 'package:flutter_test/flutter_test.dart';
import 'package:lifeflow/features/money/money_controller.dart';
import 'package:lifeflow/data/models/transaction.dart';

Transaction _makeTx({
  required TransactionType type,
  required double amount,
  required String currency,
  required DateTime date,
  bool isPending = false,
}) {
  final tx = Transaction()
    ..uid = 'uid-${DateTime.now().microsecondsSinceEpoch}-${amount.hashCode}'
    ..type = type
    ..amount = amount
    ..currency = currency
    ..date = date
    ..scope = TransactionScope.personal
    ..categoryId = 1
    ..isPending = isPending
    ..createdAt = DateTime.now()
    ..updatedAt = DateTime.now();
  return tx;
}

void main() {
  final june2025 = DateTime(2025, 6, 15);
  final may2025 = DateTime(2025, 5, 15);

  // ── expenses / incomes ────────────────────────────────────────────────────────
  group('MoneyState.expenses', () {
    test('returns only expenses for selected month', () {
      final state = MoneyState(
        selectedMonth: june2025,
        transactions: [
          _makeTx(type: TransactionType.expense, amount: 100, currency: 'AED', date: june2025),
          _makeTx(type: TransactionType.income, amount: 500, currency: 'AED', date: june2025),
          _makeTx(type: TransactionType.expense, amount: 200, currency: 'AED', date: may2025),
        ],
      );
      expect(state.expenses.length, 1);
      expect(state.expenses.first.amount, 100);
    });

    test('excludes pending transactions from expenses', () {
      final state = MoneyState(
        selectedMonth: june2025,
        transactions: [
          _makeTx(type: TransactionType.expense, amount: 50, currency: 'AED', date: june2025, isPending: true),
        ],
      );
      expect(state.expenses, isEmpty);
    });

    test('returns empty when no expenses', () {
      final state = MoneyState(
        selectedMonth: june2025,
        transactions: [
          _makeTx(type: TransactionType.income, amount: 1000, currency: 'AED', date: june2025),
        ],
      );
      expect(state.expenses, isEmpty);
    });
  });

  group('MoneyState.incomes', () {
    test('returns only incomes for selected month', () {
      final state = MoneyState(
        selectedMonth: june2025,
        transactions: [
          _makeTx(type: TransactionType.income, amount: 3000, currency: 'AED', date: june2025),
          _makeTx(type: TransactionType.expense, amount: 100, currency: 'AED', date: june2025),
        ],
      );
      expect(state.incomes.length, 1);
      expect(state.incomes.first.amount, 3000);
    });

    test('excludes pending incomes', () {
      final state = MoneyState(
        selectedMonth: june2025,
        transactions: [
          _makeTx(type: TransactionType.income, amount: 3000, currency: 'AED', date: june2025, isPending: true),
        ],
      );
      expect(state.incomes, isEmpty);
    });
  });

  // ── currency aggregations ─────────────────────────────────────────────────────
  group('MoneyState.totalIncomeByCurrency', () {
    test('sums income per currency', () {
      final state = MoneyState(
        selectedMonth: june2025,
        transactions: [
          _makeTx(type: TransactionType.income, amount: 1000, currency: 'AED', date: june2025),
          _makeTx(type: TransactionType.income, amount: 500, currency: 'AED', date: june2025),
          _makeTx(type: TransactionType.income, amount: 200, currency: 'USD', date: june2025),
        ],
      );
      final result = state.totalIncomeByCurrency;
      expect(result['AED'], closeTo(1500, 0.001));
      expect(result['USD'], closeTo(200, 0.001));
    });

    test('returns empty map when no income', () {
      final state = MoneyState(
        selectedMonth: june2025,
        transactions: [
          _makeTx(type: TransactionType.expense, amount: 100, currency: 'AED', date: june2025),
        ],
      );
      expect(state.totalIncomeByCurrency, isEmpty);
    });
  });

  group('MoneyState.totalExpenseByCurrency', () {
    test('sums expenses per currency', () {
      final state = MoneyState(
        selectedMonth: june2025,
        transactions: [
          _makeTx(type: TransactionType.expense, amount: 200, currency: 'AED', date: june2025),
          _makeTx(type: TransactionType.expense, amount: 300, currency: 'AED', date: june2025),
        ],
      );
      expect(state.totalExpenseByCurrency['AED'], closeTo(500, 0.001));
    });
  });

  group('MoneyState.balanceByCurrency', () {
    test('calculates balance only for currencies with income', () {
      final state = MoneyState(
        selectedMonth: june2025,
        transactions: [
          _makeTx(type: TransactionType.income, amount: 3000, currency: 'AED', date: june2025),
          _makeTx(type: TransactionType.expense, amount: 500, currency: 'AED', date: june2025),
          _makeTx(type: TransactionType.expense, amount: 100, currency: 'USD', date: june2025),
        ],
      );
      final balance = state.balanceByCurrency;
      expect(balance['AED'], closeTo(2500, 0.001));
      expect(balance.containsKey('USD'), isFalse); // no USD income
    });

    test('balance is negative when expenses exceed income', () {
      final state = MoneyState(
        selectedMonth: june2025,
        transactions: [
          _makeTx(type: TransactionType.income, amount: 100, currency: 'AED', date: june2025),
          _makeTx(type: TransactionType.expense, amount: 500, currency: 'AED', date: june2025),
        ],
      );
      expect(state.balanceByCurrency['AED'], closeTo(-400, 0.001));
    });
  });

  group('MoneyState.pendingIncomes / pendingExpenses', () {
    test('returns only pending income entries', () {
      final state = MoneyState(
        selectedMonth: june2025,
        transactions: [
          _makeTx(type: TransactionType.income, amount: 1000, currency: 'AED', date: june2025, isPending: true),
          _makeTx(type: TransactionType.income, amount: 2000, currency: 'AED', date: june2025, isPending: false),
        ],
      );
      expect(state.pendingIncomes.length, 1);
      expect(state.pendingIncomes.first.amount, 1000);
    });

    test('returns only pending expense entries', () {
      final state = MoneyState(
        selectedMonth: june2025,
        transactions: [
          _makeTx(type: TransactionType.expense, amount: 50, currency: 'AED', date: june2025, isPending: true),
          _makeTx(type: TransactionType.expense, amount: 100, currency: 'AED', date: june2025, isPending: false),
        ],
      );
      expect(state.pendingExpenses.length, 1);
      expect(state.pendingExpenses.first.amount, 50);
    });

    test('excludes a pending entry dated in another (past) month', () {
      final state = MoneyState(
        selectedMonth: june2025,
        transactions: [
          _makeTx(type: TransactionType.income, amount: 1000, currency: 'AED', date: may2025, isPending: true),
        ],
      );
      // Viewing June, the entry belongs to May and June is not the real
      // current month, so it must not appear.
      expect(state.pendingIncomes, isEmpty);
    });

    test('shows an overdue pending entry when viewing the current month', () {
      final now = DateTime.now();
      final thisMonth = DateTime(now.year, now.month, 15);
      final lastMonthOverdue = DateTime(now.year, now.month - 1, 10);
      final state = MoneyState(
        selectedMonth: thisMonth,
        transactions: [
          _makeTx(type: TransactionType.expense, amount: 75, currency: 'AED', date: lastMonthOverdue, isPending: true),
        ],
      );
      expect(state.pendingExpenses.length, 1);
      expect(state.pendingExpenses.first.amount, 75);
    });

    test('hides an entry snoozed to a future date, even in its own month', () {
      // "Skip / Remind later" pushes the expected date forward; the banner
      // must stay hidden until that date actually arrives, or it's no
      // different from confirming it wasn't there at all.
      final now = DateTime.now();
      final today = DateTime(now.year, now.month, now.day);
      final tomorrow = today.add(const Duration(days: 1));
      final state = MoneyState(
        selectedMonth: today,
        transactions: [
          _makeTx(type: TransactionType.expense, amount: 250, currency: 'AED', date: tomorrow, isPending: true),
        ],
      );
      expect(state.pendingExpenses, isEmpty);
    });

    test('shows a snoozed entry again once its date arrives', () {
      final now = DateTime.now();
      final today = DateTime(now.year, now.month, now.day);
      final state = MoneyState(
        selectedMonth: today,
        transactions: [
          _makeTx(type: TransactionType.expense, amount: 250, currency: 'AED', date: today, isPending: true),
        ],
      );
      expect(state.pendingExpenses.length, 1);
    });
  });

  group('MoneyState.recentTransactions', () {
    test('returns at most 5 unique-category transactions', () {
      final txs = List.generate(
        10,
        (i) => _makeTx(
          type: TransactionType.expense,
          amount: i * 10.0 + 1,
          currency: 'AED',
          date: june2025.subtract(Duration(days: i)),
        )..categoryId = i,
      );
      final state = MoneyState(selectedMonth: june2025, transactions: txs);
      expect(state.recentTransactions.length, 5);
    });
  });

  group('MoneyState.copyWith', () {
    test('keeps unchanged fields when using copyWith', () {
      final state = MoneyState(
        selectedMonth: june2025,
        isLoading: true,
      );
      final updated = state.copyWith(isLoading: false);
      expect(updated.selectedMonth, june2025);
      expect(updated.isLoading, isFalse);
    });
  });
}
