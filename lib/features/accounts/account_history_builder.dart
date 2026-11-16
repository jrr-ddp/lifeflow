import '../../data/models/account.dart';
import '../../data/models/transaction.dart';
import '../../data/models/transfer.dart';
import 'account_history_entry.dart';

String? _cleanNote(String? raw) {
  final trimmed = raw?.trim();
  return (trimmed == null || trimmed.isEmpty) ? null : trimmed;
}

/// Pure builder for an account's activity history — no database access, so it
/// is directly unit-testable. [AccountRepository.getAccountHistory] fetches the
/// rows from Isar and delegates here.
///
/// Returns newest-first, with the synthetic opening-balance row (non-card
/// accounts with a non-zero initial balance) always last. Running balance is
/// accumulated oldest-first from the opening balance (`0` for credit cards,
/// where the figure is "amount owed") and follows the same inclusion rules as
/// `getBalance`: pending and currency-mismatched transactions — and movements
/// the balance formula ignores for the account type (income or an outgoing
/// transfer on a credit card) — are still listed and flagged, but excluded
/// from the running total and left without a `runningBalance`.
List<AccountHistoryEntry> buildAccountHistory({
  required Account account,
  required List<Transaction> transactions,
  required List<Transfer> transfersOut,
  required List<Transfer> transfersIn,
  required Map<int, String> accountNamesById,
  required Map<int, String> categoryNamesById,
  Map<int, ({String iconKey, int? colorValue})> categoryStylesById = const {},
}) {
  final isCard = account.type == AccountType.creditCard;
  final accountCurrency = account.currency;

  final entries = <AccountHistoryEntry>[];

  // ── Transactions ────────────────────────────────────────────────────────
  for (final t in transactions) {
    final isIncome = t.type == TransactionType.income;
    final mismatch = t.currency != accountCurrency;

    AccountHistoryExclusion? exclusion;
    if (t.isPending) {
      exclusion = AccountHistoryExclusion.pending;
    } else if (mismatch) {
      exclusion = AccountHistoryExclusion.otherCurrency;
    } else if (isCard && isIncome) {
      // _calcCreditCardOwed only looks at expenses.
      exclusion = AccountHistoryExclusion.notApplicable;
    }
    final counted = exclusion == null;

    // Category label. For a split transaction show the primary category with a
    // "+N" suffix, matching how the Money list renders it.
    final splitCount = t.categorySplits?.length ?? 0;
    final baseName = categoryNamesById[t.categoryId] ?? 'Uncategorised';
    final title = splitCount > 1 ? '$baseName +${splitCount - 1}' : baseName;

    // Effect on the running figure.
    //   asset account : +income / −expense
    //   credit card   : an expense (charge) increases the amount owed
    final double delta;
    if (isCard) {
      delta = t.amount; // only reached when counted → always an expense
    } else {
      delta = isIncome ? t.amount : -t.amount;
    }

    entries.add(
      AccountHistoryEntry(
        date: t.date,
        kind: isIncome ? AccountHistoryKind.income : AccountHistoryKind.expense,
        source: AccountHistorySource.transaction,
        sourceId: t.id,
        title: title,
        note: _cleanNote(t.note),
        currency: t.currency,
        amount: t.amount,
        isInflow: isIncome,
        signedDelta: counted ? delta : 0,
        countedInBalance: counted,
        exclusion: exclusion,
        categoryId: t.categoryId,
        categoryIconKey: categoryStylesById[t.categoryId]?.iconKey,
        categoryColorValue: categoryStylesById[t.categoryId]?.colorValue,
      ),
    );
  }

  // ── Transfers out (this account is the source) ──────────────────────────
  for (final tr in transfersOut) {
    // _calcCreditCardOwed ignores outgoing transfers from a card.
    final exclusion = isCard ? AccountHistoryExclusion.notApplicable : null;
    final counted = exclusion == null;
    entries.add(
      AccountHistoryEntry(
        date: tr.date,
        kind: AccountHistoryKind.transferOut,
        source: AccountHistorySource.transfer,
        sourceId: tr.id,
        title: 'Transfer to ${accountNamesById[tr.toAccountId] ?? 'account'}',
        note: _cleanNote(tr.note),
        currency: tr.currency,
        amount: tr.amount,
        isInflow: false,
        signedDelta: counted ? -tr.amount : 0,
        countedInBalance: counted,
        exclusion: exclusion,
        counterpartyAccountId: tr.toAccountId,
        counterpartyName: accountNamesById[tr.toAccountId],
      ),
    );
  }

  // ── Transfers in (this account receives) ────────────────────────────────
  for (final tr in transfersIn) {
    // On a credit card an incoming transfer is a payment → reduces owed.
    entries.add(
      AccountHistoryEntry(
        date: tr.date,
        kind: AccountHistoryKind.transferIn,
        source: AccountHistorySource.transfer,
        sourceId: tr.id,
        title: isCard
            ? 'Payment from ${accountNamesById[tr.fromAccountId] ?? 'account'}'
            : 'Transfer from ${accountNamesById[tr.fromAccountId] ?? 'account'}',
        note: _cleanNote(tr.note),
        currency: tr.currency,
        amount: tr.amount,
        isInflow: true,
        signedDelta: isCard ? -tr.amount : tr.amount,
        countedInBalance: true,
        counterpartyAccountId: tr.fromAccountId,
        counterpartyName: accountNamesById[tr.fromAccountId],
      ),
    );
  }

  // ── Sort oldest-first, accumulate the running figure ────────────────────
  entries.sort((a, b) {
    final byDate = a.date.compareTo(b.date);
    if (byDate != 0) return byDate;
    return a.sourceId.compareTo(b.sourceId);
  });

  // Running figure is a true ledger: for a card it is the amount owed and may
  // briefly go negative if the card is overpaid (a credit balance).
  // getBalance() clamps that final figure to zero; the history does not, so
  // the two agree in every normal case and the ledger stays honest in the
  // overpaid edge case.
  final openingBalance = isCard ? 0.0 : account.initialBalance;
  var running = openingBalance;
  for (final e in entries) {
    if (!e.countedInBalance) continue;
    running += e.signedDelta;
    e.runningBalance = running;
  }

  // Newest-first for display.
  final result = entries.reversed.toList();

  // Opening row goes last (it is the oldest point in time).
  if (!isCard && account.initialBalance != 0) {
    result.add(
      AccountHistoryEntry(
        date: account.createdAt,
        kind: AccountHistoryKind.opening,
        source: AccountHistorySource.opening,
        sourceId: 0,
        title: 'Opening balance',
        currency: accountCurrency,
        amount: account.initialBalance.abs(),
        isInflow: account.initialBalance >= 0,
        signedDelta: 0,
        countedInBalance: true,
        runningBalance: openingBalance,
      ),
    );
  }

  return result;
}
