import 'package:flutter_test/flutter_test.dart';
import 'package:lifeflow/core/utils/category_splits_csv.dart';
import 'package:lifeflow/data/models/transaction.dart';

CategorySplit _split(int categoryId, double amount) {
  return CategorySplit()
    ..categoryId = categoryId
    ..amount = amount;
}

void main() {
  group('encodeCategorySplitsCsv', () {
    test('returns empty string for null splits', () {
      expect(encodeCategorySplitsCsv(null, const {}), '');
    });

    test('returns empty string for an empty splits list', () {
      expect(encodeCategorySplitsCsv([], const {1: 'Food'}), '');
    });

    test('encodes a single split as Name:Amount', () {
      final result = encodeCategorySplitsCsv([
        _split(1, 45.5),
      ], {1: 'Food & Dining'});

      expect(result, 'Food & Dining:45.50');
    });

    test('encodes multiple splits pipe-delimited, preserving order', () {
      final result = encodeCategorySplitsCsv(
        [_split(1, 45.5), _split(2, 10)],
        {1: 'Food', 2: 'Transport'},
      );

      expect(result, 'Food:45.50|Transport:10.00');
    });

    test('falls back to "Unknown" when a category id has no name', () {
      final result = encodeCategorySplitsCsv([_split(99, 10)], const {});

      expect(result, 'Unknown:10.00');
    });
  });

  group('decodeCategorySplitsCsv', () {
    int resolve(String name) =>
        {'food': 1, 'transport': 2}[name.toLowerCase().trim()] ?? 1;

    test('returns empty list for blank input', () {
      expect(decodeCategorySplitsCsv('', resolve), isEmpty);
      expect(decodeCategorySplitsCsv('   ', resolve), isEmpty);
    });

    test('parses a single Name:Amount entry', () {
      final splits = decodeCategorySplitsCsv('Food:45.50', resolve);

      expect(splits, hasLength(1));
      expect(splits.single.categoryId, 1);
      expect(splits.single.amount, 45.5);
    });

    test('parses multiple pipe-delimited entries', () {
      final splits = decodeCategorySplitsCsv(
        'Food:45.50|Transport:10.00',
        resolve,
      );

      expect(splits, hasLength(2));
      expect(splits[0].categoryId, 1);
      expect(splits[0].amount, 45.5);
      expect(splits[1].categoryId, 2);
      expect(splits[1].amount, 10.0);
    });

    test('defaults amount to 0 when an entry has no amount part', () {
      final splits = decodeCategorySplitsCsv('Food', resolve);

      expect(splits.single.amount, 0.0);
    });

    test('round-trips through encode then decode', () {
      final original = [_split(1, 45.5), _split(2, 10)];
      final categoryNames = {1: 'Food', 2: 'Transport'};

      final encoded = encodeCategorySplitsCsv(original, categoryNames);
      final decoded = decodeCategorySplitsCsv(encoded, resolve);

      expect(decoded, hasLength(2));
      expect(decoded[0].categoryId, original[0].categoryId);
      expect(decoded[0].amount, original[0].amount);
      expect(decoded[1].categoryId, original[1].categoryId);
      expect(decoded[1].amount, original[1].amount);
    });
  });
}
