import 'package:flutter_test/flutter_test.dart';
import 'package:lifeflow/core/utils/category_allocations.dart';
import 'package:lifeflow/data/models/transaction.dart';

Transaction _makeTx({
  int categoryId = 1,
  double amount = 100,
  List<CategorySplit>? splits,
}) {
  return Transaction()
    ..uid = 'uid-${DateTime.now().microsecondsSinceEpoch}'
    ..type = TransactionType.expense
    ..amount = amount
    ..currency = 'AED'
    ..date = DateTime(2025, 6, 15)
    ..scope = TransactionScope.personal
    ..categoryId = categoryId
    ..categorySplits = splits
    ..createdAt = DateTime.now()
    ..updatedAt = DateTime.now();
}

CategorySplit _split(int categoryId, double amount) {
  return CategorySplit()
    ..categoryId = categoryId
    ..amount = amount;
}

void main() {
  group('categoryAllocationsFor', () {
    test(
      'returns a single allocation for the primary category when there are no splits',
      () {
        final tx = _makeTx(categoryId: 3, amount: 250);

        final allocations = categoryAllocationsFor(tx);

        expect(allocations, hasLength(1));
        expect(allocations.single.categoryId, 3);
        expect(allocations.single.amount, 250);
      },
    );

    test('returns a single allocation when categorySplits is an empty list', () {
      final tx = _makeTx(categoryId: 3, amount: 250, splits: []);

      final allocations = categoryAllocationsFor(tx);

      expect(allocations, hasLength(1));
      expect(allocations.single.categoryId, 3);
      expect(allocations.single.amount, 250);
    });

    test('returns one allocation per split when the transaction is split', () {
      final tx = _makeTx(
        categoryId: 1,
        amount: 300,
        splits: [_split(1, 200), _split(2, 100)],
      );

      final allocations = categoryAllocationsFor(tx);

      expect(allocations, hasLength(2));
      expect(allocations[0].categoryId, 1);
      expect(allocations[0].amount, 200);
      expect(allocations[1].categoryId, 2);
      expect(allocations[1].amount, 100);
    });

    test('split allocations sum to the transaction total', () {
      final tx = _makeTx(
        amount: 300,
        splits: [_split(1, 120), _split(2, 80), _split(3, 100)],
      );

      final total = categoryAllocationsFor(
        tx,
      ).fold<double>(0, (sum, alloc) => sum + alloc.amount);

      expect(total, 300);
    });
  });

  group('transactionReferencesCategory', () {
    test('returns true when the id matches the primary category', () {
      final tx = _makeTx(categoryId: 5);
      expect(transactionReferencesCategory(tx, 5), isTrue);
    });

    test('returns false when the id matches nothing', () {
      final tx = _makeTx(categoryId: 5, splits: [_split(6, 100)]);
      expect(transactionReferencesCategory(tx, 7), isFalse);
    });

    test(
      'returns true when the id only appears inside a split (not the primary category)',
      () {
        final tx = _makeTx(
          categoryId: 1,
          splits: [_split(1, 50), _split(2, 50)],
        );
        expect(transactionReferencesCategory(tx, 2), isTrue);
      },
    );

    test('returns false for a non-split transaction with a different id', () {
      final tx = _makeTx(categoryId: 1);
      expect(transactionReferencesCategory(tx, 2), isFalse);
    });
  });

  group('reassignCategoryReferences', () {
    test('reassigns the primary category and reports a change', () {
      final tx = _makeTx(categoryId: 5);

      final changed = reassignCategoryReferences(tx, fromId: 5, toId: 9);

      expect(changed, isTrue);
      expect(tx.categoryId, 9);
    });

    test('reassigns a matching split without touching other splits', () {
      final tx = _makeTx(
        categoryId: 1,
        splits: [_split(1, 50), _split(2, 50)],
      );

      final changed = reassignCategoryReferences(tx, fromId: 2, toId: 9);

      expect(changed, isTrue);
      expect(tx.categoryId, 1, reason: 'primary category is untouched');
      expect(tx.categorySplits![0].categoryId, 1);
      expect(tx.categorySplits![1].categoryId, 9);
    });

    test(
      'reassigns both the primary category and a split when both match',
      () {
        final tx = _makeTx(
          categoryId: 5,
          splits: [_split(5, 50), _split(2, 50)],
        );

        final changed = reassignCategoryReferences(tx, fromId: 5, toId: 9);

        expect(changed, isTrue);
        expect(tx.categoryId, 9);
        expect(tx.categorySplits![0].categoryId, 9);
        expect(tx.categorySplits![1].categoryId, 2);
      },
    );

    test('returns false and leaves the transaction untouched when no match', () {
      final tx = _makeTx(categoryId: 1, splits: [_split(1, 100)]);

      final changed = reassignCategoryReferences(tx, fromId: 99, toId: 9);

      expect(changed, isFalse);
      expect(tx.categoryId, 1);
      expect(tx.categorySplits![0].categoryId, 1);
    });
  });
}
