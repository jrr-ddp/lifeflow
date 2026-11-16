/// View models for a single account's activity history.
///
/// An [AccountHistoryEntry] is one row: a transaction, one leg of a transfer,
/// or the synthetic opening-balance row. It is a plain view model — not an
/// Isar collection — built on demand by
/// `AccountRepository.getAccountHistory`.
library;

/// What kind of movement a row represents.
enum AccountHistoryKind { opening, income, expense, transferIn, transferOut }

/// Where a row came from — decides which editor opens on tap.
enum AccountHistorySource { opening, transaction, transfer }

/// Why a row is not reflected in the running balance (null when it is).
enum AccountHistoryExclusion {
  /// Transaction still pending confirmation.
  pending,

  /// Transaction currency differs from the account currency.
  otherCurrency,

  /// Movement type the account's balance formula ignores
  /// (e.g. income booked against a credit card, or a transfer out of one).
  notApplicable,
}

class AccountHistoryEntry {
  AccountHistoryEntry({
    required this.date,
    required this.kind,
    required this.source,
    required this.sourceId,
    required this.title,
    required this.currency,
    required this.amount,
    required this.isInflow,
    required this.signedDelta,
    required this.countedInBalance,
    this.note,
    this.counterpartyAccountId,
    this.counterpartyName,
    this.exclusion,
    this.runningBalance,
    this.categoryId,
    this.categoryIconKey,
    this.categoryColorValue,
  });

  /// The (primary) category of a transaction row — null for transfers and
  /// the opening row. Used only to draw the row's icon and colour.
  final int? categoryId;
  final String? categoryIconKey;
  final int? categoryColorValue;

  final DateTime date;
  final AccountHistoryKind kind;
  final AccountHistorySource source;

  /// `transaction.id` / `transfer.id`; `0` for the opening row.
  final int sourceId;

  final String title;
  final String? note;

  final String currency;

  /// Always non-negative, in [currency].
  final double amount;

  /// True when money moves *into* the account as the user reads it
  /// (income, incoming transfer / card payment). Drives colour + label.
  final bool isInflow;

  /// Effect on the account's running figure (balance for asset accounts,
  /// amount owed for credit cards). `0` when [countedInBalance] is false.
  final double signedDelta;

  final bool countedInBalance;
  final AccountHistoryExclusion? exclusion;

  final int? counterpartyAccountId;
  final String? counterpartyName;

  /// Running figure *after* this entry. Null on non-counted rows.
  double? runningBalance;

  bool get isTransfer =>
      kind == AccountHistoryKind.transferIn ||
      kind == AccountHistoryKind.transferOut;
}
