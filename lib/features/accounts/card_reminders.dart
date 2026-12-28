import 'dart:math' as math;

import 'package:intl/intl.dart';

import '../../data/models/account.dart';
import '../../data/models/currency_model.dart';
import '../../data/models/transaction.dart';
import '../../data/models/transfer.dart';
import 'account_balance.dart';

/// Which of a card's three payment reminders this is.
enum CardReminderKind { statement, dueSoon, dueToday }

/// One payment reminder for a credit card, worked out by
/// [planCardReminders] and scheduled by `CardReminderService`.
class CardReminder {
  final int cardId;
  final CardReminderKind kind;

  /// When it fires (9 AM local time).
  final DateTime when;

  /// The amount to pay, also used to prefill the transfer when tapped.
  final double amount;
  final String title;
  final String body;

  const CardReminder({
    required this.cardId,
    required this.kind,
    required this.when,
    required this.amount,
    required this.title,
    required this.body,
  });

  /// Notification id, unique per card and kind and far above the ranges the
  /// bill, service and task reminders use.
  int get notificationId => cardReminderNotificationId(cardId, kind);

  /// Notification payload: tapping it opens a payment transfer to the card.
  String get payload => cardReminderPayload(cardId, amount);

  @override
  String toString() => 'CardReminder($kind, $when, $amount)';
}

const int _cardReminderIdBase = 1900000000;

int cardReminderNotificationId(int cardId, CardReminderKind kind) =>
    _cardReminderIdBase + cardId * 3 + kind.index;

const String cardReminderPayloadPrefix = 'card_pay:';

String cardReminderPayload(int cardId, double amount) =>
    '$cardReminderPayloadPrefix$cardId:${amount.toStringAsFixed(2)}';

/// Reads a payload made by [cardReminderPayload]; null if it isn't one.
({int cardId, double amount})? parseCardReminderPayload(String? payload) {
  if (payload == null || !payload.startsWith(cardReminderPayloadPrefix)) {
    return null;
  }
  final parts = payload.substring(cardReminderPayloadPrefix.length).split(':');
  if (parts.length != 2) return null;
  final id = int.tryParse(parts[0]);
  final amount = double.tryParse(parts[1]);
  if (id == null || amount == null) return null;
  return (cardId: id, amount: amount);
}

/// [day] in the given month, moved back to the last day of a shorter month
/// (31 → 30 Nov, 28/29 Feb). [month] may be outside 1–12.
DateTime cardDayInMonth(int year, int month, int day) {
  final first = DateTime(year, month);
  final last = DateTime(first.year, first.month + 1, 0).day;
  return DateTime(first.year, first.month, math.min(day, last));
}

/// The next payment due date on or after [today] (date only).
DateTime nextCardDueDate(int dueDay, DateTime today) {
  final d = DateTime(today.year, today.month, today.day);
  final thisMonth = cardDayInMonth(d.year, d.month, dueDay);
  return thisMonth.isBefore(d)
      ? cardDayInMonth(d.year, d.month + 1, dueDay)
      : thisMonth;
}

/// The statement date that the payment due on [dueDate] belongs to: the
/// last closing day before it (same month when closing comes first in the
/// month, else the month before).
DateTime statementDateFor(int closingDay, DateTime dueDate) {
  var s = cardDayInMonth(dueDate.year, dueDate.month, closingDay);
  if (!s.isBefore(dueDate)) {
    s = cardDayInMonth(dueDate.year, dueDate.month - 1, closingDay);
  }
  return s;
}

/// What is still to pay for the statement that closed on [statementDate]:
/// what the card owed at the end of that day, less payments (transfers in)
/// made after it, and never more than the card owes now.
double statementAmountDue({
  required Account card,
  required DateTime statementDate,
  required Iterable<Transaction> transactions,
  required Iterable<Transfer> transfersOut,
  required Iterable<Transfer> transfersIn,
}) {
  final cutoff = DateTime(
    statementDate.year,
    statementDate.month,
    statementDate.day + 1,
  );
  bool upToStatement(DateTime d) => d.isBefore(cutoff);

  final owedAtStatement = computeAccountBalance(
    account: card,
    transactions: transactions.where((t) => upToStatement(t.date)),
    transfersOut: transfersOut.where((t) => upToStatement(t.date)),
    transfersIn: transfersIn.where((t) => upToStatement(t.date)),
  );
  final paidSince = transfersIn
      .where((t) => !upToStatement(t.date))
      .fold<double>(0, (sum, t) => sum + t.amount);
  final owedNow = computeAccountBalance(
    account: card,
    transactions: transactions,
    transfersOut: transfersOut,
    transfersIn: transfersIn,
  );
  return math.min(owedAtStatement - paidSince, owedNow);
}

/// The payment reminders to schedule for one credit card from [now]:
///
/// * **Statement day** (9 AM): "statement is ready — you owe X, due d MMM".
///   Only when the card has a statement closing day and owes something.
/// * **3 days before the due date** and **on the due date** (9 AM), for the
///   amount still to pay on the latest statement. Skipped once that is paid.
///
/// Nothing for a card that is archived, has reminders turned off or has no
/// payment due day. Without a closing day the due reminders use the amount
/// owed now. Amounts are as of [now]; the schedule is rebuilt whenever the
/// data changes, so they stay current.
List<CardReminder> planCardReminders({
  required Account card,
  required Iterable<Transaction> transactions,
  required Iterable<Transfer> transfersOut,
  required Iterable<Transfer> transfersIn,
  required DateTime now,
}) {
  final dueDay = card.paymentDueDay;
  if (card.type != AccountType.creditCard ||
      card.isArchived ||
      card.cardRemindersOff ||
      dueDay == null ||
      dueDay < 1 ||
      dueDay > 31) {
    return const [];
  }
  final closingDay = card.statementClosingDay;
  final hasClosing = closingDay != null && closingDay >= 1 && closingDay <= 31;

  final today = DateTime(now.year, now.month, now.day);
  final cur = Currencies.fromCode(card.currency);
  String money(double v) => cur.format(v);
  String day(DateTime d) => DateFormat('d MMM').format(d);
  DateTime at9(DateTime d) => DateTime(d.year, d.month, d.day, 9);

  final owedNow = computeAccountBalance(
    account: card,
    transactions: transactions,
    transfersOut: transfersOut,
    transfersIn: transfersIn,
  );

  final result = <CardReminder>[];

  // ── Statement day ─────────────────────────────────────────────────────────
  if (hasClosing && owedNow > 0.005) {
    var statement = cardDayInMonth(today.year, today.month, closingDay);
    if (statement.isBefore(today)) {
      statement = cardDayInMonth(today.year, today.month + 1, closingDay);
    }
    final fire = at9(statement);
    if (fire.isAfter(now)) {
      // The payment that this statement asks for.
      var due = cardDayInMonth(statement.year, statement.month, dueDay);
      if (!due.isAfter(statement)) {
        due = cardDayInMonth(statement.year, statement.month + 1, dueDay);
      }
      result.add(
        CardReminder(
          cardId: card.id,
          kind: CardReminderKind.statement,
          when: fire,
          amount: owedNow,
          title: '${card.name}: statement day',
          body:
              'You owe ${money(owedNow)} on ${card.name}. '
              'Pay by ${day(due)}.',
        ),
      );
    }
  }

  // ── Due soon / due today ──────────────────────────────────────────────────
  final due = nextCardDueDate(dueDay, today);
  final double toPay;
  if (hasClosing) {
    final statement = statementDateFor(closingDay, due);
    toPay = statement.isBefore(today)
        ? statementAmountDue(
            card: card,
            statementDate: statement,
            transactions: transactions,
            transfersOut: transfersOut,
            transfersIn: transfersIn,
          )
        // Statement not closed yet: what is owed now is the best guess, and
        // the schedule is redone whenever something changes.
        : owedNow;
  } else {
    toPay = owedNow;
  }

  if (toPay > 0.005) {
    final soon = at9(due.subtract(const Duration(days: 3)));
    if (soon.isAfter(now)) {
      result.add(
        CardReminder(
          cardId: card.id,
          kind: CardReminderKind.dueSoon,
          when: soon,
          amount: toPay,
          title: '${card.name}: payment due in 3 days',
          body:
              'Pay ${money(toPay)} by ${day(due)}. Tap to record the '
              'payment.',
        ),
      );
    }
    final onDay = at9(due);
    if (onDay.isAfter(now)) {
      result.add(
        CardReminder(
          cardId: card.id,
          kind: CardReminderKind.dueToday,
          when: onDay,
          amount: toPay,
          title: '${card.name}: payment due today',
          body:
              'Pay ${money(toPay)} today to avoid late fees. Tap to '
              'record the payment.',
        ),
      );
    }
  }

  return result;
}
