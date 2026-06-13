import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../data/repositories/account_repository.dart';
import '../../data/models/account.dart';

class AccountsState {
  final List<Account> accounts;
  final Map<int, double> balances;
  final Map<int, double> committedAmounts;
  final bool isLoading;
  final String? error;

  const AccountsState({
    this.accounts = const [],
    this.balances = const {},
    this.committedAmounts = const {},
    this.isLoading = false,
    this.error,
  });

  AccountsState copyWith({
    List<Account>? accounts,
    Map<int, double>? balances,
    Map<int, double>? committedAmounts,
    bool? isLoading,
    String? error,
  }) {
    return AccountsState(
      accounts: accounts ?? this.accounts,
      balances: balances ?? this.balances,
      committedAmounts: committedAmounts ?? this.committedAmounts,
      isLoading: isLoading ?? this.isLoading,
      error: error,
    );
  }

  /// True when accounts span more than one currency.
  bool get isMultiCurrency =>
      accounts.map((a) => a.currency).toSet().length > 1;

  // ── Per-currency breakdowns ───────────────────────────────────────────────

  Map<String, double> get netWorthByCurrency {
    final result = <String, double>{};
    for (final account in accounts) {
      final cur = account.currency;
      final balance = balances[account.id] ?? 0;
      final contribution =
          account.type == AccountType.creditCard ? -balance : balance;
      result[cur] = (result[cur] ?? 0) + contribution;
    }
    return result;
  }

  Map<String, double> get totalAssetsByCurrency {
    final result = <String, double>{};
    for (final account in accounts) {
      if (account.type != AccountType.creditCard) {
        final cur = account.currency;
        result[cur] = (result[cur] ?? 0) + (balances[account.id] ?? 0);
      }
    }
    return result;
  }

  Map<String, double> get totalDebtByCurrency {
    final result = <String, double>{};
    for (final account in accounts) {
      if (account.type == AccountType.creditCard) {
        final cur = account.currency;
        result[cur] = (result[cur] ?? 0) + (balances[account.id] ?? 0);
      }
    }
    return result;
  }

  // ── Single-currency convenience (only meaningful when !isMultiCurrency) ───

  double get totalAssets {
    double total = 0;
    for (final account in accounts) {
      if (account.type != AccountType.creditCard) {
        total += balances[account.id] ?? 0;
      }
    }
    return total;
  }

  double get totalDebt {
    double total = 0;
    for (final account in accounts) {
      if (account.type == AccountType.creditCard) {
        total += balances[account.id] ?? 0;
      }
    }
    return total;
  }

  double get netWorth => totalAssets - totalDebt;
}

class AccountsController extends StateNotifier<AccountsState> {
  AccountsController({AccountRepository? accountRepo})
      : _repo = accountRepo ?? AccountRepository(),
        super(const AccountsState());

  final AccountRepository _repo;

  Future<void> loadData() async {
    state = state.copyWith(isLoading: true, error: null);
    try {
      final accounts = await _repo.getAll();
      final balances = await _repo.getAllBalances();
      final committed = await _repo.getAllCommittedAmounts();
      state = state.copyWith(
        accounts: accounts,
        balances: balances,
        committedAmounts: committed,
        isLoading: false,
      );
    } catch (e) {
      state = state.copyWith(isLoading: false, error: e.toString());
    }
  }

  Future<void> archive(int id) async {
    try {
      await _repo.archive(id);
      await loadData();
    } catch (e) {
      state = state.copyWith(error: e.toString());
    }
  }

  /// Returns true if deleted, false if account still has transactions/transfers.
  Future<bool> deleteIfEmpty(int id) async {
    try {
      final deleted = await _repo.deleteIfEmpty(id);
      if (deleted) await loadData();
      return deleted;
    } catch (e) {
      state = state.copyWith(error: e.toString());
      return false;
    }
  }
}

final accountsProvider =
    StateNotifierProvider<AccountsController, AccountsState>(
      (ref) => AccountsController(),
    );
