import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lifeflow/core/widgets/floating_nav_bar.dart';

const _items = [
  FloatingNavItem(
    icon: Icons.home_outlined,
    selectedIcon: Icons.home,
    label: 'Dashboard',
  ),
  FloatingNavItem(
    icon: Icons.wallet_outlined,
    selectedIcon: Icons.wallet,
    label: 'Money',
  ),
  FloatingNavItem(
    icon: Icons.receipt_outlined,
    selectedIcon: Icons.receipt,
    label: 'Bills',
  ),
  FloatingNavItem(
    icon: Icons.check_outlined,
    selectedIcon: Icons.check,
    label: 'Tasks',
  ),
  FloatingNavItem(
    icon: Icons.build_outlined,
    selectedIcon: Icons.build,
    label: 'Services',
  ),
];

Widget _host(int selected, ValueChanged<int> onSelected) => MaterialApp(
  home: Scaffold(
    bottomNavigationBar: FloatingNavBar(
      items: _items,
      selectedIndex: selected,
      onSelected: onSelected,
    ),
  ),
);

void main() {
  testWidgets('shows the selected icon and reports taps on other tabs', (
    tester,
  ) async {
    final taps = <int>[];
    await tester.pumpWidget(_host(1, taps.add));

    expect(find.byIcon(Icons.wallet), findsOneWidget); // selected style
    expect(find.byIcon(Icons.home_outlined), findsOneWidget);

    await tester.tap(find.byIcon(Icons.receipt_outlined));
    await tester.tap(find.byIcon(Icons.wallet)); // already selected: ignored
    expect(taps, [2]);
  });

  testWidgets('labels are available to screen readers', (tester) async {
    await tester.pumpWidget(_host(0, (_) {}));
    expect(find.bySemanticsLabel('Bills'), findsOneWidget);
    expect(find.bySemanticsLabel('Services'), findsOneWidget);
  });

  testWidgets('fits a 320px phone without overflow', (tester) async {
    tester.view.physicalSize = const Size(320, 640);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(_host(4, (_) {}));
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
  });

  testWidgets('only the selected tab shows its name', (tester) async {
    await tester.pumpWidget(_host(2, (_) {}));
    await tester.pumpAndSettle();
    expect(find.text('Bills'), findsOneWidget);
    expect(find.text('Money'), findsNothing);
    expect(find.text('Dashboard'), findsNothing);
  });

  testWidgets('NavBarInset lifts the add button only inside the nav', (
    tester,
  ) async {
    late FloatingActionButtonLocation inside;
    late FloatingActionButtonLocation outside;
    await tester.pumpWidget(
      MaterialApp(
        home: Column(
          children: [
            Builder(
              builder: (c) {
                outside = NavBarInset.fabLocation(c);
                return const SizedBox();
              },
            ),
            NavBarInset(
              height: 90,
              child: Builder(
                builder: (c) {
                  inside = NavBarInset.fabLocation(c);
                  return const SizedBox();
                },
              ),
            ),
          ],
        ),
      ),
    );
    expect(outside, FloatingActionButtonLocation.endFloat);
    expect(inside, isNot(FloatingActionButtonLocation.endFloat));
  });
}
