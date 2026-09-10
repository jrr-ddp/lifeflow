import 'package:flutter_riverpod/flutter_riverpod.dart';

/// Selected tab of [MainNavigation]'s bottom bar.
/// 0 = Dashboard, 1 = Money, 2 = Bills, 3 = Tasks, 4 = Services.
///
/// Held in a provider (rather than local state) so other screens — e.g. the
/// dashboard summary cards — can switch tabs.
final navIndexProvider = StateProvider<int>((ref) => 0);

/// A one-shot request to open a particular inner tab of the Money screen,
/// optionally pre-filtered to one category.
///
/// The dashboard writes a fresh instance to [moneyViewRequestProvider]; the
/// Money screen listens, acts on it, and does not clear it. Every call site
/// constructs a new object, so an identical repeat request still changes the
/// provider's value and re-fires the listener.
class MoneyViewRequest {
  MoneyViewRequest.expenses({this.categoryId}) : innerTab = 0;
  MoneyViewRequest.income({this.categoryId}) : innerTab = 1;
  MoneyViewRequest.reports() : innerTab = 2, categoryId = null;

  /// Index into the Money screen's TabBar: 0 Expenses, 1 Income, 2 Reports.
  final int innerTab;

  /// When set, the transaction list is filtered to this category.
  final int? categoryId;
}

final moneyViewRequestProvider = StateProvider<MoneyViewRequest?>((ref) => null);
