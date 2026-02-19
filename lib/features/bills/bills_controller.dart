import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../data/repositories/bill_repository.dart';
import '../../data/repositories/category_repository.dart';
import '../../data/models/bill.dart';
import '../../data/models/category.dart';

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

  List<Bill> get upcomingBills {
    final now = DateTime.now();
    return bills
        .where(
          (b) => b.status == BillStatus.pending && !b.nextDueDate.isBefore(now),
        )
        .toList()
      ..sort((a, b) => a.nextDueDate.compareTo(b.nextDueDate));
  }

  List<Bill> get paidBills {
    return bills.where((b) => b.status == BillStatus.paid).toList()..sort(
      (a, b) => (b.lastPaidAt ?? DateTime(2000)).compareTo(
        a.lastPaidAt ?? DateTime(2000),
      ),
    );
  }

  List<Bill> get overdueBills {
    final now = DateTime.now();
    return bills
        .where(
          (b) =>
              (b.status == BillStatus.overdue) ||
              (b.status == BillStatus.pending && b.nextDueDate.isBefore(now)),
        )
        .toList()
      ..sort((a, b) => a.nextDueDate.compareTo(b.nextDueDate));
  }
}

class BillsController extends StateNotifier<BillsState> {
  BillsController() : super(BillsState());

  final _billRepo = BillRepository();
  final _categoryRepo = CategoryRepository();

  Future<void> loadData() async {
    state = state.copyWith(isLoading: true, error: null);

    try {
      final bills = await _billRepo.getAll();
      final categories = await _categoryRepo.getByType(CategoryType.money);

      // Update overdue status for all pending bills
      final now = DateTime.now();
      bool needsUpdate = false;

      for (var bill in bills) {
        if (bill.status == BillStatus.pending &&
            bill.nextDueDate.isBefore(now)) {
          bill.status = BillStatus.overdue;
          await _billRepo.update(bill);
          needsUpdate = true;
        }
      }
      // Reload if we updated any bills
      // final finalBills = needsUpdate ? await _billRepo.getAll() : bills;

      state = state.copyWith(
        bills: bills,
        categories: categories,
        isLoading: false,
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
