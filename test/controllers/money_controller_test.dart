import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:lifeflow/features/money/money_controller.dart';
import 'package:lifeflow/data/repositories/transaction_repository.dart';
import 'package:lifeflow/data/repositories/category_repository.dart';
import 'package:lifeflow/data/models/transaction.dart';
import 'package:lifeflow/data/models/category.dart';

class MockTransactionRepository extends Mock implements TransactionRepository {}
class MockCategoryRepository extends Mock implements CategoryRepository {}

Transaction _makeTx({
  TransactionType type = TransactionType.expense,
  double amount = 100,
  String currency = 'AED',
  DateTime? date,
  bool isPending = false,
}) {
  final tx = Transaction()
    ..uid = 'uid-${DateTime.now().microsecondsSinceEpoch}'
    ..type = type
    ..amount = amount
    ..currency = currency
    ..date = date ?? DateTime.now()
    ..scope = TransactionScope.personal
    ..categoryId = 1
    ..isPending = isPending
    ..createdAt = DateTime.now()
    ..updatedAt = DateTime.now();
  return tx;
}

Category _makeCat({String name = 'Food'}) {
  final cat = Category()
    ..name = name
    ..iconKey = 'fastfood'
    ..type = CategoryType.money
    ..isCustom = false
    ..isFavorite = false
    ..createdAt = DateTime.now()
    ..updatedAt = DateTime.now();
  return cat;
}

void main() {
  late MockTransactionRepository mockTxRepo;
  late MockCategoryRepository mockCatRepo;
  late MoneyController controller;

  setUp(() {
    mockTxRepo = MockTransactionRepository();
    mockCatRepo = MockCategoryRepository();
    controller = MoneyController(
      transactionRepo: mockTxRepo,
      categoryRepo: mockCatRepo,
    );
  });

  // ── loadData ──────────────────────────────────────────────────────────────────
  group('MoneyController.loadData', () {
    test('loads transactions and categories on success', () async {
      final txs = [_makeTx(), _makeTx(type: TransactionType.income)];
      final cats = [_makeCat()];
      when(() => mockTxRepo.getAll()).thenAnswer((_) async => txs);
      when(() => mockCatRepo.getAll()).thenAnswer((_) async => cats);

      await controller.loadData();

      expect(controller.state.isLoading, isFalse);
      expect(controller.state.transactions.length, 2);
      expect(controller.state.categories.length, 1);
      expect(controller.state.error, isNull);
    });

    test('sets error when transaction repo throws', () async {
      when(() => mockTxRepo.getAll()).thenThrow(Exception('Connection error'));
      when(() => mockCatRepo.getAll()).thenAnswer((_) async => []);

      await controller.loadData();

      expect(controller.state.isLoading, isFalse);
      expect(controller.state.error, isNotNull);
    });

    test('sets isLoading false after failure', () async {
      when(() => mockTxRepo.getAll()).thenThrow(Exception('DB error'));
      when(() => mockCatRepo.getAll()).thenAnswer((_) async => []);

      await controller.loadData();

      expect(controller.state.isLoading, isFalse);
    });
  });

  // ── changeMonth ───────────────────────────────────────────────────────────────
  group('MoneyController.changeMonth', () {
    test('updates selectedMonth in state', () {
      final july = DateTime(2025, 7, 1);
      controller.changeMonth(july);
      expect(controller.state.selectedMonth.month, 7);
      expect(controller.state.selectedMonth.year, 2025);
    });

    test('filters transactions to the new month', () async {
      final juneDate = DateTime(2025, 6, 15);
      final julyDate = DateTime(2025, 7, 15);
      final juneTx = _makeTx(type: TransactionType.expense, date: juneDate);
      final julyTx = _makeTx(type: TransactionType.expense, date: julyDate);

      when(() => mockTxRepo.getAll()).thenAnswer((_) async => [juneTx, julyTx]);
      when(() => mockCatRepo.getAll()).thenAnswer((_) async => []);
      await controller.loadData();

      controller.changeMonth(DateTime(2025, 7));
      expect(controller.state.expenses.length, 1);
      expect(controller.state.expenses.first.date.month, 7);
    });
  });

  // ── deleteTransaction ─────────────────────────────────────────────────────────
  group('MoneyController.deleteTransaction', () {
    test('calls delete then reloads', () async {
      when(() => mockTxRepo.delete(1)).thenAnswer((_) async {});
      when(() => mockTxRepo.getAll()).thenAnswer((_) async => []);
      when(() => mockCatRepo.getAll()).thenAnswer((_) async => []);

      await controller.deleteTransaction(1);

      verify(() => mockTxRepo.delete(1)).called(1);
      verify(() => mockTxRepo.getAll()).called(1);
    });

    test('sets error when delete throws', () async {
      when(() => mockTxRepo.delete(1)).thenThrow(Exception('Cannot delete'));

      await controller.deleteTransaction(1);

      expect(controller.state.error, isNotNull);
    });
  });

  // ── initial state ─────────────────────────────────────────────────────────────
  group('MoneyController initial state', () {
    test('starts with empty transactions, no loading, no error', () {
      expect(controller.state.transactions, isEmpty);
      expect(controller.state.categories, isEmpty);
      expect(controller.state.isLoading, isFalse);
      expect(controller.state.error, isNull);
    });
  });
}
