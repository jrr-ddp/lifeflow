import 'package:flutter_test/flutter_test.dart';
import 'package:lifeflow/data/models/account.dart';
import 'package:lifeflow/data/models/transaction.dart';
import 'package:lifeflow/data/models/transfer.dart';
import 'package:lifeflow/features/accounts/card_reminders.dart';

Account _card({
  int? closing = 20,
  int? due = 10,
  double owedWhenAdded = 0,
  bool off = false,
  bool archived = false,
  AccountType type = AccountType.creditCard,
}) => Account()
  ..id = 7
  ..uid = 'c7'
  ..name = 'Visa Card'
  ..type = type
  ..currency = 'AED'
  ..initialBalance = owedWhenAdded
  ..statementClosingDay = closing
  ..paymentDueDay = due
  ..cardRemindersOff = off
  ..isArchived = archived
  ..createdAt = DateTime(2026, 1, 1)
  ..updatedAt = DateTime(2026, 1, 1);

var _id = 1;

Transaction _spend(double amount, DateTime date) => Transaction()
  ..id = _id++
  ..uid = 't$_id'
  ..type = TransactionType.expense
  ..amount = amount
  ..currency = 'AED'
  ..categoryId = 1
  ..accountId = 7
  ..date = date
  ..createdAt = date
  ..updatedAt = date;

Transfer _pay(double amount, DateTime date) => Transfer()
  ..id = _id++
  ..uid = 'tr$_id'
  ..fromAccountId = 1
  ..toAccountId = 7
  ..amount = amount
  ..date = date
  ..createdAt = date;

List<CardReminder> _plan(
  Account card,
  DateTime now, {
  List<Transaction> txns = const [],
  List<Transfer> paid = const [],
}) => planCardReminders(
  card: card,
  transactions: txns,
  transfersOut: const [],
  transfersIn: paid,
  now: now,
);

void main() {
  group('dates', () {
    test('day in a short month moves to its last day', () {
      expect(cardDayInMonth(2026, 2, 31), DateTime(2026, 2, 28));
      expect(cardDayInMonth(2026, 13, 5), DateTime(2027, 1, 5));
    });

    test('next due date is this month or the next', () {
      expect(
        nextCardDueDate(10, DateTime(2026, 11, 5)),
        DateTime(2026, 11, 10),
      );
      expect(
        nextCardDueDate(10, DateTime(2026, 11, 10)),
        DateTime(2026, 11, 10),
      );
      expect(
        nextCardDueDate(10, DateTime(2026, 11, 11)),
        DateTime(2026, 12, 10),
      );
    });

    test('statement date: month before when closing is after due', () {
      expect(
        statementDateFor(20, DateTime(2026, 12, 10)),
        DateTime(2026, 11, 20),
      );
      expect(
        statementDateFor(1, DateTime(2026, 12, 25)),
        DateTime(2026, 12, 1),
      );
    });

    test('payload round trip', () {
      final p = cardReminderPayload(7, 1340.5);
      expect(parseCardReminderPayload(p), (cardId: 7, amount: 1340.5));
      expect(parseCardReminderPayload('bill_3'), isNull);
      expect(parseCardReminderPayload(null), isNull);
    });
  });

  group('planCardReminders', () {
    test('after the statement: 3 days before and on the due day', () {
      // Statement 20 Nov, due 10 Dec. Spent 500 before the statement and
      // 200 after it (that belongs to the next statement).
      final r = _plan(
        _card(),
        DateTime(2026, 11, 25, 12),
        txns: [
          _spend(500, DateTime(2026, 11, 15)),
          _spend(200, DateTime(2026, 11, 22)),
        ],
      );
      final soon = r.firstWhere((e) => e.kind == CardReminderKind.dueSoon);
      final today = r.firstWhere((e) => e.kind == CardReminderKind.dueToday);
      expect(soon.when, DateTime(2026, 12, 7, 9));
      expect(today.when, DateTime(2026, 12, 10, 9));
      expect(soon.amount, 500);
      expect(today.amount, 500);
      // Next statement day (20 Dec) for everything owed now.
      final st = r.firstWhere((e) => e.kind == CardReminderKind.statement);
      expect(st.when, DateTime(2026, 12, 20, 9));
      expect(st.amount, 700);
    });

    test('statement paid in full: no due reminders', () {
      final r = _plan(
        _card(),
        DateTime(2026, 11, 25, 12),
        txns: [_spend(500, DateTime(2026, 11, 15))],
        paid: [_pay(500, DateTime(2026, 11, 24))],
      );
      expect(r.where((e) => e.kind != CardReminderKind.statement), isEmpty);
    });

    test('part paid: reminds for what is left', () {
      final r = _plan(
        _card(),
        DateTime(2026, 11, 25, 12),
        txns: [_spend(500, DateTime(2026, 11, 15))],
        paid: [_pay(300, DateTime(2026, 11, 24))],
      );
      expect(
        r.firstWhere((e) => e.kind == CardReminderKind.dueToday).amount,
        200,
      );
    });

    test('card owes nothing: no reminders at all', () {
      expect(_plan(_card(), DateTime(2026, 11, 25, 12)), isEmpty);
    });

    test('amount already owed when added counts', () {
      final r = _plan(_card(owedWhenAdded: 900), DateTime(2026, 11, 25, 12));
      expect(
        r.firstWhere((e) => e.kind == CardReminderKind.dueSoon).amount,
        900,
      );
    });

    test('before the statement closes: uses what is owed now', () {
      // 5 Nov: next due is 10 Nov (statement 20 Oct, already closed) —
      // the spend on 3 Nov is after it, so nothing is due on 10 Nov.
      final r = _plan(
        _card(),
        DateTime(2026, 11, 5, 12),
        txns: [_spend(400, DateTime(2026, 11, 3))],
      );
      expect(r.where((e) => e.kind != CardReminderKind.statement), isEmpty);
      final st = r.single;
      expect(st.when, DateTime(2026, 11, 20, 9));
      expect(st.amount, 400);
      expect(st.body, contains('10 Dec'));
    });

    test('no closing day: due reminders for what is owed now', () {
      final r = _plan(
        _card(closing: null),
        DateTime(2026, 11, 25, 12),
        txns: [_spend(250, DateTime(2026, 11, 24))],
      );
      expect(r.map((e) => e.kind), [
        CardReminderKind.dueSoon,
        CardReminderKind.dueToday,
      ]);
      expect(r.first.amount, 250);
    });

    test('times already passed are skipped', () {
      // 10 Dec at 10 AM: today's 9 AM reminder has gone; next due is 10 Dec
      // itself (still today), so only the next statement day is left.
      final r = _plan(
        _card(),
        DateTime(2026, 12, 10, 10),
        txns: [_spend(500, DateTime(2026, 11, 15))],
      );
      expect(r.map((e) => e.kind), [CardReminderKind.statement]);
    });

    test('nothing when off, archived, no due day or not a card', () {
      final now = DateTime(2026, 11, 25, 12);
      final txns = [_spend(500, DateTime(2026, 11, 15))];
      expect(_plan(_card(off: true), now, txns: txns), isEmpty);
      expect(_plan(_card(archived: true), now, txns: txns), isEmpty);
      expect(_plan(_card(due: null), now, txns: txns), isEmpty);
      expect(
        _plan(_card(type: AccountType.bankAccount), now, txns: txns),
        isEmpty,
      );
    });

    test('ids are unique per card and kind', () {
      final ids = {
        for (final k in CardReminderKind.values)
          cardReminderNotificationId(7, k),
        for (final k in CardReminderKind.values)
          cardReminderNotificationId(8, k),
      };
      expect(ids.length, 6);
    });
  });
}
