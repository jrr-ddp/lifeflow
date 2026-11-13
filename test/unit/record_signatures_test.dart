import 'package:flutter_test/flutter_test.dart';
import 'package:lifeflow/core/utils/record_signatures.dart';
import 'package:lifeflow/data/models/transaction.dart';
import 'package:lifeflow/data/models/bill.dart';
import 'package:lifeflow/data/models/asset.dart';
import 'package:lifeflow/data/models/service_record.dart';
import 'package:lifeflow/data/models/recurring_transaction.dart';
import 'package:lifeflow/data/models/transfer.dart';

// These signatures are what stop a Merge-mode JSON restore, or a re-run CSV
// import, from duplicating every record on a second pass — the exact bug
// class fixed for JSON restore (commit d36eb0d) and then found to still be
// present in CSV import (no dedup at all) during a pre-production audit.
// createdAt/updatedAt are deliberately excluded from every signature since
// import always rewrites them to DateTime.now(), which would otherwise make
// every re-import look "new".
void main() {
  Transaction makeTx({
    TransactionType type = TransactionType.expense,
    DateTime? date,
    double amount = 100,
    String currency = 'AED',
    int categoryId = 1,
    String? note,
  }) {
    return Transaction()
      ..type = type
      ..date = date ?? DateTime(2026, 1, 1)
      ..amount = amount
      ..currency = currency
      ..categoryId = categoryId
      ..scope = TransactionScope.personal
      ..isPersonal = true
      ..note = note
      ..createdAt = DateTime.now()
      ..updatedAt = DateTime.now();
  }

  Bill makeBill({
    String name = 'Rent',
    double amount = 500,
    String currency = 'AED',
    DateTime? dueDate,
  }) {
    final due = dueDate ?? DateTime(2026, 1, 1);
    return Bill()
      ..name = name
      ..amount = amount
      ..currency = currency
      ..categoryId = 1
      ..dueDate = due
      ..nextDueDate = due
      ..recurrence = BillRecurrence.monthly
      ..status = BillStatus.pending
      ..createdAt = DateTime.now()
      ..updatedAt = DateTime.now();
  }

  ServiceRecord makeService({
    int assetId = 1,
    String serviceType = 'Oil Change',
    DateTime? lastServiceDate,
  }) {
    return ServiceRecord()
      ..assetId = assetId
      ..serviceType = serviceType
      ..lastServiceDate = lastServiceDate ?? DateTime(2026, 1, 1)
      ..intervalDays = 90
      ..createdAt = DateTime.now()
      ..updatedAt = DateTime.now();
  }

  RecurringTransaction makeRecurring({
    String title = 'Netflix',
    double amount = 15,
    DateTime? startDate,
    RecurringFrequency frequency = RecurringFrequency.monthly,
  }) {
    return RecurringTransaction()
      ..title = title
      ..amount = amount
      ..currency = 'AED'
      ..categoryId = 1
      ..type = TransactionType.expense
      ..scope = TransactionScope.personal
      ..frequency = frequency
      ..startDate = startDate ?? DateTime(2026, 1, 1)
      ..isActive = true
      ..createdAt = DateTime.now()
      ..updatedAt = DateTime.now();
  }

  Transfer makeTransfer({
    int fromAccountId = 1,
    int toAccountId = 2,
    double amount = 200,
    DateTime? date,
  }) {
    return Transfer()
      ..fromAccountId = fromAccountId
      ..toAccountId = toAccountId
      ..amount = amount
      ..currency = 'AED'
      ..date = date ?? DateTime(2026, 1, 1)
      ..createdAt = DateTime.now();
  }

  group('assetSignature', () {
    test('identical name+group produce the same signature', () {
      final a = Asset()..name = 'Car'..group = AssetGroup.vehicle..createdAt = DateTime.now();
      final b = Asset()..name = 'Car'..group = AssetGroup.vehicle..createdAt = DateTime(2020);
      expect(assetSignature(a), assetSignature(b));
    });

    test('different group produces a different signature', () {
      final a = Asset()..name = 'Car'..group = AssetGroup.vehicle..createdAt = DateTime.now();
      final b = Asset()..name = 'Car'..group = AssetGroup.home..createdAt = DateTime.now();
      expect(assetSignature(a), isNot(assetSignature(b)));
    });
  });

  group('transactionSignature', () {
    test('two transactions built from the same values match', () {
      final a = makeTx(note: 'Groceries');
      final b = makeTx(note: 'Groceries');
      expect(transactionSignature(a), transactionSignature(b));
    });

    test('ignores createdAt/updatedAt so re-import looks identical', () {
      final a = makeTx()..createdAt = DateTime(2020)..updatedAt = DateTime(2020);
      final b = makeTx()..createdAt = DateTime(2030)..updatedAt = DateTime(2030);
      expect(transactionSignature(a), transactionSignature(b));
    });

    test('different amount produces a different signature', () {
      final a = makeTx(amount: 100);
      final b = makeTx(amount: 101);
      expect(transactionSignature(a), isNot(transactionSignature(b)));
    });

    test('different date produces a different signature', () {
      final a = makeTx(date: DateTime(2026, 1, 1));
      final b = makeTx(date: DateTime(2026, 1, 2));
      expect(transactionSignature(a), isNot(transactionSignature(b)));
    });

    test('different note produces a different signature', () {
      final a = makeTx(note: 'Coffee');
      final b = makeTx(note: 'Tea');
      expect(transactionSignature(a), isNot(transactionSignature(b)));
    });

    test('same day matches whatever the time precision (backup vs CSV)', () {
      final fromBackup = makeTx(date: DateTime(2026, 7, 3, 10, 22, 33, 123));
      final fromNewCsv = makeTx(date: DateTime(2026, 7, 3, 10, 22, 33));
      final fromOldCsv = makeTx(date: DateTime(2026, 7, 3));
      expect(transactionSignature(fromBackup), transactionSignature(fromNewCsv));
      expect(transactionSignature(fromBackup), transactionSignature(fromOldCsv));
    });
  });

  group('billSignature', () {
    test('same name/amount/currency/dueDate match regardless of status', () {
      final a = makeBill()..status = BillStatus.pending;
      final b = makeBill()..status = BillStatus.paid;
      expect(billSignature(a), billSignature(b));
    });

    test('different due date produces a different signature', () {
      final a = makeBill(dueDate: DateTime(2026, 1, 1));
      final b = makeBill(dueDate: DateTime(2026, 2, 1));
      expect(billSignature(a), isNot(billSignature(b)));
    });
  });

  group('serviceSignature', () {
    test('same asset/type/date match', () {
      final a = makeService();
      final b = makeService();
      expect(serviceSignature(a), serviceSignature(b));
    });

    test('different asset produces a different signature', () {
      final a = makeService(assetId: 1);
      final b = makeService(assetId: 2);
      expect(serviceSignature(a), isNot(serviceSignature(b)));
    });
  });

  group('recurringSignature', () {
    test('same title/amount/startDate/frequency match', () {
      final a = makeRecurring();
      final b = makeRecurring();
      expect(recurringSignature(a), recurringSignature(b));
    });

    test('different frequency produces a different signature', () {
      final a = makeRecurring(frequency: RecurringFrequency.monthly);
      final b = makeRecurring(frequency: RecurringFrequency.yearly);
      expect(recurringSignature(a), isNot(recurringSignature(b)));
    });
  });

  group('transferSignature', () {
    test('same from/to/amount/date match', () {
      final a = makeTransfer();
      final b = makeTransfer();
      expect(transferSignature(a), transferSignature(b));
    });

    test('swapped from/to accounts produce a different signature', () {
      final a = makeTransfer(fromAccountId: 1, toAccountId: 2);
      final b = makeTransfer(fromAccountId: 2, toAccountId: 1);
      expect(transferSignature(a), isNot(transferSignature(b)));
    });
  });
}
