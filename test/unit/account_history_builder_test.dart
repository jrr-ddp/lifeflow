import 'package:flutter_test/flutter_test.dart';
import 'package:lifeflow/data/models/account.dart';
import 'package:lifeflow/data/models/transaction.dart';
import 'package:lifeflow/data/models/transfer.dart';
import 'package:lifeflow/features/accounts/account_history_builder.dart';
import 'package:lifeflow/features/accounts/account_history_entry.dart';

Account _account({
  int id = 1,
  AccountType type = AccountType.bankAccount,
  String currency = 'AED',
  double initialBalance = 0,
}) {
  return Account()
    ..id = id
    ..uid = 'acc-$id'
    ..name = 'Account $id'
    ..type = type
    ..currency = currency
    ..initialBalance = initialBalance
    ..createdAt = DateTime(2020, 1, 1)
    ..updatedAt = DateTime(2020, 1, 1);
}

Transaction _txn({
  required int id,
  required TransactionType type,
  required double amount,
  required DateTime date,
  int accountId = 1,
  int categoryId = 10,
  String currency = 'AED',
  bool isPending = false,
  String? note,
}) {
  return Transaction()
    ..id = id
    ..uid = 'txn-$id'
    ..type = type
    ..date = date
    ..amount = amount
    ..currency = currency
    ..categoryId = categoryId
    ..scope = TransactionScope.personal
    ..isPersonal = true
    ..isPending = isPending
    ..note = note
    ..accountId = accountId
    ..createdAt = date
    ..updatedAt = date;
}

Transfer _transfer({
  required int id,
  required int fromAccountId,
  required int toAccountId,
  required double amount,
  required DateTime date,
  String currency = 'AED',
  String? note,
}) {
  return Transfer()
    ..id = id
    ..uid = 'tr-$id'
    ..fromAccountId = fromAccountId
    ..toAccountId = toAccountId
    ..amount = amount
    ..currency = currency
    ..date = date
    ..note = note
    ..createdAt = date;
}

const _names = {1: 'Main Bank', 2: 'Wallet', 3: 'Visa'};
const _cats = {10: 'Groceries', 11: 'Salary'};

List<AccountHistoryEntry> _build(
  Account account, {
  List<Transaction> transactions = const [],
  List<Transfer> transfersOut = const [],
  List<Transfer> transfersIn = const [],
}) {
  return buildAccountHistory(
    account: account,
    transactions: transactions,
    transfersOut: transfersOut,
    transfersIn: transfersIn,
    accountNamesById: _names,
    categoryNamesById: _cats,
  );
}

void main() {
  group('buildAccountHistory — bank account', () {
    test('income adds and expense subtracts, newest-first, running balance', () {
      final acc = _account(initialBalance: 1000);
      final entries = _build(
        acc,
        transactions: [
          _txn(
            id: 1,
            type: TransactionType.income,
            amount: 500,
            date: DateTime(2024, 1, 10),
            categoryId: 11,
          ),
          _txn(
            id: 2,
            type: TransactionType.expense,
            amount: 200,
            date: DateTime(2024, 1, 20),
          ),
        ],
      );

      // newest-first: expense, income, then opening row last
      expect(entries.map((e) => e.sourceId), [2, 1, 0]);
      expect(entries[0].kind, AccountHistoryKind.expense);
      expect(entries[0].isInflow, isFalse);
      expect(entries[0].runningBalance, closeTo(1300, 0.001)); // 1000+500-200
      expect(entries[1].kind, AccountHistoryKind.income);
      expect(entries[1].runningBalance, closeTo(1500, 0.001)); // 1000+500
      expect(entries[1].title, 'Salary');

      final opening = entries.last;
      expect(opening.kind, AccountHistoryKind.opening);
      expect(opening.runningBalance, closeTo(1000, 0.001));
      expect(opening.amount, closeTo(1000, 0.001));
    });

    test('no opening row when initial balance is zero', () {
      final acc = _account(initialBalance: 0);
      final entries = _build(
        acc,
        transactions: [
          _txn(
            id: 1,
            type: TransactionType.income,
            amount: 100,
            date: DateTime(2024, 1, 1),
          ),
        ],
      );
      expect(
        entries.where((e) => e.kind == AccountHistoryKind.opening),
        isEmpty,
      );
      expect(entries.single.runningBalance, closeTo(100, 0.001));
    });

    test('final running balance reconciles with the getBalance formula', () {
      final acc = _account(initialBalance: 1000);
      final txns = [
        _txn(id: 1, type: TransactionType.income, amount: 800, date: DateTime(2024, 1, 5)),
        _txn(id: 2, type: TransactionType.expense, amount: 150, date: DateTime(2024, 1, 6)),
        _txn(id: 3, type: TransactionType.expense, amount: 50, date: DateTime(2024, 1, 7)),
      ];
      final out = [
        _transfer(id: 1, fromAccountId: 1, toAccountId: 2, amount: 300, date: DateTime(2024, 1, 8)),
      ];
      final inbound = [
        _transfer(id: 2, fromAccountId: 2, toAccountId: 1, amount: 75, date: DateTime(2024, 1, 9)),
      ];

      final entries = _build(acc, transactions: txns, transfersOut: out, transfersIn: inbound);

      // 1000 + 800 - 150 - 50 - 300 + 75 = 1375
      final newest = entries.first;
      expect(newest.runningBalance, closeTo(1375, 0.001));
    });

    test('pending transaction is listed but excluded from the running balance', () {
      final acc = _account(initialBalance: 0);
      final entries = _build(
        acc,
        transactions: [
          _txn(id: 1, type: TransactionType.income, amount: 100, date: DateTime(2024, 1, 1)),
          _txn(
            id: 2,
            type: TransactionType.expense,
            amount: 40,
            date: DateTime(2024, 1, 2),
            isPending: true,
          ),
        ],
      );

      final pending = entries.firstWhere((e) => e.sourceId == 2);
      expect(pending.countedInBalance, isFalse);
      expect(pending.exclusion, AccountHistoryExclusion.pending);
      expect(pending.runningBalance, isNull);

      final counted = entries.firstWhere((e) => e.sourceId == 1);
      expect(counted.runningBalance, closeTo(100, 0.001));
    });

    test('currency-mismatched transaction is flagged and excluded', () {
      final acc = _account(currency: 'AED', initialBalance: 0);
      final entries = _build(
        acc,
        transactions: [
          _txn(
            id: 1,
            type: TransactionType.expense,
            amount: 30,
            date: DateTime(2024, 1, 1),
            currency: 'USD',
          ),
        ],
      );
      expect(entries.single.countedInBalance, isFalse);
      expect(entries.single.exclusion, AccountHistoryExclusion.otherCurrency);
      expect(entries.single.runningBalance, isNull);
    });

    test('outgoing and incoming transfers get readable counterparty titles', () {
      final acc = _account(initialBalance: 0);
      final entries = _build(
        acc,
        transfersOut: [
          _transfer(id: 1, fromAccountId: 1, toAccountId: 2, amount: 100, date: DateTime(2024, 1, 2)),
        ],
        transfersIn: [
          _transfer(id: 2, fromAccountId: 2, toAccountId: 1, amount: 60, date: DateTime(2024, 1, 1)),
        ],
      );

      final out = entries.firstWhere((e) => e.kind == AccountHistoryKind.transferOut);
      expect(out.title, 'Transfer to Wallet');
      expect(out.isInflow, isFalse);
      expect(out.counterpartyAccountId, 2);

      final inbound = entries.firstWhere((e) => e.kind == AccountHistoryKind.transferIn);
      expect(inbound.title, 'Transfer from Wallet');
      expect(inbound.isInflow, isTrue);
    });

    test('unknown counterparty falls back to "account"', () {
      final acc = _account(initialBalance: 0);
      final entries = _build(
        acc,
        transfersOut: [
          _transfer(id: 1, fromAccountId: 1, toAccountId: 99, amount: 10, date: DateTime(2024, 1, 1)),
        ],
      );
      expect(entries.single.title, 'Transfer to account');
    });

    test('split transaction shows the primary category with a "+N" suffix', () {
      final acc = _account(initialBalance: 0);
      final tx = _txn(
        id: 1,
        type: TransactionType.expense,
        amount: 90,
        date: DateTime(2024, 1, 1),
        categoryId: 10,
      )..categorySplits = [
          CategorySplit()
            ..categoryId = 10
            ..amount = 60,
          CategorySplit()
            ..categoryId = 11
            ..amount = 30,
        ];
      final entries = _build(acc, transactions: [tx]);
      expect(entries.single.title, 'Groceries +1');
    });

    test('unknown category falls back to "Uncategorised"', () {
      final acc = _account(initialBalance: 0);
      final entries = _build(
        acc,
        transactions: [
          _txn(
            id: 1,
            type: TransactionType.expense,
            amount: 5,
            date: DateTime(2024, 1, 1),
            categoryId: 999,
          ),
        ],
      );
      expect(entries.single.title, 'Uncategorised');
    });

    test('blank notes are normalised to null', () {
      final acc = _account(initialBalance: 0);
      final entries = _build(
        acc,
        transactions: [
          _txn(
            id: 1,
            type: TransactionType.expense,
            amount: 5,
            date: DateTime(2024, 1, 1),
            note: '   ',
          ),
        ],
      );
      expect(entries.single.note, isNull);
    });

    test('same-day rows are ordered by source id', () {
      final acc = _account(initialBalance: 0);
      final day = DateTime(2024, 1, 1);
      final entries = _build(
        acc,
        transactions: [
          _txn(id: 3, type: TransactionType.expense, amount: 1, date: day),
          _txn(id: 1, type: TransactionType.expense, amount: 1, date: day),
          _txn(id: 2, type: TransactionType.expense, amount: 1, date: day),
        ],
      );
      // newest-first display => descending source id for a single day
      expect(entries.map((e) => e.sourceId), [3, 2, 1]);
    });
  });

  group('buildAccountHistory — credit card', () {
    test('charges increase owed, payment reduces it, no opening row', () {
      final card = _account(
        id: 3,
        type: AccountType.creditCard,
        initialBalance: 0,
      );
      final entries = _build(
        card,
        transactions: [
          _txn(
            id: 1,
            type: TransactionType.expense,
            amount: 200,
            date: DateTime(2024, 1, 5),
            accountId: 3,
          ),
          _txn(
            id: 2,
            type: TransactionType.expense,
            amount: 50,
            date: DateTime(2024, 1, 10),
            accountId: 3,
          ),
        ],
        transfersIn: [
          _transfer(
            id: 9,
            fromAccountId: 1,
            toAccountId: 3,
            amount: 100,
            date: DateTime(2024, 1, 20),
          ),
        ],
      );

      expect(
        entries.where((e) => e.kind == AccountHistoryKind.opening),
        isEmpty,
      );

      final payment = entries.firstWhere((e) => e.sourceId == 9);
      expect(payment.kind, AccountHistoryKind.transferIn);
      expect(payment.title, 'Payment from Main Bank');
      expect(payment.isInflow, isTrue);
      // owed: 200 + 50 - 100 = 150
      expect(payment.runningBalance, closeTo(150, 0.001));

      final firstCharge = entries.firstWhere((e) => e.sourceId == 1);
      expect(firstCharge.runningBalance, closeTo(200, 0.001));
    });

    test('income on a card (refund/cashback) lowers what is owed', () {
      final card = _account(id: 3, type: AccountType.creditCard);
      final entries = _build(
        card,
        transactions: [
          _txn(
            id: 1,
            type: TransactionType.income,
            amount: 75,
            date: DateTime(2024, 1, 1),
            accountId: 3,
          ),
        ],
      );
      expect(entries.single.countedInBalance, isTrue);
      expect(entries.single.exclusion, isNull);
      expect(entries.single.runningBalance, -75); // in credit
    });

    test('an outgoing transfer from a card (cash) raises what is owed', () {
      final card = _account(id: 3, type: AccountType.creditCard);
      final entries = _build(
        card,
        transfersOut: [
          _transfer(
            id: 1,
            fromAccountId: 3,
            toAccountId: 1,
            amount: 40,
            date: DateTime(2024, 1, 1),
          ),
        ],
      );
      expect(entries.single.countedInBalance, isTrue);
      expect(entries.single.runningBalance, 40);
      expect(entries.single.title, 'Cash to Main Bank');
    });
  });

  test('empty inputs produce an empty history (zero initial balance)', () {
    expect(_build(_account(initialBalance: 0)), isEmpty);
  });
}
