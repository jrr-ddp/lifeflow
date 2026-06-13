import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:lifeflow/features/bills/bills_controller.dart';
import 'package:lifeflow/data/repositories/bill_repository.dart';
import 'package:lifeflow/data/repositories/category_repository.dart';
import 'package:lifeflow/data/models/bill.dart';
import 'package:lifeflow/data/models/category.dart';

class MockBillRepository extends Mock implements BillRepository {}
class MockCategoryRepository extends Mock implements CategoryRepository {}

Bill _makeBill({
  int id = 1,
  BillStatus status = BillStatus.pending,
  DateTime? nextDueDate,
}) {
  final due = nextDueDate ?? DateTime.now().add(const Duration(days: 5));
  final bill = Bill()
    ..uid = 'uid-$id'
    ..name = 'Bill $id'
    ..amount = 100
    ..currency = 'AED'
    ..categoryId = 1
    ..dueDate = due
    ..nextDueDate = due
    ..recurrence = BillRecurrence.monthly
    ..status = status
    ..createdAt = DateTime.now()
    ..updatedAt = DateTime.now();
  return bill;
}

Category _makeCat() {
  final cat = Category()
    ..name = 'Utilities'
    ..iconKey = 'bolt'
    ..type = CategoryType.bills
    ..isCustom = false
    ..isFavorite = false
    ..createdAt = DateTime.now()
    ..updatedAt = DateTime.now();
  return cat;
}

void main() {
  setUpAll(() {
    registerFallbackValue(CategoryType.money);
    registerFallbackValue(Bill()
      ..uid = 'fallback'
      ..name = 'fallback'
      ..amount = 0
      ..currency = 'AED'
      ..categoryId = 0
      ..dueDate = DateTime(2025)
      ..nextDueDate = DateTime(2025)
      ..recurrence = BillRecurrence.monthly
      ..status = BillStatus.pending
      ..createdAt = DateTime(2025)
      ..updatedAt = DateTime(2025));
  });

  late MockBillRepository mockBillRepo;
  late MockCategoryRepository mockCatRepo;
  late BillsController controller;

  setUp(() {
    mockBillRepo = MockBillRepository();
    mockCatRepo = MockCategoryRepository();
    controller = BillsController(
      billRepo: mockBillRepo,
      categoryRepo: mockCatRepo,
    );
  });

  // ── loadData ──────────────────────────────────────────────────────────────────
  group('BillsController.loadData', () {
    test('loads bills and categories on success', () async {
      final bills = [_makeBill(id: 1), _makeBill(id: 2)];
      final cats = [_makeCat()];
      when(() => mockBillRepo.getAll()).thenAnswer((_) async => bills);
      when(() => mockCatRepo.getByType(CategoryType.money))
          .thenAnswer((_) async => cats);

      await controller.loadData();

      expect(controller.state.isLoading, isFalse);
      expect(controller.state.bills.length, 2);
      expect(controller.state.categories.length, 1);
      expect(controller.state.error, isNull);
    });

    test('sets error when repository throws', () async {
      when(() => mockBillRepo.getAll()).thenThrow(Exception('DB error'));
      when(() => mockCatRepo.getByType(any())).thenAnswer((_) async => []);

      await controller.loadData();

      expect(controller.state.isLoading, isFalse);
      expect(controller.state.error, isNotNull);
    });

    test('marks pending bills as overdue when past due date', () async {
      final overdueBill = _makeBill(
        id: 1,
        status: BillStatus.pending,
        nextDueDate: DateTime.now().subtract(const Duration(days: 2)),
      );
      when(() => mockBillRepo.getAll()).thenAnswer((_) async => [overdueBill]);
      when(() => mockBillRepo.update(any())).thenAnswer((_) async => overdueBill);
      when(() => mockCatRepo.getByType(any())).thenAnswer((_) async => []);

      await controller.loadData();

      // Update was called because bill needed marking as overdue
      verify(() => mockBillRepo.update(any())).called(1);
    });
  });

  // ── markAsPaid ────────────────────────────────────────────────────────────────
  group('BillsController.markAsPaid', () {
    test('calls markAsPaid then reloads', () async {
      when(() => mockBillRepo.markAsPaid(1)).thenAnswer((_) async {});
      when(() => mockBillRepo.getAll()).thenAnswer((_) async => []);
      when(() => mockCatRepo.getByType(any())).thenAnswer((_) async => []);

      await controller.markAsPaid(1);

      verify(() => mockBillRepo.markAsPaid(1)).called(1);
      verify(() => mockBillRepo.getAll()).called(1);
    });

    test('sets error when markAsPaid throws', () async {
      when(() => mockBillRepo.markAsPaid(1)).thenThrow(Exception('Mark failed'));

      await controller.markAsPaid(1);

      expect(controller.state.error, isNotNull);
    });
  });

  // ── markAsUnpaid ──────────────────────────────────────────────────────────────
  group('BillsController.markAsUnpaid', () {
    test('calls markAsUnpaid then reloads', () async {
      when(() => mockBillRepo.markAsUnpaid(1)).thenAnswer((_) async {});
      when(() => mockBillRepo.getAll()).thenAnswer((_) async => []);
      when(() => mockCatRepo.getByType(any())).thenAnswer((_) async => []);

      await controller.markAsUnpaid(1);

      verify(() => mockBillRepo.markAsUnpaid(1)).called(1);
    });
  });

  // ── deleteBill ────────────────────────────────────────────────────────────────
  group('BillsController.deleteBill', () {
    test('calls delete then reloads', () async {
      when(() => mockBillRepo.delete(1)).thenAnswer((_) async {});
      when(() => mockBillRepo.getAll()).thenAnswer((_) async => []);
      when(() => mockCatRepo.getByType(any())).thenAnswer((_) async => []);

      await controller.deleteBill(1);

      verify(() => mockBillRepo.delete(1)).called(1);
    });

    test('sets error when delete throws', () async {
      when(() => mockBillRepo.delete(1)).thenThrow(Exception('Delete failed'));

      await controller.deleteBill(1);

      expect(controller.state.error, isNotNull);
    });
  });

  // ── initial state ─────────────────────────────────────────────────────────────
  group('BillsController initial state', () {
    test('starts empty with no loading or error', () {
      expect(controller.state.bills, isEmpty);
      expect(controller.state.categories, isEmpty);
      expect(controller.state.isLoading, isFalse);
      expect(controller.state.error, isNull);
    });
  });
}
