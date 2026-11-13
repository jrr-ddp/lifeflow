import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lifeflow/features/dashboard/dashboard_layout.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  group('DashboardLayout', () {
    test('defaults: everything visible, help card not in the reorder list',
        () {
      final d = DashboardLayout.defaults;
      expect(d.hidden, isEmpty);
      expect(d.order, isNot(contains(DashboardSection.helpCard)));
      expect(d.order.first, DashboardSection.summary);
      expect(d.order, hasLength(DashboardSection.values.length - 1));
    });

    test('decode keeps saved order and appends sections it did not know', () {
      final l = DashboardLayout.decode(
        order: ['tasks', 'summary', 'notACard', 'tasks'],
        hidden: ['bills', 'helpCard', 'gone'],
      );
      expect(l.order.take(2), [
        DashboardSection.tasks,
        DashboardSection.summary,
      ]);
      // Nothing lost, no duplicates.
      expect(l.order.toSet(), DashboardLayout.defaults.order.toSet());
      expect(l.order, hasLength(DashboardLayout.defaults.order.length));
      expect(l.hidden, {DashboardSection.bills, DashboardSection.helpCard});
      expect(l.visibleOrder, isNot(contains(DashboardSection.bills)));
    });

    test('encode / decode round trip', () {
      final l = DashboardLayout(
        order: [...DashboardLayout.defaults.order.reversed],
        hidden: {DashboardSection.trend},
      );
      final back = DashboardLayout.decode(
        order: l.encodeOrder(),
        hidden: l.encodeHidden(),
      );
      expect(back.order, l.order);
      expect(back.hidden, l.hidden);
    });
  });

  group('DashboardLayoutNotifier', () {
    setUp(() => SharedPreferences.setMockInitialValues({}));

    test('hide, move and reset are saved', () async {
      final container = ProviderContainer();
      addTearDown(container.dispose);
      final n = container.read(dashboardLayoutProvider.notifier);
      await Future<void>.delayed(Duration.zero); // initial load

      n.setVisible(DashboardSection.netWorth, false);
      n.move(0, 2); // summary moves below the next two cards
      final l = container.read(dashboardLayoutProvider);
      expect(l.isVisible(DashboardSection.netWorth), isFalse);
      expect(l.order[2], DashboardSection.summary);

      await Future<void>.delayed(Duration.zero);
      final prefs = await SharedPreferences.getInstance();
      expect(prefs.getStringList('dashboard_hidden_cards'), ['netWorth']);
      expect(prefs.getStringList('dashboard_card_order')![2], 'summary');

      n.reset();
      expect(
        container.read(dashboardLayoutProvider).order,
        DashboardLayout.defaults.order,
      );
      expect(container.read(dashboardLayoutProvider).hidden, isEmpty);
    });

    test('loads what was saved', () async {
      SharedPreferences.setMockInitialValues({
        'dashboard_hidden_cards': ['services'],
        'dashboard_card_order': ['bills', 'summary'],
      });
      final container = ProviderContainer();
      addTearDown(container.dispose);
      container.read(dashboardLayoutProvider);
      await Future<void>.delayed(const Duration(milliseconds: 10));
      final l = container.read(dashboardLayoutProvider);
      expect(l.order.first, DashboardSection.bills);
      expect(l.isVisible(DashboardSection.services), isFalse);
    });
  });
}
