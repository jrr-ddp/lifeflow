import 'package:flutter_test/flutter_test.dart';
import 'package:lifeflow/core/utils/category_splits_json.dart';
import 'package:lifeflow/data/models/transaction.dart';

CategorySplit _split(int categoryId, double amount) {
  return CategorySplit()
    ..categoryId = categoryId
    ..amount = amount;
}

void main() {
  group('encodeCategorySplitsJson', () {
    String nameFor(int id) => {1: 'Food', 2: 'Transport'}[id] ?? 'Unknown';

    test('returns null for null splits', () {
      expect(encodeCategorySplitsJson(null, nameFor), isNull);
    });

    test('returns null for an empty splits list', () {
      expect(encodeCategorySplitsJson([], nameFor), isNull);
    });

    test('encodes a single split as a categoryName/amount map', () {
      final result = encodeCategorySplitsJson([_split(1, 45.5)], nameFor);

      expect(result, [
        {'categoryName': 'Food', 'amount': 45.5},
      ]);
    });

    test('encodes multiple splits, preserving order', () {
      final result = encodeCategorySplitsJson(
        [_split(1, 45.5), _split(2, 10)],
        nameFor,
      );

      expect(result, [
        {'categoryName': 'Food', 'amount': 45.5},
        {'categoryName': 'Transport', 'amount': 10.0},
      ]);
    });

    test('falls back to whatever the resolver returns for an unknown id', () {
      final result = encodeCategorySplitsJson([_split(99, 10)], nameFor);

      expect(result, [
        {'categoryName': 'Unknown', 'amount': 10.0},
      ]);
    });
  });

  group('decodeCategorySplitsJson', () {
    int resolve(String name) =>
        {'food': 1, 'transport': 2}[name.toLowerCase().trim()] ?? 1;

    test('returns null for a null value', () {
      expect(decodeCategorySplitsJson(null, resolve), isNull);
    });

    test('returns null for a non-list value', () {
      expect(decodeCategorySplitsJson('not a list', resolve), isNull);
    });

    test('returns null for an empty list', () {
      expect(decodeCategorySplitsJson(<dynamic>[], resolve), isNull);
    });

    test('parses a single categoryName/amount map', () {
      final splits = decodeCategorySplitsJson([
        {'categoryName': 'Food', 'amount': 45.5},
      ], resolve);

      expect(splits, hasLength(1));
      expect(splits!.single.categoryId, 1);
      expect(splits.single.amount, 45.5);
    });

    test('parses multiple entries in order', () {
      final splits = decodeCategorySplitsJson([
        {'categoryName': 'Food', 'amount': 45.5},
        {'categoryName': 'Transport', 'amount': 10},
      ], resolve);

      expect(splits, hasLength(2));
      expect(splits![0].categoryId, 1);
      expect(splits[0].amount, 45.5);
      expect(splits[1].categoryId, 2);
      expect(splits[1].amount, 10.0);
    });

    test('defaults amount to 0 when the amount field is missing', () {
      final splits = decodeCategorySplitsJson([
        {'categoryName': 'Food'},
      ], resolve);

      expect(splits!.single.amount, 0.0);
    });

    test('falls back to "Other" when categoryName is missing', () {
      final splits = decodeCategorySplitsJson([
        {'amount': 5},
      ], (name) => name == 'Other' ? 7 : 1);

      expect(splits!.single.categoryId, 7);
    });

    test('round-trips through encode then decode', () {
      final original = [_split(1, 45.5), _split(2, 10)];
      String nameFor(int id) => {1: 'Food', 2: 'Transport'}[id] ?? 'Unknown';

      final encoded = encodeCategorySplitsJson(original, nameFor);
      final decoded = decodeCategorySplitsJson(encoded, resolve);

      expect(decoded, hasLength(2));
      expect(decoded![0].categoryId, original[0].categoryId);
      expect(decoded[0].amount, original[0].amount);
      expect(decoded[1].categoryId, original[1].categoryId);
      expect(decoded[1].amount, original[1].amount);
    });
  });
}
