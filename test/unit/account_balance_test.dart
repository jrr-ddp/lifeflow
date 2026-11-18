import 'package:flutter_test/flutter_test.dart';
import 'package:lifeflow/data/models/account.dart';
import 'package:lifeflow/data/models/transaction.dart';
import 'package:lifeflow/data/models/transfer.dart';
import 'package:lifeflow/features/accounts/account_balance.dart';
import 'package:lifeflow/features/accounts/account_history_builder.dart';

Account _account(AccountType type, {double initial = 0}) => Account()
  ..id = 1
  ..uid = 'a1'
  ..name = type == AccountType.creditCard ? 'Visa Card' : 'Main Bank'
  ..type = type
  ..currency = 'AED'
  ..initialBalance = initial
  ..createdAt = DateTime(2026, 1, 1)
  ..updatedAt = DateTime(2026, 1, 1);

var _nextId = 1;

Transaction _txn(
  TransactionType type,
  double amount, {
  bool pending = false,
  String currency = 'AED',
}) => Transaction()
  ..id = _nextId++
  ..uid = 't$_nextId'
  ..type = type
  ..amount = amount
  ..currency = currency
  ..categoryId = 1
  ..accountId = 1
  ..isPending = pending
  ..date = DateTime(2026, 11, _nextId.clamp(1, 28))
  ..createdAt = DateTime(2026, 11, 1)
  ..updatedAt = DateTime(2026, 11, 1);

Transfer _transfer(double amount, {required int from, required int to}) =>
    Transfer()
      ..id = _nextId++
      ..uid = 'tr$_nextId'
      ..fromAccountId = from
      ..toAccountId = to
      ..amount = amount
      ..date = DateTime(2026, 11, _nextId.clamp(1, 28))
      ..createdAt = DateTime(2026, 11, 1);

double _balance(
  Account a, {
  List<Transaction> txns = const [],
  List<Transfer> out = const [],
  List<Transfer> inn = const [],
}) => computeAccountBalance(
  account: a,
  transactions: txns,
  transfersOut: out,
  transfersIn: inn,
);

void main() {
  group('Bank account (unchanged rules)', () {
    test('opening + income − expenses − out + in', () {
      final bank = _account(AccountType.bankAccount, initial: 1000);
      expect(
        _balance(
          bank,
          txns: [
            _txn(TransactionType.income, 500),
            _txn(TransactionType.expense, 200),
          ],
          out: [_transfer(100, from: 1, to: 2)],
          inn: [_transfer(50, from: 2, to: 1)],
        ),
        1250,
      );
    });

    test('pending and other-currency entries do not count', () {
      final bank = _account(AccountType.bankAccount);
      expect(
        _balance(
          bank,
          txns: [
            _txn(TransactionType.expense, 80, pending: true),
            _txn(TransactionType.expense, 80, currency: 'INR'),
          ],
        ),
        0,
      );
    });
  });

  group('Credit card: amount owed', () {
    test('purchases raise it, payments (transfers in) lower it', () {
      final card = _account(AccountType.creditCard);
      expect(
        _balance(
          card,
          txns: [_txn(TransactionType.expense, 2340)],
          inn: [_transfer(1000, from: 2, to: 1)],
        ),
        1340,
      );
    });

    test('a refund or cashback (income on the card) lowers it', () {
      final card = _account(AccountType.creditCard);
      expect(
        _balance(
          card,
          txns: [
            _txn(TransactionType.expense, 500),
            _txn(TransactionType.income, 120),
          ],
        ),
        380,
      );
    });

    test('a cash withdrawal (transfer out of the card) raises it', () {
      final card = _account(AccountType.creditCard);
      expect(
        _balance(
          card,
          txns: [_txn(TransactionType.expense, 100)],
          out: [_transfer(300, from: 1, to: 2)],
        ),
        400,
      );
    });

    test('paying more than owed leaves a credit (below zero)', () {
      final card = _account(AccountType.creditCard);
      final owed = _balance(
        card,
        txns: [_txn(TransactionType.expense, 200)],
        inn: [_transfer(250, from: 2, to: 1)],
      );
      expect(owed, -50);
      expect(cardBalanceLabel(owed), ('Credit', 50.0));
      expect(cardBalanceLabel(120), ('Owed', 120.0));
    });

    test('starts from the amount already owed when the card was added', () {
      final card = _account(AccountType.creditCard, initial: 1500);
      expect(_balance(card), 1500);
      expect(_balance(card, inn: [_transfer(1500, from: 2, to: 1)]), 0);
    });

    test('a pending purchase does not count yet', () {
      final card = _account(AccountType.creditCard);
      expect(
        _balance(
          card,
          txns: [_txn(TransactionType.expense, 90, pending: true)],
        ),
        0,
      );
    });
  });

  group('History agrees with the balance', () {
    test('card: running figure ends at the same amount owed', () {
      final card = _account(AccountType.creditCard, initial: 1000);
      final txns = [
        _txn(TransactionType.expense, 400),
        _txn(TransactionType.income, 50),
      ];
      final out = [_transfer(200, from: 1, to: 2)];
      final inn = [_transfer(600, from: 2, to: 1)];
      final history = buildAccountHistory(
        account: card,
        transactions: txns,
        transfersOut: out,
        transfersIn: inn,
        accountNamesById: const {2: 'Main Bank'},
        categoryNamesById: const {1: 'Shopping'},
      );
      final latest = history.firstWhere((e) => e.runningBalance != null);
      expect(
        latest.runningBalance,
        _balance(card, txns: txns, out: out, inn: inn),
      );
      expect(latest.runningBalance, 950);
      // The opening row explains the starting 1,000.
      expect(history.last.title, 'Already owed when added');
      expect(history.every((e) => e.countedInBalance), isTrue);
    });
  });
}
