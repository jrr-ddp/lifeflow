import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../data/repositories/bill_repository.dart';
import '../../data/repositories/category_repository.dart';
import '../../data/models/bill.dart';
import '../../data/models/category.dart';
import 'bill_schedule.dart';

class BillsState {
  final List<Bill> bills;
  final List<Category> categories;
  final bool isLoading;
  final String? error;

  BillsState({
    this.bills = const [],
    this.categories = const [],
    this.isLoading = false,
    this.error,
  });

  BillsState copyWith({
    List<Bill>? bills,
    List<Category>? categories,
    bool? isLoading,
    String? error,
  }) {
    return BillsState(
      bills: bills ?? this.bills,
      categories: categories ?? this.categories,
      isLoading: isLoading ?? this.isLoading,
      error: error,
    );
  }

  DateTime _dateOnly(DateTime date) =>
      DateTime(date.year, date.month, date.day);

  List<Bill> get upcomingBills {
    final today = _dateOnly(DateTime.now());

    return bills.where((b) {
      final dueDate = _dateOnly(b.nextDueDate);
      return b.status == BillStatus.pending &&
          (dueDate.isAtSameMomentAs(today) || dueDate.isAfter(today));
    }).toList()..sort((a, b) => a.nextDueDate.compareTo(b.nextDueDate));
  }

  List<Bill> get overdueBills {
    final today = _dateOnly(DateTime.now());

    return bills.where((b) {
      final dueDate = _dateOnly(b.nextDueDate);
      return b.status == BillStatus.overdue ||
          (b.status == BillStatus.pending && dueDate.isBefore(today));
    }).toList()..sort((a, b) => a.nextDueDate.compareTo(b.nextDueDate));
  }

  /// One row per payment, newest first, including every payment of a
  /// repeating bill (which itself moves on to its next due date).
  List<Bill> get paidBills => billPaymentRows(bills);
}

class BillsController extends StateNotifier<BillsState> {
  BillsController({
    BillRepository? billRepo,
    CategoryRepository? categoryRepo,
  })  : _billRepo = billRepo ?? BillRepository(),
        _categoryRepo = categoryRepo ?? CategoryRepository(),
        super(BillsState());

  final BillRepository _billRepo;
  final CategoryRepository _categoryRepo;

  Future<void> loadData() async {
    state = state.copyWith(isLoading: true, error: null);

    try {
      final bills = await _billRepo.getAll();
      final categories = await _categoryRepo.getByType(CategoryType.money);

      // Update overdue status for all pending bills
      final now = DateTime.now();
      final today = DateTime(now.year, now.month, now.day);
      bool needsUpdate = false;

      for (final bill in bills) {
        final dueDate = DateTime(
          bill.nextDueDate.year,
          bill.nextDueDate.month,
          bill.nextDueDate.day,
        );

        if (bill.status == BillStatus.pending && dueDate.isBefore(today)) {
          bill.status = BillStatus.overdue;
          await _billRepo.update(bill);
          needsUpdate = true;
        }
      }
      // Reload if we updated any bills
      final finalBills = needsUpdate ? await _billRepo.getAll() : bills;

      state = state.copyWith(
        bills: finalBills,
        categories: categories,
        isLoading: false,
        error: null,
      );
    } catch (e) {
      state = state.copyWith(isLoading: false, error: e.toString());
    }
  }

  Future<void> markAsPaid(int id) async {
    try {
      await _billRepo.markAsPaid(id);
      await loadData();
    } catch (e) {
      state = state.copyWith(error: e.toString());
    }
  }

  Future<void> markAsUnpaid(int id) async {
    try {
      await _billRepo.markAsUnpaid(id);
      await loadData();
    } catch (e) {
      state = state.copyWith(error: e.toString());
    }
  }

  /// Takes back one payment from the Paid tab (see
  /// [BillRepository.removePayment]).
  Future<void> removePayment(int id, DateTime? paidAt) async {
    try {
      await _billRepo.removePayment(id, paidAt);
      await loadData();
    } catch (e) {
      state = state.copyWith(error: e.toString());
    }
  }

  Future<void> deleteBill(int id) async {
    try {
      await _billRepo.delete(id);
      await loadData();
    } catch (e) {
      state = state.copyWith(error: e.toString());
    }
  }
}

final billsProvider = StateNotifierProvider<BillsController, BillsState>(
  (ref) => BillsController(),
);
