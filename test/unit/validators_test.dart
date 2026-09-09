import 'package:flutter_test/flutter_test.dart';
import 'package:lifeflow/core/utils/validators.dart';

void main() {
  // ── required ────────────────────────────────────────────────────────────────
  group('Validators.required', () {
    test('returns null for non-empty value', () {
      expect(Validators.required('hello'), isNull);
    });

    test('returns error for null', () {
      expect(Validators.required(null), isNotNull);
    });

    test('returns error for empty string', () {
      expect(Validators.required(''), isNotNull);
    });

    test('returns error for whitespace-only string', () {
      expect(Validators.required('   '), isNotNull);
    });

    test('uses custom fieldName in error message', () {
      final error = Validators.required('', fieldName: 'Name');
      expect(error, contains('Name'));
    });
  });

  // ── amount ──────────────────────────────────────────────────────────────────
  group('Validators.amount', () {
    test('returns null for valid positive amount', () {
      expect(Validators.amount('100.50'), isNull);
      expect(Validators.amount('1'), isNull);
      expect(Validators.amount('0.01'), isNull);
    });

    test('returns error for null', () {
      expect(Validators.amount(null), isNotNull);
    });

    test('returns error for empty string', () {
      expect(Validators.amount(''), isNotNull);
    });

    test('returns error for non-numeric string', () {
      expect(Validators.amount('abc'), isNotNull);
    });

    test('returns error for zero', () {
      expect(Validators.amount('0'), isNotNull);
    });

    test('returns error for negative amount', () {
      expect(Validators.amount('-5'), isNotNull);
    });

    test('returns error for amount exceeding max', () {
      expect(Validators.amount('1000000000'), isNotNull);
    });

    test('returns null for amount exactly at boundary', () {
      expect(Validators.amount('999999999'), isNull);
    });
  });

  // ── categorySplitTotal ───────────────────────────────────────────────────────
  group('Validators.categorySplitTotal', () {
    test('returns null when split total exactly matches the total amount', () {
      expect(
        Validators.categorySplitTotal(totalAmount: 100, splitTotal: 100),
        isNull,
      );
    });

    test('returns null when the difference is within rounding tolerance', () {
      expect(
        Validators.categorySplitTotal(totalAmount: 100, splitTotal: 100.005),
        isNull,
      );
    });

    test('returns an error when split total is less than the total amount', () {
      expect(
        Validators.categorySplitTotal(totalAmount: 100, splitTotal: 60),
        isNotNull,
      );
    });

    test('returns an error when split total exceeds the total amount', () {
      expect(
        Validators.categorySplitTotal(totalAmount: 100, splitTotal: 150),
        isNotNull,
      );
    });

    test('returns an error just outside the rounding tolerance', () {
      expect(
        Validators.categorySplitTotal(totalAmount: 100, splitTotal: 100.02),
        isNotNull,
      );
    });
  });

  // ── positiveNumber ───────────────────────────────────────────────────────────
  group('Validators.positiveNumber', () {
    test('returns null for zero (zero is non-negative)', () {
      expect(Validators.positiveNumber('0'), isNull);
    });

    test('returns null for positive number', () {
      expect(Validators.positiveNumber('5.5'), isNull);
    });

    test('returns error for negative number', () {
      expect(Validators.positiveNumber('-1'), isNotNull);
    });

    test('returns error for non-numeric', () {
      expect(Validators.positiveNumber('abc'), isNotNull);
    });

    test('uses custom fieldName', () {
      final error = Validators.positiveNumber('-1', fieldName: 'Mileage');
      expect(error, contains('Mileage'));
    });
  });

  // ── length ──────────────────────────────────────────────────────────────────
  group('Validators.length', () {
    test('returns null when within min-max', () {
      expect(Validators.length('hello', min: 2, max: 10), isNull);
    });

    test('returns error when shorter than min', () {
      expect(Validators.length('a', min: 2), isNotNull);
    });

    test('returns error when longer than max', () {
      expect(
        Validators.length('hello world', max: 5),
        isNotNull,
      );
    });

    test('returns null when exactly min', () {
      expect(Validators.length('ab', min: 2), isNull);
    });

    test('returns null when exactly max', () {
      expect(Validators.length('hello', max: 5), isNull);
    });

    test('returns error for empty when no min', () {
      expect(Validators.length(''), isNotNull);
    });
  });

  // ── categoryName ─────────────────────────────────────────────────────────────
  group('Validators.categoryName', () {
    test('returns null for valid category name', () {
      expect(Validators.categoryName('Food & Drink'), isNull);
      expect(Validators.categoryName('Self-Care'), isNull);
      expect(Validators.categoryName('Work'), isNull);
    });

    test('returns error for empty', () {
      expect(Validators.categoryName(''), isNotNull);
    });

    test('returns error for single character', () {
      expect(Validators.categoryName('A'), isNotNull);
    });

    test('returns error for name exceeding 30 chars', () {
      expect(Validators.categoryName('A' * 31), isNotNull);
    });

    test('returns error for special characters', () {
      expect(Validators.categoryName('Food@Home'), isNotNull);
      expect(Validators.categoryName('Bills!'), isNotNull);
    });

    test('returns null for exactly 30 characters', () {
      expect(Validators.categoryName('A' * 30), isNull);
    });
  });

  // ── billName ─────────────────────────────────────────────────────────────────
  group('Validators.billName', () {
    test('returns null for valid bill name', () {
      expect(Validators.billName('Electricity Bill'), isNull);
    });

    test('returns error for empty', () {
      expect(Validators.billName(''), isNotNull);
    });

    test('returns error for too short', () {
      expect(Validators.billName('E'), isNotNull);
    });

    test('returns error when exceeds 50 chars', () {
      expect(Validators.billName('B' * 51), isNotNull);
    });

    test('returns null for exactly 50 characters', () {
      expect(Validators.billName('B' * 50), isNull);
    });
  });

  // ── taskTitle ────────────────────────────────────────────────────────────────
  group('Validators.taskTitle', () {
    test('returns null for valid task title', () {
      expect(Validators.taskTitle('Buy groceries'), isNull);
    });

    test('returns error for empty', () {
      expect(Validators.taskTitle(''), isNotNull);
    });

    test('returns error for single character', () {
      expect(Validators.taskTitle('A'), isNotNull);
    });

    test('returns error when exceeds 100 chars', () {
      expect(Validators.taskTitle('T' * 101), isNotNull);
    });

    test('returns null for exactly 100 characters', () {
      expect(Validators.taskTitle('T' * 100), isNull);
    });
  });

  // ── note ─────────────────────────────────────────────────────────────────────
  group('Validators.note', () {
    test('returns null for null (note is optional)', () {
      expect(Validators.note(null), isNull);
    });

    test('returns null for empty string', () {
      expect(Validators.note(''), isNull);
    });

    test('returns null for valid note', () {
      expect(Validators.note('This is a note'), isNull);
    });

    test('returns error when exceeds default max length (500)', () {
      expect(Validators.note('N' * 501), isNotNull);
    });

    test('respects custom maxLength', () {
      expect(Validators.note('hello', maxLength: 3), isNotNull);
      expect(Validators.note('hi', maxLength: 3), isNull);
    });
  });

  // ── email ─────────────────────────────────────────────────────────────────────
  group('Validators.email', () {
    test('returns null for valid email', () {
      expect(Validators.email('user@example.com'), isNull);
      expect(Validators.email('test.email+tag@domain.org'), isNull);
    });

    test('returns error for null', () {
      expect(Validators.email(null), isNotNull);
    });

    test('returns error for empty', () {
      expect(Validators.email(''), isNotNull);
    });

    test('returns error for missing @', () {
      expect(Validators.email('invalidemail.com'), isNotNull);
    });

    test('returns error for missing domain', () {
      expect(Validators.email('user@'), isNotNull);
    });

    test('returns error for missing TLD', () {
      expect(Validators.email('user@domain'), isNotNull);
    });
  });

  // ── notInFuture ───────────────────────────────────────────────────────────────
  group('Validators.notInFuture', () {
    test('returns null for today', () {
      final today = DateTime.now();
      expect(Validators.notInFuture(today), isNull);
    });

    test('returns null for past date', () {
      final past = DateTime.now().subtract(const Duration(days: 30));
      expect(Validators.notInFuture(past), isNull);
    });

    test('returns error for null', () {
      expect(Validators.notInFuture(null), isNotNull);
    });

    test('returns error for future date', () {
      final future = DateTime.now().add(const Duration(days: 1));
      expect(Validators.notInFuture(future), isNotNull);
    });
  });

  // ── pin ──────────────────────────────────────────────────────────────────────
  group('Validators.pin', () {
    test('returns null for valid 4-digit PIN', () {
      expect(Validators.pin('1234'), isNull);
      expect(Validators.pin('0000'), isNull);
      expect(Validators.pin('9999'), isNull);
    });

    test('returns error for null', () {
      expect(Validators.pin(null), isNotNull);
    });

    test('returns error for empty', () {
      expect(Validators.pin(''), isNotNull);
    });

    test('returns error for less than 4 digits', () {
      expect(Validators.pin('123'), isNotNull);
    });

    test('returns error for more than 4 digits', () {
      expect(Validators.pin('12345'), isNotNull);
    });

    test('returns error for non-numeric PIN', () {
      expect(Validators.pin('12ab'), isNotNull);
      expect(Validators.pin('abcd'), isNotNull);
    });
  });

  // ── dateRange ────────────────────────────────────────────────────────────────
  group('Validators.dateRange', () {
    test('returns null for valid range', () {
      final start = DateTime(2025, 1, 1);
      final end = DateTime(2025, 12, 31);
      expect(Validators.dateRange(start, end), isNull);
    });

    test('returns error when end is before start', () {
      final start = DateTime(2025, 12, 31);
      final end = DateTime(2025, 1, 1);
      expect(Validators.dateRange(start, end), isNotNull);
    });

    test('returns error for null start', () {
      expect(Validators.dateRange(null, DateTime.now()), isNotNull);
    });

    test('returns error for null end', () {
      expect(Validators.dateRange(DateTime.now(), null), isNotNull);
    });
  });

  // ── combine ──────────────────────────────────────────────────────────────────
  group('Validators.combine', () {
    test('returns null when all validators pass', () {
      final result = Validators.combine('hello', [
        (v) => Validators.required(v),
        (v) => Validators.length(v, min: 2),
      ]);
      expect(result, isNull);
    });

    test('returns first error when one validator fails', () {
      final result = Validators.combine('', [
        (v) => Validators.required(v),
        (v) => Validators.length(v, min: 2),
      ]);
      expect(result, isNotNull);
    });
  });

  // ── dueDate ──────────────────────────────────────────────────────────────────
  group('Validators.dueDate', () {
    test('returns null for today', () {
      final today = DateTime.now();
      expect(Validators.dueDate(today), isNull);
    });

    test('returns null for future date', () {
      final future = DateTime.now().add(const Duration(days: 5));
      expect(Validators.dueDate(future), isNull);
    });

    test('returns error for past date', () {
      final past = DateTime.now().subtract(const Duration(days: 1));
      expect(Validators.dueDate(past), isNotNull);
    });

    test('returns error for null', () {
      expect(Validators.dueDate(null), isNotNull);
    });
  });
}
