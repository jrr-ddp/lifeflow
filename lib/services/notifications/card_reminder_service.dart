import 'package:flutter/foundation.dart';
import 'package:isar_community/isar.dart';

import '../../data/local/isar_service.dart';
import '../../data/models/account.dart';
import '../../data/models/transaction.dart';
import '../../data/models/transfer.dart';
import '../../features/accounts/card_reminders.dart';
import 'notification_service.dart';

/// Keeps every credit card's payment reminders (statement day, 3 days
/// before the due date, due date) in line with the data. [refresh] cancels
/// the scheduled ones and plans them again from the current balances, so it
/// is called whenever accounts load and when the app goes to the background.
class CardReminderService {
  CardReminderService._();
  static final CardReminderService instance = CardReminderService._();

  Future<void>? _running;
  bool _again = false;

  /// Re-plans all card reminders. Calls made while one is running are
  /// merged into a single follow-up run. Never throws.
  Future<void> refresh() {
    if (_running != null) {
      _again = true;
      return _running!;
    }
    final run = _loop();
    _running = run;
    return run;
  }

  Future<void> _loop() async {
    try {
      do {
        _again = false;
        await _refreshOnce();
      } while (_again);
    } catch (e, st) {
      if (kDebugMode) {
        debugPrint('CardReminderService.refresh failed: $e');
        debugPrint(st.toString());
      }
    } finally {
      _running = null;
    }
  }

  Future<void> _refreshOnce() async {
    final isar = IsarService.db;
    final notifications = NotificationService.instance;

    final cards = await isar.accounts
        .filter()
        .typeEqualTo(AccountType.creditCard)
        .findAll();
    final now = DateTime.now();
    final plans = <CardReminder>[];
    for (final card in cards) {
      plans.addAll(
        planCardReminders(
          card: card,
          transactions: await isar.transactions
              .filter()
              .accountIdEqualTo(card.id)
              .findAll(),
          transfersOut: await isar.transfers
              .filter()
              .fromAccountIdEqualTo(card.id)
              .findAll(),
          transfersIn: await isar.transfers
              .filter()
              .toAccountIdEqualTo(card.id)
              .findAll(),
          now: now,
        ),
      );
    }

    await notifications.replaceCardReminders(plans);
  }
}
