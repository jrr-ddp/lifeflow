import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../data/repositories/recurring_transaction_repository.dart';
import '../../data/models/recurring_transaction.dart';

class RecurringState {
  final List<RecurringTransaction> recurring;
  final bool isLoading;
  final String? error;

  RecurringState({
    this.recurring = const [],
    this.isLoading = false,
    this.error,
  });

  RecurringState copyWith({
    List<RecurringTransaction>? recurring,
    bool? isLoading,
    String? error,
  }) {
    return RecurringState(
      recurring: recurring ?? this.recurring,
      isLoading: isLoading ?? this.isLoading,
      error: error,
    );
  }

  List<RecurringTransaction> get activeRecurring {
    return recurring.where((r) => r.isActive).toList()..sort(
      (a, b) => (a.nextDueDate ?? DateTime(2100)).compareTo(
        b.nextDueDate ?? DateTime(2100),
      ),
    );
  }

  List<RecurringTransaction> get inactiveRecurring {
    return recurring.where((r) => !r.isActive).toList()..sort(
      (a, b) => (a.nextDueDate ?? DateTime(2100)).compareTo(
        b.nextDueDate ?? DateTime(2100),
      ),
    );
  }
}

class RecurringController extends StateNotifier<RecurringState> {
  RecurringController() : super(RecurringState());

  final _recurringRepo = RecurringTransactionRepository();

  Future<void> loadData() async {
    state = state.copyWith(isLoading: true, error: null);

    try {
      final recurring = await _recurringRepo.getAll();
      state = state.copyWith(recurring: recurring, isLoading: false);
    } catch (e) {
      state = state.copyWith(isLoading: false, error: e.toString());
    }
  }

  Future<void> toggleActive(int id) async {
    try {
      await _recurringRepo.toggleActive(id);
      await loadData();
    } catch (e) {
      state = state.copyWith(error: e.toString());
    }
  }

  Future<void> deleteRecurring(int id) async {
    try {
      await _recurringRepo.delete(id);
      await loadData();
    } catch (e) {
      state = state.copyWith(error: e.toString());
    }
  }

  Future<int> generateDueTransactions() async {
    try {
      final count = await _recurringRepo.generateDueTransactions();
      await loadData();
      return count;
    } catch (e) {
      state = state.copyWith(error: e.toString());
      return 0;
    }
  }
}

final recurringProvider =
    StateNotifierProvider<RecurringController, RecurringState>(
      (ref) => RecurringController(),
    );
