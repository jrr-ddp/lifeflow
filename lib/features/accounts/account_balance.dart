import '../../data/models/account.dart';
import '../../data/models/transaction.dart';
import '../../data/models/transfer.dart';

/// The balance rules for every account, in one place, with no database
/// access so they can be unit-tested. [AccountRepository.getBalance] and the
/// account history (`buildAccountHistory`) both follow these rules.
///
/// Pending transactions and transactions in another currency never count.
///
/// **Bank, savings, cash, wallet** — the money in the account:
/// opening balance + income − expenses − transfers out + transfers in.
///
/// **Credit card** — the amount owed:
/// already owed when added (`initialBalance`) + purchases (expenses)
/// − refunds and cashback (income) − payments (transfers in)
/// + cash withdrawals and balance moves (transfers out).
/// Below zero means the card is in credit (overpaid).
double computeAccountBalance({
  required Account account,
  required Iterable<Transaction> transactions,
  required Iterable<Transfer> transfersOut,
  required Iterable<Transfer> transfersIn,
}) {
  final isCard = account.type == AccountType.creditCard;
  var balance = account.initialBalance;

  for (final t in transactions) {
    if (t.isPending || t.currency != account.currency) continue;
    balance += cardOrAccountDelta(
      isCard: isCard,
      inflow: t.type == TransactionType.income,
      amount: t.amount,
    );
  }
  for (final t in transfersOut) {
    balance += cardOrAccountDelta(
      isCard: isCard,
      inflow: false,
      amount: t.amount,
    );
  }
  for (final t in transfersIn) {
    balance += cardOrAccountDelta(
      isCard: isCard,
      inflow: true,
      amount: t.amount,
    );
  }
  return balance;
}

/// What to call a card's figure and the amount to show: "Owed" normally,
/// "Credit" when the card is overpaid (never a minus sign).
(String, double) cardBalanceLabel(double owed) =>
    owed < 0 ? ('Credit', -owed) : ('Owed', owed);

/// How one movement changes the figure: money in raises an account's
/// balance but lowers what a card owes; money out does the opposite.
double cardOrAccountDelta({
  required bool isCard,
  required bool inflow,
  required double amount,
}) {
  final towardsAccount = inflow ? amount : -amount;
  return isCard ? -towardsAccount : towardsAccount;
}
