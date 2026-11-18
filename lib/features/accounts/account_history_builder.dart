import '../../data/models/account.dart';
import '../../data/models/transaction.dart';
import '../../data/models/transfer.dart';
import 'account_balance.dart';
import 'account_history_entry.dart';

String? _cleanNote(String? raw) {
  final trimmed = raw?.trim();
  return (trimmed == null || trimmed.isEmpty) ? null : trimmed;
}

/// Pure builder for an account's activity history — no database access, so it
/// is directly unit-testable. [AccountRepository.getAccountHistory] fetches the
/// rows from Isar and delegates here.
///
/// Returns newest-first, with the synthetic opening row (any account with a
/// non-zero initial balance; "Already owed when added" on a card) always
/// last. Running balance is accumulated oldest-first from the initial balance
/// (for a card: the amount owed) using [computeAccountBalance]'s rules:
/// pending and currency-mismatched transactions are still listed and
/// flagged, but excluded from the running total and left without a
/// `runningBalance`.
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
    }
    final counted = exclusion == null;

    // Category label. For a split transaction show the primary category with a
    // "+N" suffix, matching how the Money list renders it.
    final splitCount = t.categorySplits?.length ?? 0;
    final baseName = categoryNamesById[t.categoryId] ?? 'Uncategorised';
    final title = splitCount > 1 ? '$baseName +${splitCount - 1}' : baseName;

    // Effect on the running figure.
    //   asset account : +income / −expense
    //   credit card   : a purchase raises the amount owed, a refund or
    //                   cashback lowers it
    final delta = cardOrAccountDelta(
      isCard: isCard,
      inflow: isIncome,
      amount: t.amount,
    );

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
    // From a card this is a cash withdrawal: it raises the amount owed.
    entries.add(
      AccountHistoryEntry(
        date: tr.date,
        kind: AccountHistoryKind.transferOut,
        source: AccountHistorySource.transfer,
        sourceId: tr.id,
        title: isCard
            ? 'Cash to ${accountNamesById[tr.toAccountId] ?? 'account'}'
            : 'Transfer to ${accountNamesById[tr.toAccountId] ?? 'account'}',
        note: _cleanNote(tr.note),
        currency: tr.currency,
        amount: tr.amount,
        isInflow: false,
        signedDelta: cardOrAccountDelta(
          isCard: isCard,
          inflow: false,
          amount: tr.amount,
        ),
        countedInBalance: true,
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

  // Running figure follows computeAccountBalance exactly: for a card it is
  // the amount owed (below zero = in credit), starting from what was
  // already owed when the card was added.
  final openingBalance = account.initialBalance;
  var running = openingBalance;
  for (final e in entries) {
    if (!e.countedInBalance) continue;
    running += e.signedDelta;
    e.runningBalance = running;
  }

  // Newest-first for display.
  final result = entries.reversed.toList();

  // Opening row goes last (it is the oldest point in time).
  if (account.initialBalance != 0) {
    result.add(
      AccountHistoryEntry(
        date: account.createdAt,
        kind: AccountHistoryKind.opening,
        source: AccountHistorySource.opening,
        sourceId: 0,
        title: isCard ? 'Already owed when added' : 'Opening balance',
        currency: accountCurrency,
        amount: account.initialBalance.abs(),
        // For a card, an amount already owed is money out.
        isInflow: isCard
            ? account.initialBalance < 0
            : account.initialBalance >= 0,
        signedDelta: 0,
        countedInBalance: true,
        runningBalance: openingBalance,
      ),
    );
  }

  return result;
}
