import 'package:isar_community/isar.dart';
import 'package:lifeflow/data/models/transfer.dart';
import 'package:uuid/uuid.dart';
import '../local/isar_service.dart';
import '../../features/accounts/account_history_builder.dart';
import '../../features/accounts/account_history_entry.dart';
import '../models/account.dart';
import '../models/bill.dart';
import '../models/category.dart';
import '../models/transaction.dart';

class AccountRepository {
  final _uuid = const Uuid();

  // ─── Read ────────────────────────────────────────────────────────────────

  /// All active (non-archived) accounts, sorted by name.
  Future<List<Account>> getAll() async {
    final isar = IsarService.db;
    return isar.accounts
        .filter()
        .isArchivedEqualTo(false)
        .sortByName()
        .findAll();
  }

  /// All accounts including archived ones.
  Future<List<Account>> getAllIncludingArchived() async {
    final isar = IsarService.db;
    return isar.accounts.where().sortByName().findAll();
  }

  Future<Account?> getById(int id) async {
    final isar = IsarService.db;
    return isar.accounts.get(id);
  }

  // ─── Write ───────────────────────────────────────────────────────────────

  Future<int> create(Account account) async {
    final isar = IsarService.db;
    account.uid = _uuid.v4();
    account.createdAt = DateTime.now();
    account.updatedAt = DateTime.now();

    return isar.writeTxn(() async {
      return isar.accounts.put(account);
    });
  }

  Future<void> update(Account account) async {
    final isar = IsarService.db;
    account.updatedAt = DateTime.now();

    await isar.writeTxn(() async {
      await isar.accounts.put(account);
    });
  }

  Future<void> archive(int id) async {
    final account = await getById(id);
    if (account == null) return;
    account.isArchived = true;
    account.archivedAt = DateTime.now();
    await update(account);
  }

  Future<void> unarchive(int id) async {
    final account = await getById(id);
    if (account == null) return;
    account.isArchived = false;
    account.archivedAt = null;
    await update(account);
  }

  /// Hard-deletes an account only when it has no transactions or transfers.
  /// Returns true if deleted, false if it has references and was left intact.
  Future<bool> deleteIfEmpty(int id) async {
    final isar = IsarService.db;

    final hasTransactions =
        await isar.transactions.filter().accountIdEqualTo(id).count() > 0;

    final hasTransfersOut =
        await isar.transfers.filter().fromAccountIdEqualTo(id).count() > 0;

    final hasTransfersIn =
        await isar.transfers.filter().toAccountIdEqualTo(id).count() > 0;

    if (hasTransactions || hasTransfersOut || hasTransfersIn) return false;

    await isar.writeTxn(() async {
      await isar.accounts.delete(id);
    });
    return true;
  }

  // ─── Balance calculation ─────────────────────────────────────────────────

  /// Returns the current balance for an account.
  ///
  /// For credit cards: positive = amount currently owed to the card.
  /// For all other types: positive = available balance.
  Future<double> getBalance(int id) async {
    final account = await getById(id);
    if (account == null) return 0;

    return account.type == AccountType.creditCard
        ? _calcCreditCardOwed(account)
        : _calcRegularBalance(account);
  }

  Future<double> _calcRegularBalance(Account account) async {
    final isar = IsarService.db;

    final transactions = await isar.transactions
        .filter()
        .accountIdEqualTo(account.id)
        .findAll();

    final transfersOut = await isar.transfers
        .filter()
        .fromAccountIdEqualTo(account.id)
        .findAll();

    final transfersIn = await isar.transfers
        .filter()
        .toAccountIdEqualTo(account.id)
        .findAll();

    double balance = account.initialBalance;

    for (final txn in transactions) {
      if (txn.isPending) continue;
      // Only count transactions whose currency matches the account currency.
      // Mismatched-currency transactions are skipped until exchange rates land.
      if (txn.currency != account.currency) continue;
      balance += txn.type == TransactionType.income ? txn.amount : -txn.amount;
    }

    for (final t in transfersOut) {
      balance -= t.amount;
    }
    for (final t in transfersIn) {
      balance += t.amount;
    }

    return balance;
  }

  Future<double> _calcCreditCardOwed(Account account) async {
    final isar = IsarService.db;

    final expenses = await isar.transactions
        .filter()
        .accountIdEqualTo(account.id)
        .typeEqualTo(TransactionType.expense)
        .findAll();

    final payments = await isar.transfers
        .filter()
        .toAccountIdEqualTo(account.id)
        .findAll();

    double owed = 0;
    for (final txn in expenses) {
      if (!txn.isPending && txn.currency == account.currency) {
        owed += txn.amount;
      }
    }
    for (final t in payments) {
      owed -= t.amount;
    }

    return owed < 0 ? 0 : owed;
  }

  /// Total unpaid bill amounts linked to this account due within the next 30 days.
  Future<double> getCommittedBillsAmount(int accountId) async {
    final isar = IsarService.db;
    final now = DateTime.now();
    final cutoff = now.add(const Duration(days: 30));

    final bills = await isar.bills
        .filter()
        .accountIdEqualTo(accountId)
        .statusEqualTo(BillStatus.pending)
        .nextDueDateBetween(now, cutoff)
        .findAll();

    double total = 0;
    for (final bill in bills) {
      total += bill.amount;
    }
    return total;
  }

  Future<Map<int, double>> getAllCommittedAmounts() async {
    final accounts = await getAll();
    final result = <int, double>{};
    for (final account in accounts) {
      result[account.id] = await getCommittedBillsAmount(account.id);
    }
    return result;
  }

  /// Returns a map of {accountId → balance} for all active accounts.
  Future<Map<int, double>> getAllBalances() async {
    final accounts = await getAll();
    final result = <int, double>{};
    for (final account in accounts) {
      result[account.id] = await getBalance(account.id);
    }
    return result;
  }

  // ─── Activity history ────────────────────────────────────────────────────

  /// Full chronological history for one account: every transaction and every
  /// transfer leg that touched it, plus a synthetic opening-balance row for
  /// non-card accounts with a non-zero initial balance.
  ///
  /// Returned newest-first (opening row always last). The running balance is
  /// accumulated oldest-first from the opening balance — `0` for credit cards,
  /// where the running figure is "amount owed" — and follows the exact same
  /// rules as [getBalance]: pending and currency-mismatched transactions are
  /// still listed but flagged, excluded from the running total, and left
  /// without a `runningBalance`. Likewise movements the balance formula
  /// ignores for a given account type (income or an outgoing transfer on a
  /// credit card).
  Future<List<AccountHistoryEntry>> getAccountHistory(int accountId) async {
    final isar = IsarService.db;
    final account = await getById(accountId);
    if (account == null) return [];

    final txns = await isar.transactions
        .filter()
        .accountIdEqualTo(accountId)
        .findAll();
    final transfersOut = await isar.transfers
        .filter()
        .fromAccountIdEqualTo(accountId)
        .findAll();
    final transfersIn = await isar.transfers
        .filter()
        .toAccountIdEqualTo(accountId)
        .findAll();

    final allAccounts = await isar.accounts.where().findAll();
    final accountNameById = <int, String>{
      for (final a in allAccounts) a.id: a.name,
    };
    final allCats = await isar.categorys.where().findAll();
    final categoryNameById = <int, String>{
      for (final Category c in allCats) c.id: c.name,
    };

    return buildAccountHistory(
      account: account,
      transactions: txns,
      transfersOut: transfersOut,
      transfersIn: transfersIn,
      accountNamesById: accountNameById,
      categoryNamesById: categoryNameById,
      categoryStylesById: {
        for (final Category c in allCats)
          c.id: (iconKey: c.iconKey, colorValue: c.colorValue),
      },
    );
  }
}
