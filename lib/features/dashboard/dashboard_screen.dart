import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lifeflow/app/theme/lifeflow_theme.dart';
import 'package:lifeflow/core/widgets/swipeable_widgets.dart';
import 'package:lifeflow/core/widgets/skeleton_widgets.dart';
import 'package:lifeflow/features/onboarding/quick_start_dialog.dart';
import 'package:lifeflow/features/onboarding/currency_onboarding_dialog.dart';
import 'package:lifeflow/features/onboarding/account_onboarding_dialog.dart';
import 'package:lifeflow/features/onboarding/daily_reminder_prompt.dart';
import 'package:lifeflow/features/settings/help_screen.dart';
import 'package:lifeflow/core/widgets/card_kit.dart';
import 'package:lifeflow/core/widgets/module_header.dart';
import 'package:lifeflow/features/dashboard/widgets/breakdown_sheet.dart';
import 'package:lifeflow/features/dashboard/widgets/cash_flow_card.dart';
import 'package:lifeflow/core/utils/category_colors.dart';
import 'package:lifeflow/features/dashboard/widgets/currency_breakdown.dart';
import 'package:lifeflow/features/dashboard/widgets/dashboard_panel.dart';
import 'package:lifeflow/features/services/service_actions.dart'
    show showServiceSheet;
import 'package:lifeflow/features/dashboard/widgets/help_tip_card.dart';
import 'package:lifeflow/features/dashboard/widgets/month_switcher.dart';
import '../../data/local/isar_service.dart';
import 'package:lifeflow/services/currency_service.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:intl/intl.dart';
import 'dashboard_conroller.dart';
import 'dashboard_layout.dart';
import '../tasks/tasks_controller.dart';
import '../money/add_transaction_screen.dart';
import '../bills/add_edit_bill_screen.dart';
import '../tasks/add_edit_task_screen.dart';
import '../services/add_edit_service_screen.dart';
import '../services/add_edit_asset_screen.dart';
import '../../data/repositories/service_repository.dart';
import '../../data/models/transaction.dart';
import '../../data/models/task_item.dart';
import '../../data/repositories/auth_repository.dart';
import '../auth/login_screen.dart';
import '../../app/app.dart';
import '../settings/settings_screen.dart';
import '../../core/widgets/floating_nav_bar.dart';
import '../../core/utils/task_skip_label.dart';
import '../../core/widgets/motion.dart';
import '../../core/widgets/expandable_fab.dart';
import '../../core/widgets/premium_gate.dart';
import '../../features/money/widgets/monthly_comparison_bar_chart.dart';
import '../../features/money/widgets/financial_trend_line_chart.dart';
import '../money/money_controller.dart';
import '../accounts/accounts_controller.dart';
import '../accounts/accounts_screen.dart';
import '../accounts/widgets/account_card.dart';
import '../navigation_intent.dart';
import 'dashboard_breakdown.dart';

class DashboardScreen extends ConsumerStatefulWidget {
  const DashboardScreen({super.key});

  @override
  ConsumerState<DashboardScreen> createState() => _DashboardScreenState();
}

class _DashboardScreenState extends ConsumerState<DashboardScreen> {
  @override
  void initState() {
    super.initState();
    Future.microtask(() {
      ref.read(dashboardProvider.notifier).loadDashboard();
      ref.read(accountsProvider.notifier).loadData();
      _checkFirstLaunch();
      _checkDailyReminderPrompt();
    });
  }

  /// Unlike `_checkFirstLaunch`, this isn't gated on first launch — the
  /// transaction count only crosses the "show the reminder prompt" threshold
  /// well after the user has been using the app for a while, so this check
  /// runs on every dashboard load and is cheap/no-op once already resolved.
  Future<void> _checkDailyReminderPrompt() async {
    final isar = await IsarService.ensureInitialized();
    final transactionCount = await isar.transactions.count();
    if (!mounted) return;
    await DailyReminderPrompt.showIfNeeded(
      context,
      transactionCount: transactionCount,
    );
  }

  Future<void> _checkFirstLaunch() async {
    final prefs = await SharedPreferences.getInstance();
    final isFirstLaunch = prefs.getBool('first_launch') ?? true;

    if (isFirstLaunch && mounted) {
      Future.delayed(const Duration(milliseconds: 800), () async {
        if (!mounted) return;

        //  STEP 1: Show currency onboarding FIRST
        await CurrencyOnboardingDialog.showIfNeeded(context);

        if (!mounted) return;

        //  STEP 2: Prompt to set up first account
        await AccountOnboardingDialog.showIfNeeded(context);

        if (!mounted) return;

        //  STEP 3: Then show quick start guide
        QuickStartDialog.show(context);

        // Mark first launch as complete
        prefs.setBool('first_launch', false);
      });
    }
  }

  Future<void> _logout(BuildContext context) async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Logout'),
        content: const Text('Are you sure you want to logout?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Logout'),
          ),
        ],
      ),
    );

    if (confirm == true) {
      await AuthRepository().logout();
      ref.invalidate(isLoggedInProvider);

      if (!mounted) return;

      Navigator.of(context).pushAndRemoveUntil(
        MaterialPageRoute(builder: (context) => const LoginScreen()),
        (route) => false,
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(dashboardProvider);
    final layout = ref.watch(dashboardLayoutProvider);
    final colors = LifeFlowScreenTheme.dashboard(context);
    // Shared by both the dashboard's inline "Quick Actions" grid and the
    // FAB's pop-up sheet, so the two never drift into duplicated (and
    // possibly diverging) copies of the same navigation/refresh logic.
    final quickActions = _quickActions();

    return Scaffold(
      backgroundColor: colors.body,
      appBar: AppBar(
        backgroundColor: colors.header,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        scrolledUnderElevation: 0,
        toolbarHeight: kModuleToolbarHeight,
        titleSpacing: 16,
        title: ModuleTitle(
          icon: Icons.space_dashboard_rounded,
          color: LifeFlowPalette.brandEndOf(context),
          title: 'Dashboard',
          subtitle:
              '${greetingFor(DateTime.now())} · '
              '${DateFormat('EEE, d MMM').format(DateTime.now())}',
        ),
        actions: [
          const ThemeToggleAction(),
          SettingsAction(
            onPressed: () => Navigator.push(
              context,
              MaterialPageRoute(builder: (context) => const SettingsScreen()),
            ),
          ),
          HeaderAction(
            icon: Icons.logout_rounded,
            tooltip: 'Logout',
            color: Theme.of(context).colorScheme.error,
            onPressed: () => _logout(context),
          ),
          const SizedBox(width: 10),
        ],
      ),
      body: Column(
        children: [
          const TrialBanner(),
          Expanded(
            child: RefreshIndicator(
              onRefresh: () =>
                  ref.read(dashboardProvider.notifier).loadDashboard(),
              child: state.isLoading
                  ? const SkeletonDashboardContent()
                  : CustomScrollView(
                      physics: const AlwaysScrollableScrollPhysics(),
                      slivers: [
                        if (layout.isVisible(DashboardSection.helpCard))
                          SliverToBoxAdapter(
                            child: Container(
                              color: colors.header,
                              child: Padding(
                                padding: const EdgeInsets.fromLTRB(
                                  16,
                                  8,
                                  16,
                                  20,
                                ),
                                child: EntranceMotion(
                                  style: EntranceStyle.pop,
                                  child: _buildHelpCard(colors),
                                ),
                              ),
                            ),
                          ),
                        SliverToBoxAdapter(
                          child: Container(
                            color: colors.body,
                            child: Padding(
                              padding: EdgeInsets.fromLTRB(
                                16,
                                20,
                                16,
                                24 + navListBottomSpace(context),
                              ),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  _buildMonthHeader(),
                                  const SizedBox(height: 16),

                                  // Cards in the user's order, hidden ones
                                  // skipped (Settings → Dashboard cards).
                                  for (final (i, section)
                                      in layout.visibleOrder.indexed)
                                    Padding(
                                      padding: EdgeInsets.only(
                                        bottom:
                                            section == DashboardSection.summary
                                            ? 16
                                            : 24,
                                      ),
                                      // Cards arrive one after another.
                                      child: EntranceMotion(
                                        key: ValueKey(section),
                                        index: i.clamp(0, 3),
                                        style: _entranceStyle(section),
                                        child: _buildDashboardSection(
                                          section,
                                          state,
                                          colors,
                                        ),
                                      ),
                                    ),
                                  if (layout.visibleOrder.isEmpty)
                                    _buildEmptyCard(
                                      colors,
                                      Icons.dashboard_customize_outlined,
                                      'All dashboard cards are hidden',
                                      'Turn them back on in Settings → '
                                          'Dashboard cards',
                                    ),
                                ],
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
            ),
          ),
        ],
      ),
      floatingActionButtonLocation: NavBarInset.fabLocation(context),
      floatingActionButton: Padding(
        padding: const EdgeInsets.only(bottom: 8, right: 4),
        child: ExpandableFAB(items: quickActions),
      ),
    );
  }

  /// The six add-actions shown both inline on the dashboard (Quick Actions
  /// grid) and in the FAB's pop-up sheet — one list so the two never
  /// diverge on what each action actually does.
  List<FABMenuItem> _quickActions() {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return [
      FABMenuItem(
        label: 'Add Income',
        subtitle: 'Record earnings',
        icon: Icons.trending_up_rounded,
        color: isDark
            ? LifeFlowPalette.darkSuccess
            : LifeFlowPalette.lightSuccess,
        onTap: () async {
          final result = await Navigator.push(
            context,
            MaterialPageRoute(
              builder: (context) => const AddTransactionScreen(
                initialType: TransactionType.income,
              ),
            ),
          );
          if (result == true && mounted) {
            ref.read(dashboardProvider.notifier).loadDashboard();
          }
        },
      ),
      FABMenuItem(
        label: 'Add Expense',
        subtitle: 'Track spending',
        icon: Icons.trending_down_rounded,
        color: isDark
            ? LifeFlowPalette.darkDanger
            : LifeFlowPalette.lightDanger,
        onTap: () async {
          final result = await Navigator.push(
            context,
            MaterialPageRoute(
              builder: (context) => const AddTransactionScreen(
                initialType: TransactionType.expense,
              ),
            ),
          );
          if (result == true && mounted) {
            ref.read(dashboardProvider.notifier).loadDashboard();
          }
        },
      ),
      FABMenuItem(
        label: 'Add Bill',
        subtitle: 'Schedule payment',
        icon: Icons.receipt_long_rounded,
        color: isDark
            ? LifeFlowPalette.darkWarning
            : LifeFlowPalette.lightWarning,
        onTap: () async {
          final result = await Navigator.push(
            context,
            MaterialPageRoute(builder: (context) => const AddEditBillScreen()),
          );
          if (result == true && mounted) {
            ref.read(dashboardProvider.notifier).loadDashboard();
          }
        },
      ),
      FABMenuItem(
        label: 'Add Task',
        subtitle: 'Create reminder',
        icon: Icons.task_alt_rounded,
        color: isDark
            ? LifeFlowPalette.darkPrimary
            : LifeFlowPalette.lightPrimary,
        onTap: () async {
          final result = await Navigator.push(
            context,
            MaterialPageRoute(builder: (context) => const AddEditTaskScreen()),
          );
          if (result == true && mounted) {
            ref.read(dashboardProvider.notifier).loadDashboard();
          }
        },
      ),
      FABMenuItem(
        label: 'Add Asset',
        subtitle: 'Create an asset',
        icon: Icons.inventory_2_rounded,
        color: isDark
            ? LifeFlowPalette.darkPrimary
            : LifeFlowPalette.lightPrimary,
        onTap: () async {
          final result = await Navigator.push(
            context,
            MaterialPageRoute(builder: (context) => const AddEditAssetScreen()),
          );
          if (result == true && mounted) {
            ref.read(dashboardProvider.notifier).loadDashboard();
          }
        },
      ),
      FABMenuItem(
        label: 'Add Service',
        subtitle: 'Schedule maintenance',
        icon: Icons.handyman_rounded,
        color: isDark
            ? LifeFlowPalette.darkPurple
            : LifeFlowPalette.lightPurple,
        onTap: () async {
          final assets = await AssetRepository().getAll();
          if (!mounted) return;

          if (assets.isEmpty) {
            await showDialog<void>(
              context: context,
              builder: (context) => AlertDialog(
                title: const Text('No Assets Found'),
                content: const Text(
                  'Please create an asset first before adding a service.',
                ),
                actions: [
                  TextButton(
                    onPressed: () => Navigator.pop(context),
                    child: const Text('OK'),
                  ),
                ],
              ),
            );
            return;
          }

          final result = await Navigator.push(
            context,
            MaterialPageRoute(
              builder: (context) => const AddEditServiceScreen(),
            ),
          );
          if (result == true && mounted) {
            ref.read(dashboardProvider.notifier).loadDashboard();
          }
        },
      ),
    ];
  }

  Widget _buildDashboardSection(
    DashboardSection section,
    DashboardState state,
    LifeFlowScreenColors colors,
  ) {
    switch (section) {
      case DashboardSection.helpCard:
        return _buildHelpCard(colors);
      case DashboardSection.summary:
        return _buildSummaryCards(state, colors);
      case DashboardSection.netWorth:
        return _buildNetWorthWidget(context);
      case DashboardSection.monthlyComparison:
        return _buildMonthlyComparisonSection(context, ref);
      case DashboardSection.trend:
        return _buildTrendSection(context, ref);
      case DashboardSection.bills:
        final color = _sectionColor(section);
        final now = DateTime.now();
        return DashboardPanel(
          title: 'Upcoming bills',
          subtitle: 'Overdue and next 7 days',
          icon: Icons.receipt_long_rounded,
          color: color,
          colors: colors,
          onSeeAll: () => _openTab(2),
          empty: DashboardEmptyRow(
            icon: Icons.event_available_rounded,
            text: 'No bills due this week',
            color: color,
            actionLabel: 'Add bill',
            onAction: () => _runQuickAction('Add Bill'),
          ),
          rows: [
            for (final bill in state.upcomingBills)
              DashboardBillRow(bill: bill, now: now, onTap: () => _openTab(2)),
          ],
        );
      case DashboardSection.tasks:
        final color = _sectionColor(section);
        return DashboardPanel(
          title: 'Today\'s tasks',
          subtitle: DateFormat('EEEE, d MMMM').format(DateTime.now()),
          icon: Icons.task_alt_rounded,
          color: color,
          colors: colors,
          onSeeAll: () => _openTab(3),
          empty: DashboardEmptyRow(
            icon: Icons.wb_sunny_outlined,
            text: 'Nothing due today',
            color: color,
            actionLabel: 'Add task',
            onAction: () => _runQuickAction('Add Task'),
          ),
          rows: [
            for (final task in state.todayTasks) _buildTaskCard(task, colors),
          ],
        );
      case DashboardSection.services:
        final color = _sectionColor(section);
        final now = DateTime.now();
        return DashboardPanel(
          title: 'Service reminders',
          subtitle: 'Overdue and next 30 days',
          icon: Icons.build_rounded,
          color: color,
          colors: colors,
          onSeeAll: () => _openTab(4),
          empty: DashboardEmptyRow(
            icon: Icons.verified_outlined,
            text: 'No services due soon',
            color: color,
          ),
          rows: [
            for (final service in state.upcomingServices)
              DashboardServiceRow(
                service: service,
                asset: state.assets[service.assetId],
                assetName: state.assetNames[service.assetId] ?? 'Unknown asset',
                now: now,
                onTap: () async {
                  await showServiceSheet(
                    context,
                    ref,
                    service,
                    state.assets[service.assetId],
                  );
                  if (mounted) {
                    ref.read(dashboardProvider.notifier).loadDashboard();
                  }
                },
              ),
          ],
        );
    }
  }

  Color _sectionColor(DashboardSection s) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return switch (s) {
      DashboardSection.bills =>
        isDark ? LifeFlowPalette.darkWarning : LifeFlowPalette.lightWarning,
      DashboardSection.services =>
        isDark ? LifeFlowPalette.darkPurple : LifeFlowPalette.lightPurple,
      _ => LifeFlowPalette.brandEndOf(context),
    };
  }

  /// Switch to a bottom-nav tab (2 Bills, 3 Tasks, 4 Services).
  void _openTab(int index) {
    ref.read(navIndexProvider.notifier).state = index;
  }

  /// Runs the matching "+" menu action, e.g. 'Add Bill'.
  Future<void> _runQuickAction(String label) =>
      _quickActions().firstWhere((a) => a.label == label).onTap();

  /// Each dashboard card comes in its own way, so the page feels alive.
  EntranceStyle _entranceStyle(DashboardSection s) => switch (s) {
    DashboardSection.helpCard => EntranceStyle.rise,
    DashboardSection.summary => EntranceStyle.rise,
    DashboardSection.netWorth => EntranceStyle.flip,
    DashboardSection.monthlyComparison => EntranceStyle.fromLeft,
    DashboardSection.trend => EntranceStyle.fromRight,
    DashboardSection.bills ||
    DashboardSection.tasks ||
    DashboardSection.services => EntranceStyle.rise,
  };

  Widget _buildHelpCard(LifeFlowScreenColors colors) {
    return HelpTipCard(
      colors: colors,
      onTap: () => Navigator.push(
        context,
        MaterialPageRoute(builder: (context) => const HelpScreen()),
      ),
    );
  }

  Widget _buildMonthHeader() {
    final state = ref.watch(dashboardProvider);
    final now = state.selectedMonth ?? DateTime.now();
    return MonthSwitcher(
      month: DateTime(now.year, now.month),
      colors: LifeFlowScreenTheme.dashboard(context),
      onChanged: (month) {
        ref.read(dashboardProvider.notifier).changeMonth(month);
        ref.read(moneyProvider.notifier).changeMonth(month);
      },
    );
  }

  Future<List<MonthlyComparisonData>> _getMonthlyComparisonData(
    WidgetRef ref,
  ) async {
    // ← REMOVE currencyCode parameter entirely
    try {
      final state = ref.read(moneyProvider);
      final allTransactions = state.transactions;

      final monthsSet =
          allTransactions
              .map((t) => DateTime(t.date.year, t.date.month, 1))
              .toSet()
              .toList()
            ..sort();

      final now = DateTime.now();
      final dataStartMonth = DateTime(now.year, now.month - 11, 1);

      for (
        var testMonth = dataStartMonth;
        !testMonth.isAfter(DateTime(now.year, now.month, 1));
        testMonth = DateTime(testMonth.year, testMonth.month + 1, 1)
      ) {
        if (!monthsSet.any(
          (m) => m.year == testMonth.year && m.month == testMonth.month,
        )) {
          monthsSet.add(testMonth);
        }
      }
      monthsSet.sort();

      List<MonthlyComparisonData> monthlyData = [];

      for (var month in monthsSet) {
        final nextMonth = DateTime(month.year, month.month + 1, 1);

        final monthTransactions = allTransactions.where((t) {
          return !t.date.isBefore(month) && t.date.isBefore(nextMonth);
        }).toList();

        // Collect ALL currencies — no filtering here
        final Map<String, double> incByCode = {};
        final Map<String, double> expByCode = {};
        final Map<String, double> pIncByCode = {};
        final Map<String, double> pExpByCode = {};

        double totalIncome = 0;
        double totalExpense = 0;
        double personalIncome = 0;
        double personalExpense = 0;
        double businessIncome = 0;
        double businessExpense = 0;

        for (var t in monthTransactions) {
          final amount = t.amount;
          final code = t.currency;
          final isPersonal = t.scope == TransactionScope.personal;

          if (t.type == TransactionType.income) {
            totalIncome += amount;
            incByCode[code] = (incByCode[code] ?? 0) + amount; // ALL currencies
            if (isPersonal) {
              personalIncome += amount;
              pIncByCode[code] = (pIncByCode[code] ?? 0) + amount;
            } else {
              businessIncome += amount;
            }
          } else if (t.type == TransactionType.expense) {
            totalExpense += amount;
            expByCode[code] = (expByCode[code] ?? 0) + amount; // ALL currencies
            if (isPersonal) {
              personalExpense += amount;
              pExpByCode[code] = (pExpByCode[code] ?? 0) + amount;
            } else {
              businessExpense += amount;
            }
          }
        }

        monthlyData.add(
          MonthlyComparisonData(
            month: month,
            income: totalIncome, // total of ALL currencies combined
            expense: totalExpense,
            personalIncome: personalIncome,
            personalExpense: personalExpense,
            businessIncome: businessIncome,
            businessExpense: businessExpense,
            incomeByCode: incByCode, // per-currency breakdown
            expenseByCode: expByCode,
            personalIncomeByCode: pIncByCode,
            personalExpenseByCode: pExpByCode,
          ),
        );
      }

      return monthlyData;
    } catch (e) {
      // debugPrint('❌ Error generating monthly comparison data: $e');
      rethrow;
    }
  }

  /// Placeholder in the chart-card shape while data loads, or when it
  /// fails.
  Widget _chartPlaceholder({bool error = false}) {
    final colors = LifeFlowScreenTheme.dashboard(context);
    return Container(
      height: error ? 160 : 340,
      decoration: lifeCardDecoration(context, colors.card),
      child: Center(
        child: error
            ? Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(
                    Icons.error_outline_rounded,
                    size: 40,
                    color: Theme.of(context).colorScheme.error,
                  ),
                  const SizedBox(height: 10),
                  const Text('Could not load the chart'),
                ],
              )
            : const CircularProgressIndicator(),
      ),
    );
  }

  List<String> _chartCurrencies(List<MonthlyComparisonData> data) => data
      .expand((d) => [...d.incomeByCode.keys, ...d.expenseByCode.keys])
      .toSet()
      .toList();

  Widget _buildMonthlyComparisonSection(BuildContext context, WidgetRef ref) {
    final selectedMonth = ref.watch(moneyProvider).selectedMonth;
    return FutureBuilder<List<MonthlyComparisonData>>(
      future: _getMonthlyComparisonData(ref),
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return _chartPlaceholder();
        }
        if (snapshot.hasError) return _chartPlaceholder(error: true);
        if (!snapshot.hasData || snapshot.data!.isEmpty) {
          return const SizedBox.shrink();
        }
        return EnhancedMonthlyComparisonChart(
          allData: snapshot.data!,
          selectedMonth: selectedMonth,
          availableCurrencies: _chartCurrencies(snapshot.data!),
        );
      },
    );
  }

  Widget _buildTrendSection(BuildContext context, WidgetRef ref) {
    final selectedMonth = ref.watch(moneyProvider).selectedMonth;
    return FutureBuilder<List<MonthlyComparisonData>>(
      future: _getMonthlyComparisonData(ref),
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return _chartPlaceholder();
        }
        if (snapshot.hasError) return _chartPlaceholder(error: true);
        if (!snapshot.hasData || snapshot.data!.isEmpty) {
          return const SizedBox.shrink();
        }
        return FinancialTrendLineChart(
          allData: snapshot.data!,
          selectedMonth: selectedMonth,
          availableCurrencies: _chartCurrencies(snapshot.data!),
        );
      },
    );
  }

  // SUMMARY CARDS — updated to show SVG symbol for AED, text for all others
  Widget _buildSummaryCards(DashboardState state, LifeFlowScreenColors colors) {
    // Get default currency
    final defaultCurrency = CurrencyService.instance.code;

    // Get totals for default currency
    final defaultIncome = state.totalIncomeByCurrency[defaultCurrency] ?? 0;
    final defaultExpense = state.totalExpenseByCurrency[defaultCurrency] ?? 0;
    final defaultBalance = state.balanceByCurrency[defaultCurrency] ?? 0;

    // Check if there are other currencies
    final allIncomeCurrencies = state.totalIncomeByCurrency.keys.toSet();
    final allExpenseCurrencies = state.totalExpenseByCurrency.keys.toSet();
    final allCurrencies = {...allIncomeCurrencies, ...allExpenseCurrencies};
    final otherCurrencies = allCurrencies
        .where((c) => c != defaultCurrency)
        .toList();

    return Column(
      children: [
        CashFlowCard(
          currency: defaultCurrency,
          income: defaultIncome,
          expense: defaultExpense,
          balance: defaultBalance,
          colors: colors,
          onIncomeTap: () => _showBreakdownSheet(TransactionType.income),
          onExpenseTap: () => _showBreakdownSheet(TransactionType.expense),
          onBalanceTap: _openMoneyReports,
        ),

        // Money moved in other currencies too
        if (otherCurrencies.isNotEmpty) ...[
          const SizedBox(height: 10),
          MoreCurrenciesButton(
            codes: otherCurrencies,
            colors: colors,
            onTap: () => _showDashboardMultiCurrencyDetails(state, colors),
          ),
        ],
      ],
    );
  }

  /// Balance card → Money tab → Reports (monthly cash-flow has no list of its
  /// own; Reports is the closest existing view).
  void _openMoneyReports() {
    final month = ref.read(dashboardProvider).selectedMonth;
    if (month != null) ref.read(moneyProvider.notifier).changeMonth(month);
    ref.read(moneyViewRequestProvider.notifier).state =
        MoneyViewRequest.reports();
    ref.read(navIndexProvider.notifier).state = 1;
  }

  /// Jump to the Money tab's Income/Expenses list, optionally filtered to one
  /// category, for the month currently shown on the dashboard.
  void _jumpToMoney(TransactionType type, {int? categoryId}) {
    final month = ref.read(dashboardProvider).selectedMonth;
    if (month != null) ref.read(moneyProvider.notifier).changeMonth(month);
    ref
        .read(moneyViewRequestProvider.notifier)
        .state = type == TransactionType.income
        ? MoneyViewRequest.income(categoryId: categoryId)
        : MoneyViewRequest.expenses(categoryId: categoryId);
    ref.read(navIndexProvider.notifier).state = 1;
  }

  /// Income/Expense card → bottom sheet with this month's per-category
  /// breakdown; each row jumps into the matching Money list filtered to it.
  Future<void> _showBreakdownSheet(TransactionType type) async {
    final state = ref.read(dashboardProvider);
    final currencyCode = CurrencyService.instance.code;
    final rows = buildCategoryBreakdown(
      transactions: state.monthTransactions,
      type: type,
      currencyCode: currencyCode,
      categoryNamesById: state.categoryNames,
    );
    await showCategoryBreakdownSheet(
      context,
      isIncome: type == TransactionType.income,
      rows: rows,
      currencyCode: currencyCode,
      month: state.selectedMonth ?? DateTime.now(),
      colorFor: (id) =>
          categoryColorFor(id: id, colorValue: state.categoryColorValues[id]),
      onOpen: (categoryId) => _jumpToMoney(type, categoryId: categoryId),
    );
  }

  //UPDATE: Single currency summary card
  /// Shared glass-card treatment for the dashboard's list rows (bills,
  /// tasks, services, empty states) and the chart card — a translucent
  /// tint instead of a flat fill, plus a colored ambient shadow under a
  /// soft black lift shadow. `tint` defaults to the theme's primary so
  /// untinted cards (e.g. the chart container) still read as "glass".
  BoxDecoration _glassCardDecoration({
    Color? tint,
    Color? borderColor,
    double borderWidth = 1,
  }) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final accent = tint ?? Theme.of(context).colorScheme.primary;
    final base = Color.alphaBlend(
      accent.withValues(alpha: isDark ? 0.08 : 0.05),
      Theme.of(context).colorScheme.surface,
    );
    // The sheen is baked into the fill itself (a lighter top fading to
    // `base`) rather than a `foregroundDecoration` — that paints in FRONT
    // of the card's content and was washing out the text sitting on top of
    // it, especially in light theme where the highlight alpha is higher.
    final sheenTop = Color.alphaBlend(
      Colors.white.withValues(alpha: isDark ? 0.05 : 0.22),
      base,
    );
    return BoxDecoration(
      gradient: LinearGradient(
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
        stops: const [0.0, 0.7],
        colors: [sheenTop, base],
      ),
      borderRadius: BorderRadius.circular(LifeFlowTheme.radius),
      border: Border.all(
        color: borderColor ?? accent.withValues(alpha: isDark ? 0.20 : 0.12),
        width: borderWidth,
      ),
      boxShadow: [
        BoxShadow(
          color: accent.withValues(alpha: isDark ? 0.14 : 0.08),
          blurRadius: 18,
          offset: const Offset(0, 8),
        ),
        BoxShadow(
          color: Colors.black.withValues(alpha: isDark ? 0.20 : 0.03),
          blurRadius: 6,
          offset: const Offset(0, 2),
        ),
      ],
    );
  }

  /// A circular icon badge with a soft colored glow — the same shape used
  /// on the summary cards and Net Worth banner, replacing the old flat
  /// rounded-square icon tiles.
  Widget _glassIconBadge(
    IconData icon,
    Color color, {
    double size = 48,
    double? iconSize,
  }) {
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        color: color.withValues(alpha: 0.16),
        boxShadow: [
          BoxShadow(
            color: color.withValues(alpha: 0.22),
            blurRadius: 12,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Icon(icon, color: color, size: iconSize ?? size * 0.42),
    );
  }

  Widget _buildEmptyCard(
    LifeFlowScreenColors colors,
    IconData icon,
    String title,
    String subtitle,
  ) {
    final secondary = Theme.of(context).colorScheme.secondary;
    return Container(
      margin: const EdgeInsets.only(bottom: 8),
      padding: const EdgeInsets.all(16),
      decoration: _glassCardDecoration(tint: secondary),
      child: Row(
        children: [
          _glassIconBadge(icon, secondary, size: 48),
          const SizedBox(width: 16),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(title, style: Theme.of(context).textTheme.bodyMedium),
                const SizedBox(height: 4),
                Text(subtitle, style: Theme.of(context).textTheme.bodySmall),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildTaskCard(TaskItem task, LifeFlowScreenColors colors) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final isCompleted = task.isCompleted;
    final isSkipped = task.isSkipped;
    final isUrgent = task.priority == TaskPriority.urgent;

    final completedColor = isDark
        ? LifeFlowPalette.darkSuccess
        : LifeFlowPalette.lightSuccess;
    final accentColor = isSkipped
        ? Colors.orange
        : isCompleted
        ? completedColor
        : isUrgent
        ? Colors.red
        : Theme.of(context).colorScheme.primary;

    final canSkip = !isCompleted;

    final cardWidget = GestureDetector(
      onTap: () => _showTaskDetails(task),
      // Plain row inside the "Today's tasks" panel; the card colour hides
      // the swipe background until the row is swiped.
      child: Container(
        decoration: BoxDecoration(
          color: colors.card,
          border: isUrgent && !isCompleted
              ? Border(left: BorderSide(color: accentColor, width: 3))
              : null,
        ),
        child: Material(
          type: MaterialType.transparency,
          child: ListTile(
            contentPadding: const EdgeInsets.fromLTRB(10, 2, 8, 2),
            leading: isSkipped
                ? SizedBox(
                    width: 40,
                    child: Icon(
                      Icons.skip_next_rounded,
                      color: Colors.orange.withValues(alpha: 0.8),
                      size: 24,
                    ),
                  )
                : task.isReminderOnly
                ? _glassIconBadge(
                    Icons.notifications_active,
                    accentColor,
                    size: 40,
                    iconSize: 20,
                  )
                : _TaskCheck(
                    checked: isCompleted,
                    color: completedColor,
                    ring: accentColor,
                    onTap: () {
                      HapticFeedback.mediumImpact();
                      ref.read(tasksProvider.notifier).toggleComplete(task.id);
                      ref.read(dashboardProvider.notifier).loadDashboard();
                    },
                  ),
            title: Row(
              children: [
                Icon(
                  _taskTypeIcon(task.taskType),
                  size: 13,
                  color: accentColor.withValues(alpha: 0.8),
                ),
                const SizedBox(width: 5),
                Expanded(
                  child: Text(
                    task.title,
                    style: Theme.of(context).textTheme.labelLarge?.copyWith(
                      decoration: isCompleted
                          ? TextDecoration.lineThrough
                          : null,
                      color: isSkipped
                          ? Theme.of(context).textTheme.bodySmall?.color
                          : null,
                    ),
                  ),
                ),
                if (isSkipped)
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 6,
                      vertical: 2,
                    ),
                    decoration: BoxDecoration(
                      color: Colors.orange.withValues(alpha: 0.15),
                      borderRadius: BorderRadius.circular(4),
                      border: Border.all(
                        color: Colors.orange.withValues(alpha: 0.4),
                      ),
                    ),
                    child: Text(
                      task.skippedBadge,
                      style: Theme.of(context).textTheme.labelSmall?.copyWith(
                        color: Colors.orange,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
              ],
            ),
            subtitle: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                if (task.description != null && task.description!.isNotEmpty)
                  Padding(
                    padding: const EdgeInsets.only(top: 3),
                    child: Text(
                      task.description!,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: Theme.of(context).textTheme.bodySmall,
                    ),
                  ),
                if (task.subTasks.isNotEmpty)
                  Padding(
                    padding: const EdgeInsets.only(top: 5),
                    child: _taskSubtaskProgress(task),
                  ),
                Padding(
                  padding: const EdgeInsets.only(top: 5),
                  child: Wrap(
                    spacing: 5,
                    runSpacing: 3,
                    children: [
                      _taskBadge(
                        _taskTypeIcon(task.taskType),
                        _taskTypeName(task.taskType),
                        accentColor,
                      ),
                      if (task.isRecurring)
                        _taskBadge(
                          Icons.repeat,
                          'Recurring',
                          Theme.of(context).colorScheme.tertiary,
                        ),
                      if (task.priority != TaskPriority.low)
                        _taskBadge(
                          _taskPriorityIcon(task.priority),
                          _taskPriorityName(task.priority),
                          _taskPriorityColor(task.priority),
                        ),
                    ],
                  ),
                ),
              ],
            ),
            trailing: const Icon(Icons.chevron_right_rounded, size: 20),
          ),
        ),
      ),
    );

    return SwipeableListItem(
      itemName: task.title,
      onDelete: () => _showTaskDeleteDialog(task),
      onSkip: canSkip
          ? () {
              HapticFeedback.mediumImpact();
              _showSkipOptions(task);
            }
          : null,
      child: cardWidget,
    );
  }

  void _showSkipOptions(TaskItem task) {
    showModalBottomSheet(
      context: context,
      builder: (ctx) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 20, 20, 12),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                '"${task.title}"',
                style: Theme.of(
                  context,
                ).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w700),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
              const SizedBox(height: 4),
              Text(
                'What would you like to do?',
                style: Theme.of(context).textTheme.bodySmall,
              ),
              const SizedBox(height: 16),
              ListTile(
                contentPadding: EdgeInsets.zero,
                leading: Container(
                  padding: const EdgeInsets.all(8),
                  decoration: BoxDecoration(
                    color: Colors.orange.withValues(alpha: 0.12),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: const Icon(Icons.skip_next, color: Colors.orange),
                ),
                title: const Text('Skip this occurrence'),
                subtitle: Text(
                  task.isRecurring
                      ? 'Mark as skipped — next occurrence stays on schedule'
                      : 'Mark as skipped and move to completed',
                  style: Theme.of(context).textTheme.bodySmall,
                ),
                onTap: () {
                  Navigator.pop(ctx);
                  ref.read(tasksProvider.notifier).skipTask(task.id);
                  ref.read(dashboardProvider.notifier).loadDashboard();
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(
                      content: Text('"${task.title}" skipped'),
                      duration: const Duration(seconds: 2),
                    ),
                  );
                },
              ),
              const Divider(height: 8),
              ListTile(
                contentPadding: EdgeInsets.zero,
                leading: Container(
                  padding: const EdgeInsets.all(8),
                  decoration: BoxDecoration(
                    color: Theme.of(
                      context,
                    ).colorScheme.primary.withValues(alpha: 0.12),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Icon(
                    Icons.edit_calendar,
                    color: Theme.of(context).colorScheme.primary,
                  ),
                ),
                title: const Text('Move to another day'),
                subtitle: Text(
                  'Pick a new date — task stays active, series continues from there',
                  style: Theme.of(context).textTheme.bodySmall,
                ),
                onTap: () async {
                  Navigator.pop(ctx);
                  final now = DateTime.now();
                  final picked = await showDatePicker(
                    context: context,
                    initialDate:
                        task.dueDate != null && task.dueDate!.isAfter(now)
                        ? task.dueDate!
                        : now.add(const Duration(days: 1)),
                    firstDate: now,
                    lastDate: now.add(const Duration(days: 365)),
                    helpText: 'Move task to',
                  );
                  if (picked == null || !mounted) return;
                  ref
                      .read(tasksProvider.notifier)
                      .rescheduleTask(task.id, picked);
                  ref.read(dashboardProvider.notifier).loadDashboard();
                  if (mounted) {
                    ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(
                        content: Text(
                          '"${task.title}" moved to ${_formatDate(picked)}',
                        ),
                        duration: const Duration(seconds: 2),
                      ),
                    );
                  }
                },
              ),
              const SizedBox(height: 4),
            ],
          ),
        ),
      ),
    );
  }

  String _formatDate(DateTime d) {
    final months = [
      'Jan',
      'Feb',
      'Mar',
      'Apr',
      'May',
      'Jun',
      'Jul',
      'Aug',
      'Sep',
      'Oct',
      'Nov',
      'Dec',
    ];
    final days = ['Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat', 'Sun'];
    return '${days[d.weekday - 1]}, ${d.day} ${months[d.month - 1]}';
  }

  void _showTaskDeleteDialog(TaskItem task) {
    showDialog(
      context: context,
      builder: (_) => AlertDialog(
        title: const Text('Delete Task'),
        content: Text('Delete "${task.title}"?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () {
              ref.read(tasksProvider.notifier).deleteTask(task.id);
              ref.read(dashboardProvider.notifier).loadDashboard();
              Navigator.pop(context);
            },
            style: TextButton.styleFrom(
              foregroundColor: Theme.of(context).colorScheme.error,
            ),
            child: const Text('Delete'),
          ),
        ],
      ),
    );
  }

  Widget _taskSubtaskProgress(TaskItem task) {
    final done = task.subTasks.where((s) => s.isCompleted).length;
    final total = task.subTasks.length;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            const Icon(Icons.checklist, size: 12),
            const SizedBox(width: 4),
            Text(
              '$done/$total sub-tasks',
              style: Theme.of(context).textTheme.bodySmall,
            ),
          ],
        ),
        const SizedBox(height: 3),
        ClipRRect(
          borderRadius: BorderRadius.circular(4),
          child: LinearProgressIndicator(
            value: total == 0 ? 0 : done / total,
            minHeight: 4,
            backgroundColor: Theme.of(
              context,
            ).colorScheme.surfaceContainerHighest,
          ),
        ),
      ],
    );
  }

  Widget _taskBadge(IconData icon, String label, Color color) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(999),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 11, color: color),
          const SizedBox(width: 3),
          Text(
            label,
            style: Theme.of(context).textTheme.bodySmall?.copyWith(
              color: color,
              fontWeight: FontWeight.w600,
              fontSize: 11,
            ),
          ),
        ],
      ),
    );
  }

  void _showTaskDetails(TaskItem task) {
    // Local subtask state for live toggling inside the sheet
    final localSubTasks = task.subTasks.map((s) {
      final copy = SubTask()
        ..uid = s.uid
        ..title = s.title
        ..isCompleted = s.isCompleted;
      return copy;
    }).toList();

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (_) => StatefulBuilder(
        builder: (ctx, setSheet) {
          final isDark = Theme.of(context).brightness == Brightness.dark;
          final accentColor = Theme.of(context).colorScheme.primary;

          return DraggableScrollableSheet(
            initialChildSize: 0.65,
            minChildSize: 0.4,
            maxChildSize: 0.95,
            expand: false,
            builder: (_, sc) => SingleChildScrollView(
              controller: sc,
              padding: const EdgeInsets.all(24),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // Header
                  Row(
                    children: [
                      Container(
                        padding: const EdgeInsets.all(8),
                        decoration: BoxDecoration(
                          color: accentColor.withValues(alpha: 0.12),
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: Icon(
                          _taskTypeIcon(task.taskType),
                          size: 20,
                          color: accentColor,
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Text(
                          task.title,
                          style: Theme.of(context).textTheme.headlineSmall
                              ?.copyWith(fontWeight: FontWeight.w700),
                        ),
                      ),
                    ],
                  ),

                  // Badges
                  const SizedBox(height: 10),
                  Wrap(
                    spacing: 8,
                    runSpacing: 6,
                    children: [
                      _taskBadge(
                        _taskTypeIcon(task.taskType),
                        _taskTypeName(task.taskType),
                        accentColor,
                      ),
                      _taskBadge(
                        _taskPriorityIcon(task.priority),
                        _taskPriorityName(task.priority),
                        _taskPriorityColor(task.priority),
                      ),
                      if (task.isReminderOnly)
                        _taskBadge(
                          Icons.notifications_active,
                          'Reminder Only',
                          Theme.of(context).colorScheme.secondary,
                        ),
                      if (task.isRecurring)
                        _taskBadge(
                          Icons.repeat,
                          'Recurring',
                          Theme.of(context).colorScheme.tertiary,
                        ),
                      if (task.isSkipped)
                        _taskBadge(
                          Icons.skip_next,
                          task.skippedBadge,
                          Colors.orange,
                        ),
                    ],
                  ),

                  if (task.description != null &&
                      task.description!.isNotEmpty) ...[
                    const SizedBox(height: 16),
                    Text(
                      task.description!,
                      style: Theme.of(context).textTheme.bodyLarge,
                    ),
                  ],

                  if (task.dueDate != null) ...[
                    const SizedBox(height: 16),
                    Row(
                      children: [
                        Icon(
                          Icons.calendar_today,
                          size: 16,
                          color: Theme.of(context).textTheme.bodySmall?.color,
                        ),
                        const SizedBox(width: 8),
                        Text(
                          'Due: ${DateFormat('EEE, d MMM yyyy').format(task.dueDate!)}',
                          style: Theme.of(context).textTheme.bodyMedium,
                        ),
                      ],
                    ),
                  ],

                  // Sub-tasks — interactive
                  if (localSubTasks.isNotEmpty) ...[
                    const SizedBox(height: 20),
                    Row(
                      children: [
                        Text(
                          'Sub-tasks',
                          style: Theme.of(context).textTheme.titleMedium
                              ?.copyWith(fontWeight: FontWeight.w700),
                        ),
                        const SizedBox(width: 8),
                        Text(
                          '${localSubTasks.where((s) => s.isCompleted).length}/${localSubTasks.length}',
                          style: Theme.of(context).textTheme.bodySmall,
                        ),
                      ],
                    ),
                    const SizedBox(height: 4),
                    ClipRRect(
                      borderRadius: BorderRadius.circular(4),
                      child: LinearProgressIndicator(
                        value: localSubTasks.isEmpty
                            ? 0
                            : localSubTasks.where((s) => s.isCompleted).length /
                                  localSubTasks.length,
                        minHeight: 4,
                        backgroundColor: Theme.of(
                          context,
                        ).colorScheme.surfaceContainerHighest,
                      ),
                    ),
                    const SizedBox(height: 8),
                    ...localSubTasks.map((s) {
                      final subColor = s.isCompleted
                          ? (isDark
                                ? LifeFlowPalette.darkSuccess
                                : LifeFlowPalette.lightSuccess)
                          : Theme.of(context).colorScheme.onSurface;
                      return InkWell(
                        borderRadius: BorderRadius.circular(8),
                        onTap: () {
                          HapticFeedback.lightImpact();
                          setSheet(() => s.isCompleted = !s.isCompleted);
                          ref
                              .read(tasksProvider.notifier)
                              .toggleSubTask(task.id, s.uid);
                          ref.read(dashboardProvider.notifier).loadDashboard();
                        },
                        child: Padding(
                          padding: const EdgeInsets.symmetric(vertical: 6),
                          child: Row(
                            children: [
                              Icon(
                                s.isCompleted
                                    ? Icons.check_circle_rounded
                                    : Icons.radio_button_unchecked,
                                size: 22,
                                color: subColor,
                              ),
                              const SizedBox(width: 10),
                              Expanded(
                                child: Text(
                                  s.title,
                                  style: Theme.of(context).textTheme.bodyMedium
                                      ?.copyWith(
                                        decoration: s.isCompleted
                                            ? TextDecoration.lineThrough
                                            : null,
                                        color: s.isCompleted
                                            ? Theme.of(
                                                context,
                                              ).textTheme.bodySmall?.color
                                            : null,
                                      ),
                                ),
                              ),
                            ],
                          ),
                        ),
                      );
                    }),
                  ],

                  const SizedBox(height: 24),
                  const Divider(height: 1),
                  const SizedBox(height: 16),

                  // Mark complete / incomplete
                  SizedBox(
                    width: double.infinity,
                    child: task.isCompleted
                        ? OutlinedButton.icon(
                            onPressed: () {
                              HapticFeedback.mediumImpact();
                              ref
                                  .read(tasksProvider.notifier)
                                  .toggleComplete(task.id);
                              ref
                                  .read(dashboardProvider.notifier)
                                  .loadDashboard();
                              Navigator.pop(context);
                            },
                            icon: const Icon(Icons.replay),
                            label: Text(
                              task.isReminderOnly
                                  ? 'Restore'
                                  : 'Mark Incomplete',
                            ),
                            style: OutlinedButton.styleFrom(
                              foregroundColor: isDark
                                  ? LifeFlowPalette.darkWarning
                                  : LifeFlowPalette.lightWarning,
                            ),
                          )
                        : FilledButton.icon(
                            onPressed: () {
                              HapticFeedback.mediumImpact();
                              ref
                                  .read(tasksProvider.notifier)
                                  .toggleComplete(task.id);
                              ref
                                  .read(dashboardProvider.notifier)
                                  .loadDashboard();
                              Navigator.pop(context);
                            },
                            icon: const Icon(Icons.check),
                            label: Text(
                              task.isReminderOnly
                                  ? 'Dismiss Reminder'
                                  : 'Mark Complete',
                            ),
                          ),
                  ),

                  // Skip — recurring only
                  if (!task.isCompleted && task.isRecurring) ...[
                    const SizedBox(height: 10),
                    SizedBox(
                      width: double.infinity,
                      child: OutlinedButton.icon(
                        onPressed: () {
                          HapticFeedback.mediumImpact();
                          ref.read(tasksProvider.notifier).skipTask(task.id);
                          ref.read(dashboardProvider.notifier).loadDashboard();
                          Navigator.pop(context);
                          ScaffoldMessenger.of(context).showSnackBar(
                            SnackBar(
                              content: Text('"${task.title}" skipped'),
                              duration: const Duration(seconds: 2),
                            ),
                          );
                        },
                        icon: const Icon(Icons.skip_next),
                        label: const Text('Skip This Occurrence'),
                        style: OutlinedButton.styleFrom(
                          foregroundColor: Colors.orange,
                          side: const BorderSide(color: Colors.orange),
                        ),
                      ),
                    ),
                  ],

                  // Edit
                  const SizedBox(height: 10),
                  SizedBox(
                    width: double.infinity,
                    child: OutlinedButton.icon(
                      onPressed: () async {
                        Navigator.pop(context);
                        final result = await Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (_) => AddEditTaskScreen(task: task),
                          ),
                        );
                        if (result == true && mounted) {
                          ref.read(tasksProvider.notifier).loadData();
                          ref.read(dashboardProvider.notifier).loadDashboard();
                        }
                      },
                      icon: const Icon(Icons.edit_outlined),
                      label: const Text('Edit Task'),
                    ),
                  ),
                  const SizedBox(height: 16),
                ],
              ),
            ),
          );
        },
      ),
    );
  }

  static IconData _taskTypeIcon(TaskType t) {
    switch (t) {
      case TaskType.personal:
        return Icons.person_outline;
      case TaskType.work:
        return Icons.work_outline;
      case TaskType.shopping:
        return Icons.shopping_cart_outlined;
      case TaskType.health:
        return Icons.favorite_outline;
      case TaskType.birthday:
        return Icons.cake_outlined;
      case TaskType.appointment:
        return Icons.event_outlined;
      case TaskType.financial:
        return Icons.account_balance_wallet_outlined;
      case TaskType.custom:
        return Icons.label_outline;
    }
  }

  static String _taskTypeName(TaskType t) {
    switch (t) {
      case TaskType.personal:
        return 'Personal';
      case TaskType.work:
        return 'Work';
      case TaskType.shopping:
        return 'Shopping';
      case TaskType.health:
        return 'Health';
      case TaskType.birthday:
        return 'Birthday';
      case TaskType.appointment:
        return 'Appointment';
      case TaskType.financial:
        return 'Financial';
      case TaskType.custom:
        return 'Custom';
    }
  }

  static IconData _taskPriorityIcon(TaskPriority p) {
    switch (p) {
      case TaskPriority.low:
        return Icons.keyboard_double_arrow_down;
      case TaskPriority.medium:
        return Icons.drag_handle;
      case TaskPriority.high:
        return Icons.keyboard_double_arrow_up;
      case TaskPriority.urgent:
        return Icons.warning_amber;
    }
  }

  static String _taskPriorityName(TaskPriority p) {
    switch (p) {
      case TaskPriority.low:
        return 'Low';
      case TaskPriority.medium:
        return 'Medium';
      case TaskPriority.high:
        return 'High';
      case TaskPriority.urgent:
        return 'Urgent';
    }
  }

  static Color _taskPriorityColor(TaskPriority p) {
    switch (p) {
      case TaskPriority.low:
        return Colors.blueGrey;
      case TaskPriority.medium:
        return Colors.orange;
      case TaskPriority.high:
        return Colors.deepOrange;
      case TaskPriority.urgent:
        return Colors.red;
    }
  }

  void _showDashboardMultiCurrencyDetails(
    DashboardState state,
    LifeFlowScreenColors colors,
  ) {
    final defaultCode = CurrencyService.instance.code;
    showCurrencyBreakdownSheet(
      context,
      month: state.selectedMonth ?? DateTime.now(),
      defaultCode: defaultCode,
      currencies: currencyMonths(
        income: state.totalIncomeByCurrency,
        expense: state.totalExpenseByCurrency,
        defaultCode: defaultCode,
      ),
    );
  }

  Widget _buildNetWorthWidget(BuildContext context) {
    final accountsState = ref.watch(accountsProvider);
    if (accountsState.accounts.isEmpty) return const SizedBox.shrink();

    // Same card as the top of the Accounts page; tapping opens it.
    return Semantics(
      button: true,
      label: 'Net worth. Opens your accounts.',
      child: GestureDetector(
        onTap: () {
          HapticFeedback.selectionClick();
          Navigator.push(
            context,
            MaterialPageRoute(builder: (_) => const AccountsScreen()),
          );
        },
        child: NetWorthCardFace(
          netWorth: accountsState.netWorthByCurrency,
          assets: accountsState.totalAssetsByCurrency,
          debt: accountsState.totalDebtByCurrency,
          accountCount: accountsState.accounts.length,
          showOpenArrow: true,
        ),
      ),
    );
  }
}

// Month Picker Dialog

/// Round tick button for a task row: an empty ring that fills with a
/// check mark (and pops) when done.
class _TaskCheck extends StatelessWidget {
  final bool checked;
  final Color color;
  final Color ring;
  final VoidCallback onTap;

  const _TaskCheck({
    required this.checked,
    required this.color,
    required this.ring,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Semantics(
      checked: checked,
      button: true,
      label: checked ? 'Mark not done' : 'Mark done',
      child: InkResponse(
        onTap: onTap,
        radius: 24,
        child: SizedBox(
          width: 40,
          height: 40,
          child: Center(
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 220),
              curve: Curves.easeOutBack,
              width: checked ? 26 : 24,
              height: checked ? 26 : 24,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: checked ? color : Colors.transparent,
                border: Border.all(
                  color: checked ? color : ring.withValues(alpha: 0.7),
                  width: 2,
                ),
              ),
              child: checked
                  ? const Icon(
                      Icons.check_rounded,
                      size: 16,
                      color: Colors.white,
                    )
                  : null,
            ),
          ),
        ),
      ),
    );
  }
}
