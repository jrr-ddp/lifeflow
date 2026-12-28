import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../core/widgets/floating_nav_bar.dart';
import '../services/app_update_service.dart';
import '../services/notifications/card_reminder_service.dart';
import 'dashboard/dashboard_screen.dart';
import 'money/money_screen.dart';
import 'bills/bills_screen.dart';
import 'tasks/tasks_screen.dart';
import 'services/services_screen.dart';
import 'navigation_intent.dart';

class MainNavigation extends ConsumerStatefulWidget {
  const MainNavigation({super.key});

  @override
  ConsumerState<MainNavigation> createState() => _MainNavigationState();
}

class _MainNavigationState extends ConsumerState<MainNavigation>
    with WidgetsBindingObserver {
  final List<Widget> _screens = const [
    DashboardScreen(),
    MoneyScreen(),
    BillsScreen(),
    TasksScreen(),
    ServicesScreen(),
  ];

  static const _items = [
    FloatingNavItem(
      icon: Icons.dashboard_outlined,
      selectedIcon: Icons.dashboard_rounded,
      label: 'Dashboard',
    ),
    FloatingNavItem(
      icon: Icons.account_balance_wallet_outlined,
      selectedIcon: Icons.account_balance_wallet_rounded,
      label: 'Money',
    ),
    FloatingNavItem(
      icon: Icons.receipt_long_outlined,
      selectedIcon: Icons.receipt_long_rounded,
      label: 'Bills',
    ),
    FloatingNavItem(
      icon: Icons.check_circle_outline_rounded,
      selectedIcon: Icons.check_circle_rounded,
      label: 'Tasks',
    ),
    FloatingNavItem(
      icon: Icons.build_circle_outlined,
      selectedIcon: Icons.build_circle_rounded,
      label: 'Services',
    ),
  ];

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    // Card payment reminders follow the latest balances.
    CardReminderService.instance.refresh();
    // Once the app is open (after unlock), offer a waiting Play update.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) AppUpdateService.instance.checkAndPrompt(context);
    });
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  /// Leaving the app: re-plan card reminders so amounts added in this
  /// session (purchases, payments) are in them.
  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.paused) {
      CardReminderService.instance.refresh();
    }
  }

  @override
  Widget build(BuildContext context) {
    final currentIndex = ref.watch(navIndexProvider);
    // The bar floats over the screens (no strip behind it). Screens draw
    // to the bottom and lift their add button above the bar.
    final safeBottom = MediaQuery.paddingOf(context).bottom;
    const barBottomGap = 6.0;
    final inset = FloatingNavBar.height + barBottomGap + safeBottom;

    return Scaffold(
      resizeToAvoidBottomInset: false,
      extendBody: true,
      backgroundColor: Colors.transparent,
      body: NavBarInset(
        height: inset,
        child: IndexedStack(index: currentIndex, children: _screens),
      ),
      bottomNavigationBar: SafeArea(
        top: false,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 0, 16, barBottomGap),
          child: FloatingNavBar(
            items: _items,
            selectedIndex: currentIndex,
            onSelected: (index) {
              ref.read(navIndexProvider.notifier).state = index;
            },
          ),
        ),
      ),
    );
  }
}
