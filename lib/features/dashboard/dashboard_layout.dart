import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// The cards on the dashboard that the user can show / hide and reorder
/// (Settings → Dashboard cards). The month selector is always shown.
enum DashboardSection {
  helpCard(
    'Explore LifeFlow',
    'The help card at the top',
    Icons.auto_awesome_outlined,
  ),
  summary(
    'Income & expenses',
    'This month\'s income, expenses and balance',
    Icons.account_balance_wallet_outlined,
  ),
  netWorth(
    'Net worth',
    'Total of your accounts',
    Icons.savings_outlined,
  ),
  monthlyComparison(
    'Monthly comparison',
    'Income vs expenses bar chart',
    Icons.bar_chart_rounded,
  ),
  trend(
    'Financial trend',
    'Balance and cash-flow line chart',
    Icons.show_chart_rounded,
  ),
  bills(
    'Upcoming bills',
    'Bills due in the next 7 days',
    Icons.receipt_long_outlined,
  ),
  tasks(
    'Today\'s tasks',
    'Tasks due today',
    Icons.check_circle_outline,
  ),
  services(
    'Service reminders',
    'Services due in the next 30 days',
    Icons.build_circle_outlined,
  );

  const DashboardSection(this.label, this.description, this.icon);

  final String label;
  final String description;
  final IconData icon;

  /// The help card always sits at the top (in the header area), so it can be
  /// hidden but not moved.
  bool get isReorderable => this != DashboardSection.helpCard;
}

@immutable
class DashboardLayout {
  /// Reorderable sections in display order (never contains [helpCard]).
  final List<DashboardSection> order;
  final Set<DashboardSection> hidden;

  const DashboardLayout({required this.order, required this.hidden});

  static final defaults = DashboardLayout(
    order: DashboardSection.values.where((s) => s.isReorderable).toList(),
    hidden: const {},
  );

  bool isVisible(DashboardSection s) => !hidden.contains(s);

  /// Reorderable sections to draw, in order, without the hidden ones.
  List<DashboardSection> get visibleOrder =>
      order.where(isVisible).toList(growable: false);

  bool get allHidden =>
      DashboardSection.values.every((s) => hidden.contains(s));

  DashboardLayout copyWith({
    List<DashboardSection>? order,
    Set<DashboardSection>? hidden,
  }) =>
      DashboardLayout(order: order ?? this.order, hidden: hidden ?? this.hidden);

  /// Reads the saved names; unknown names are dropped and sections added in
  /// a later app version are appended, so an old save never loses a card.
  static DashboardLayout decode({
    List<String>? order,
    List<String>? hidden,
  }) {
    DashboardSection? byName(String n) {
      for (final s in DashboardSection.values) {
        if (s.name == n) return s;
      }
      return null;
    }

    final saved = <DashboardSection>[];
    for (final n in order ?? const <String>[]) {
      final s = byName(n);
      if (s != null && s.isReorderable && !saved.contains(s)) saved.add(s);
    }
    for (final s in defaults.order) {
      if (!saved.contains(s)) saved.add(s);
    }
    return DashboardLayout(
      order: saved,
      hidden: {
        for (final n in hidden ?? const <String>[]) ?byName(n),
      },
    );
  }

  List<String> encodeOrder() => order.map((s) => s.name).toList();
  List<String> encodeHidden() => hidden.map((s) => s.name).toList();
}

class DashboardLayoutNotifier extends StateNotifier<DashboardLayout> {
  DashboardLayoutNotifier() : super(DashboardLayout.defaults) {
    _load();
  }

  static const _orderKey = 'dashboard_card_order';
  static const _hiddenKey = 'dashboard_hidden_cards';

  Future<void> _load() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      state = DashboardLayout.decode(
        order: prefs.getStringList(_orderKey),
        hidden: prefs.getStringList(_hiddenKey),
      );
    } catch (_) {
      // Keep the defaults if preferences can't be read.
    }
  }

  Future<void> _save() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setStringList(_orderKey, state.encodeOrder());
      await prefs.setStringList(_hiddenKey, state.encodeHidden());
    } catch (_) {}
  }

  void setVisible(DashboardSection s, bool visible) {
    final hidden = {...state.hidden};
    visible ? hidden.remove(s) : hidden.add(s);
    state = state.copyWith(hidden: hidden);
    _save();
  }

  /// Same index convention as `ReorderableListView.onReorderItem` (the new
  /// index already accounts for the removed item).
  void move(int oldIndex, int newIndex) {
    final order = [...state.order];
    order.insert(newIndex, order.removeAt(oldIndex));
    state = state.copyWith(order: order);
    _save();
  }

  void reset() {
    state = DashboardLayout.defaults;
    _save();
  }
}

final dashboardLayoutProvider =
    StateNotifierProvider<DashboardLayoutNotifier, DashboardLayout>(
  (ref) => DashboardLayoutNotifier(),
);
