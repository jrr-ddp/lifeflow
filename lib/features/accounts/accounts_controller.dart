import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../data/repositories/account_repository.dart';
import '../../data/models/account.dart';
import '../../services/notifications/card_reminder_service.dart';

class AccountsState {
  final List<Account> accounts;
  final Map<int, double> balances;
  final Map<int, double> committedAmounts;

  /// Archived accounts — hidden from the cards, totals and pickers, but kept
  /// with all their history so they can be restored. Their balances are in
  /// [balances] too.
  final List<Account> archived;
  final bool isLoading;
  final String? error;

  const AccountsState({
    this.accounts = const [],
    this.balances = const {},
    this.committedAmounts = const {},
    this.archived = const [],
    this.isLoading = false,
    this.error,
  });

  AccountsState copyWith({
    List<Account>? accounts,
    Map<int, double>? balances,
    Map<int, double>? committedAmounts,
    List<Account>? archived,
    bool? isLoading,
    String? error,
  }) {
    return AccountsState(
      accounts: accounts ?? this.accounts,
      balances: balances ?? this.balances,
      committedAmounts: committedAmounts ?? this.committedAmounts,
      archived: archived ?? this.archived,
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
      final contribution = account.type == AccountType.creditCard
          ? -balance
          : balance;
      result[cur] = (result[cur] ?? 0) + contribution;
    }
    return result;
  }

  /// A card in credit (overpaid) counts as money you have, not as debt.
  double _assetPart(Account a) {
    final b = balances[a.id] ?? 0;
    if (a.type != AccountType.creditCard) return b;
    return b < 0 ? -b : 0;
  }

  double _debtPart(Account a) {
    final b = balances[a.id] ?? 0;
    if (a.type != AccountType.creditCard) return 0;
    return b > 0 ? b : 0;
  }

  Map<String, double> get totalAssetsByCurrency {
    final result = <String, double>{};
    for (final account in accounts) {
      if (account.type != AccountType.creditCard || _assetPart(account) > 0) {
        final cur = account.currency;
        result[cur] = (result[cur] ?? 0) + _assetPart(account);
      }
    }
    return result;
  }

  Map<String, double> get totalDebtByCurrency {
    final result = <String, double>{};
    for (final account in accounts) {
      if (account.type == AccountType.creditCard) {
        final cur = account.currency;
        result[cur] = (result[cur] ?? 0) + _debtPart(account);
      }
    }
    return result;
  }

  // ── Single-currency convenience (only meaningful when !isMultiCurrency) ───

  double get totalAssets =>
      accounts.fold(0.0, (sum, account) => sum + _assetPart(account));

  double get totalDebt =>
      accounts.fold(0.0, (sum, account) => sum + _debtPart(account));

  double get netWorth => totalAssets - totalDebt;
}

class AccountsController extends StateNotifier<AccountsState> {
  AccountsController({AccountRepository? accountRepo, this.onLoaded})
    : _repo = accountRepo ?? AccountRepository(),
      super(const AccountsState());

  final AccountRepository _repo;

  /// Runs after each successful load — the app uses it to re-plan the
  /// credit card payment reminders from the fresh balances.
  final void Function()? onLoaded;

  Future<void> loadData() async {
    state = state.copyWith(isLoading: true, error: null);
    try {
      final accounts = await _repo.getAll();
      final balances = await _repo.getAllBalances();
      final committed = await _repo.getAllCommittedAmounts();
      final archived = (await _repo.getAllIncludingArchived())
          .where((a) => a.isArchived)
          .toList();
      final allBalances = {...balances};
      for (final a in archived) {
        allBalances[a.id] = await _repo.getBalance(a.id);
      }
      state = state.copyWith(
        accounts: accounts,
        balances: allBalances,
        committedAmounts: committed,
        archived: archived,
        isLoading: false,
      );
      onLoaded?.call();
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

  /// Brings an archived account back to the active list.
  Future<void> unarchive(int id) async {
    try {
      await _repo.unarchive(id);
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
      (ref) =>
          AccountsController(onLoaded: CardReminderService.instance.refresh),
    );
