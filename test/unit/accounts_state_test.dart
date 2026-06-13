import 'package:flutter_test/flutter_test.dart';
import 'package:lifeflow/features/accounts/accounts_controller.dart';
import 'package:lifeflow/data/models/account.dart';

Account _makeAccount({
  required int id,
  AccountType type = AccountType.bankAccount,
  String currency = 'AED',
}) {
  final acc = Account()
    ..id = id
    ..uid = 'uid-$id'
    ..name = 'Account $id'
    ..type = type
    ..currency = currency
    ..initialBalance = 0
    ..createdAt = DateTime.now()
    ..updatedAt = DateTime.now();
  return acc;
}

void main() {
  // ── isMultiCurrency ───────────────────────────────────────────────────────────
  group('AccountsState.isMultiCurrency', () {
    test('returns false when all accounts share one currency', () {
      final a1 = _makeAccount(id: 1, currency: 'AED');
      final a2 = _makeAccount(id: 2, currency: 'AED');
      final state = AccountsState(accounts: [a1, a2]);
      expect(state.isMultiCurrency, isFalse);
    });

    test('returns true when accounts have different currencies', () {
      final a1 = _makeAccount(id: 1, currency: 'AED');
      final a2 = _makeAccount(id: 2, currency: 'USD');
      final state = AccountsState(accounts: [a1, a2]);
      expect(state.isMultiCurrency, isTrue);
    });

    test('returns false when no accounts exist', () {
      const state = AccountsState();
      expect(state.isMultiCurrency, isFalse);
    });
  });

  // ── totalAssets / totalDebt / netWorth ────────────────────────────────────────
  group('AccountsState financial totals', () {
    test('totalAssets sums non-credit-card balances', () {
      final bank = _makeAccount(id: 1, type: AccountType.bankAccount);
      final savings = _makeAccount(id: 2, type: AccountType.savings);
      final credit = _makeAccount(id: 3, type: AccountType.creditCard);

      final state = AccountsState(
        accounts: [bank, savings, credit],
        balances: {1: 5000, 2: 3000, 3: 2000},
      );
      expect(state.totalAssets, closeTo(8000, 0.001));
    });

    test('totalDebt sums credit card balances', () {
      final bank = _makeAccount(id: 1, type: AccountType.bankAccount);
      final credit = _makeAccount(id: 2, type: AccountType.creditCard);

      final state = AccountsState(
        accounts: [bank, credit],
        balances: {1: 5000, 2: 1500},
      );
      expect(state.totalDebt, closeTo(1500, 0.001));
    });

    test('netWorth = totalAssets - totalDebt', () {
      final bank = _makeAccount(id: 1, type: AccountType.bankAccount);
      final credit = _makeAccount(id: 2, type: AccountType.creditCard);

      final state = AccountsState(
        accounts: [bank, credit],
        balances: {1: 10000, 2: 3000},
      );
      expect(state.netWorth, closeTo(7000, 0.001));
    });

    test('netWorth is zero when no accounts', () {
      const state = AccountsState();
      expect(state.netWorth, closeTo(0, 0.001));
    });
  });

  // ── netWorthByCurrency ────────────────────────────────────────────────────────
  group('AccountsState.netWorthByCurrency', () {
    test('credit card balance subtracts from net worth', () {
      final bank = _makeAccount(id: 1, type: AccountType.bankAccount, currency: 'AED');
      final credit = _makeAccount(id: 2, type: AccountType.creditCard, currency: 'AED');

      final state = AccountsState(
        accounts: [bank, credit],
        balances: {1: 8000, 2: 2000},
      );
      expect(state.netWorthByCurrency['AED'], closeTo(6000, 0.001));
    });

    test('separates by currency', () {
      final aedBank = _makeAccount(id: 1, type: AccountType.bankAccount, currency: 'AED');
      final usdBank = _makeAccount(id: 2, type: AccountType.bankAccount, currency: 'USD');

      final state = AccountsState(
        accounts: [aedBank, usdBank],
        balances: {1: 5000, 2: 300},
      );
      expect(state.netWorthByCurrency['AED'], closeTo(5000, 0.001));
      expect(state.netWorthByCurrency['USD'], closeTo(300, 0.001));
    });
  });

  // ── totalAssetsByCurrency / totalDebtByCurrency ───────────────────────────────
  group('AccountsState currency breakdowns', () {
    test('totalAssetsByCurrency excludes credit cards', () {
      final bank = _makeAccount(id: 1, type: AccountType.bankAccount, currency: 'AED');
      final credit = _makeAccount(id: 2, type: AccountType.creditCard, currency: 'AED');

      final state = AccountsState(
        accounts: [bank, credit],
        balances: {1: 6000, 2: 1000},
      );
      expect(state.totalAssetsByCurrency['AED'], closeTo(6000, 0.001));
    });

    test('totalDebtByCurrency only includes credit cards', () {
      final bank = _makeAccount(id: 1, type: AccountType.bankAccount, currency: 'AED');
      final credit = _makeAccount(id: 2, type: AccountType.creditCard, currency: 'AED');

      final state = AccountsState(
        accounts: [bank, credit],
        balances: {1: 6000, 2: 1500},
      );
      expect(state.totalDebtByCurrency['AED'], closeTo(1500, 0.001));
    });
  });

  // ── copyWith ──────────────────────────────────────────────────────────────────
  group('AccountsState.copyWith', () {
    test('preserves unchanged fields', () {
      final acc = _makeAccount(id: 1);
      final state = AccountsState(accounts: [acc], isLoading: true);
      final updated = state.copyWith(isLoading: false);
      expect(updated.accounts, contains(acc));
      expect(updated.isLoading, isFalse);
    });
  });
}
