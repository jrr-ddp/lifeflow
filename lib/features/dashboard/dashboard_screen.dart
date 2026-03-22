import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lifeflow/app/theme/theme_provider.dart';
import 'package:lifeflow/app/theme/lifeflow_theme.dart';
import 'package:lifeflow/core/widgets/swipeable_widgets.dart';
import 'package:lifeflow/data/models/currency_model.dart';
import 'package:lifeflow/features/onboarding/quick_start_dialog.dart';
import 'package:lifeflow/features/onboarding/currency_onboarding_dialog.dart';
import 'package:lifeflow/features/settings/help_screen.dart';
import 'package:lifeflow/services/currency_service.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'dashboard_conroller.dart';
import '../money/add_transaction_screen.dart';
import '../bills/add_edit_bill_screen.dart';
import '../tasks/add_edit_task_screen.dart';
import '../services/add_edit_service_screen.dart';
import '../services/add_edit_asset_screen.dart';
import '../../data/repositories/service_repository.dart';
import '../../data/models/transaction.dart';
import '../../data/models/bill.dart';
import '../../data/models/task_item.dart';
import '../../data/models/service_record.dart';
import '../../data/repositories/auth_repository.dart';
import '../auth/login_screen.dart';
import '../../app/app.dart';
import '../settings/settings_screen.dart';
import '../../services/notifications/notification_service.dart';
import '../../core/widgets/enhanced_widgets.dart';
import '../../core/animations/app_animations.dart';
import '../../core/widgets/expandable_fab.dart';
import '../../features/money/widgets/monthly_comparison_bar_chart.dart';
import '../money/money_controller.dart';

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
      _checkFirstLaunch();
    });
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

        //  STEP 2: Then show quick start guide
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
    final colors = LifeFlowScreenTheme.dashboard(context);

    return Scaffold(
      backgroundColor: colors.body,
      appBar: AppBar(
        backgroundColor: colors.header,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        scrolledUnderElevation: 0,
        title: const Text('Dashboard'),
        actions: [
          IconButton(
            icon: Icon(
              ref.watch(themeProvider) == ThemeMode.dark
                  ? Icons.light_mode
                  : Icons.dark_mode,
            ),
            tooltip: 'Toggle theme',
            onPressed: () {
              HapticFeedback.lightImpact();
              ref.read(themeProvider.notifier).toggleTheme();
            },
          ),
          IconButton(
            icon: const Icon(Icons.settings),
            onPressed: () {
              HapticFeedback.lightImpact();
              Navigator.push(
                context,
                MaterialPageRoute(builder: (context) => const SettingsScreen()),
              );
            },
          ),
          IconButton(
            icon: const Icon(Icons.logout),
            color: LifeFlowPalette.darkError,
            onPressed: () {
              HapticFeedback.mediumImpact();
              _logout(context);
            },
          ),
        ],
      ),
      body: RefreshIndicator(
        onRefresh: () => ref.read(dashboardProvider.notifier).loadDashboard(),
        child: state.isLoading
            ? const Center(child: CircularProgressIndicator())
            : CustomScrollView(
                physics: const AlwaysScrollableScrollPhysics(),
                slivers: [
                  SliverToBoxAdapter(
                    child: Container(
                      color: colors.header,
                      child: Padding(
                        padding: const EdgeInsets.fromLTRB(16, 8, 16, 20),
                        child: _buildHelpCard(colors),
                      ),
                    ),
                  ),
                  SliverToBoxAdapter(
                    child: Container(
                      color: colors.body,
                      child: Padding(
                        padding: const EdgeInsets.fromLTRB(16, 20, 16, 24),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            _buildMonthHeader(),
                            const SizedBox(height: 16),

                            _buildSummaryCards(state, colors),
                            const SizedBox(height: 24),

                            _buildMonthlyComparisonSection(context, ref),
                            const SizedBox(height: 24),

                            _buildQuickActions(colors),
                            const SizedBox(height: 24),

                            _buildSectionHeader('Upcoming Bills (Next 7 Days)'),
                            const SizedBox(height: 8),
                            if (state.upcomingBills.isEmpty)
                              _buildEmptyCard(
                                colors,
                                Icons.receipt_long,
                                'No upcoming bills',
                                'Bills due in the next 7 days will appear here',
                              )
                            else
                              ...state.upcomingBills.map(
                                (bill) => _buildBillCard(bill, colors),
                              ),

                            const SizedBox(height: 24),

                            _buildSectionHeader('Today\'s Tasks'),
                            const SizedBox(height: 8),
                            if (state.todayTasks.isEmpty)
                              _buildEmptyCard(
                                colors,
                                Icons.check_circle_outline,
                                'No tasks for today',
                                'Tasks due today will appear here',
                              )
                            else
                              ...state.todayTasks.map(
                                (task) => _buildTaskCard(task, colors),
                              ),

                            const SizedBox(height: 24),

                            _buildSectionHeader(
                              'Service Reminders (Next 30 Days)',
                            ),
                            const SizedBox(height: 8),
                            if (state.upcomingServices.isEmpty)
                              _buildEmptyCard(
                                colors,
                                Icons.build_circle_outlined,
                                'No services due soon',
                                'Services due in the next 30 days will appear here',
                              )
                            else
                              ...state.upcomingServices.map(
                                (service) => _buildServiceCard(service, colors),
                              ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ],
              ),
      ),
      floatingActionButton: Padding(
        padding: const EdgeInsets.only(bottom: 8, right: 4),
        child: ExpandableFAB(
          items: [
            FABMenuItem(
              label: 'Add Income',
              icon: Icons.add_circle,
              color: Theme.of(context).brightness == Brightness.dark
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
              icon: Icons.remove_circle,
              color: Theme.of(context).brightness == Brightness.dark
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
              icon: Icons.receipt_long,
              color: Theme.of(context).brightness == Brightness.dark
                  ? LifeFlowPalette.darkWarning
                  : LifeFlowPalette.lightWarning,
              onTap: () async {
                final result = await Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (context) => const AddEditBillScreen(),
                  ),
                );
                if (result == true && mounted) {
                  ref.read(dashboardProvider.notifier).loadDashboard();
                }
              },
            ),
            FABMenuItem(
              label: 'Add Task',
              icon: Icons.task_alt,
              color: Theme.of(context).brightness == Brightness.dark
                  ? LifeFlowPalette.darkPrimary
                  : LifeFlowPalette.lightPrimary,
              onTap: () async {
                final result = await Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (context) => const AddEditTaskScreen(),
                  ),
                );
                if (result == true && mounted) {
                  ref.read(dashboardProvider.notifier).loadDashboard();
                }
              },
            ),
            FABMenuItem(
              label: 'Add Asset',
              icon: Icons.inventory_2_outlined,
              color: Theme.of(context).brightness == Brightness.dark
                  ? LifeFlowPalette.darkPrimary
                  : LifeFlowPalette.lightPrimary,
              onTap: () async {
                final result = await Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (context) => const AddEditAssetScreen(),
                  ),
                );
                if (result == true && mounted) {
                  ref.read(dashboardProvider.notifier).loadDashboard();
                }
              },
            ),
            FABMenuItem(
              label: 'Add Service',
              icon: Icons.build_circle_outlined,
              color: Theme.of(context).brightness == Brightness.dark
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
          ],
        ),
      ),
    );
  }

  Widget _buildHelpCard(LifeFlowScreenColors colors) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final primaryColor = isDark
        ? LifeFlowPalette.darkPrimary
        : LifeFlowPalette.lightPrimary;

    return Container(
      decoration: BoxDecoration(
        color: colors.card,
        borderRadius: BorderRadius.circular(LifeFlowTheme.radius),
        border: Border.all(color: Theme.of(context).dividerColor, width: 1),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(isDark ? 0.20 : 0.06),
            blurRadius: 20,
            offset: const Offset(0, 8),
          ),
        ],
      ),
      child: InkWell(
        onTap: () {
          HapticFeedback.lightImpact();
          Navigator.push(
            context,
            MaterialPageRoute(builder: (context) => const HelpScreen()),
          );
        },
        borderRadius: BorderRadius.circular(LifeFlowTheme.radius),
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Row(
            children: [
              Container(
                width: 52,
                height: 52,
                decoration: BoxDecoration(
                  color: primaryColor.withOpacity(isDark ? 0.18 : 0.15),
                  borderRadius: BorderRadius.circular(16),
                  boxShadow: [
                    BoxShadow(
                      color: primaryColor.withOpacity(0.25),
                      blurRadius: 12,
                      spreadRadius: -3,
                    ),
                  ],
                ),
                child: Icon(Icons.help_outline, color: primaryColor, size: 28),
              ),
              const SizedBox(width: 16),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Need Help?',
                      style: Theme.of(context).textTheme.titleMedium?.copyWith(
                        color: primaryColor,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      'Learn how to use LifeFlow effectively',
                      style: Theme.of(context).textTheme.bodyMedium,
                    ),
                  ],
                ),
              ),
              Container(
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(
                  color: primaryColor.withOpacity(0.08),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Icon(
                  Icons.arrow_forward_ios,
                  size: 16,
                  color: primaryColor,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildMonthHeader() {
    final state = ref.watch(dashboardProvider);
    final now = state.selectedMonth ?? DateTime.now();
    final monthYear = '${_getMonthName(now.month)} ${now.year}';

    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text(monthYear, style: Theme.of(context).textTheme.titleLarge),
        Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            IconButton(
              icon: const Icon(Icons.chevron_left),
              tooltip: 'Previous Month',
              padding: const EdgeInsets.all(12),
              constraints: const BoxConstraints(),
              onPressed: () {
                HapticFeedback.lightImpact();
                final previousMonth = DateTime(now.year, now.month - 1);
                ref.read(dashboardProvider.notifier).changeMonth(previousMonth);
                ref.read(moneyProvider.notifier).changeMonth(previousMonth);
              },
            ),
            const SizedBox(width: 4),
            IconButton(
              icon: const Icon(Icons.calendar_today),
              tooltip: 'Select Month',
              padding: const EdgeInsets.all(12),
              constraints: const BoxConstraints(),
              onPressed: () {
                HapticFeedback.lightImpact();
                _showMonthPicker(now);
              },
            ),
            const SizedBox(width: 4),
            IconButton(
              icon: const Icon(Icons.chevron_right),
              tooltip: 'Next Month',
              padding: const EdgeInsets.all(12),
              constraints: const BoxConstraints(),
              onPressed: () {
                HapticFeedback.lightImpact();
                final nextMonth = DateTime(now.year, now.month + 1);
                ref.read(dashboardProvider.notifier).changeMonth(nextMonth);
                ref.read(moneyProvider.notifier).changeMonth(nextMonth);
              },
            ),
          ],
        ),
      ],
    );
  }

  Future<void> _showMonthPicker(DateTime currentMonth) async {
    final selected = await showDialog<DateTime>(
      context: context,
      builder: (context) => _MonthPickerDialog(initialDate: currentMonth),
    );

    if (selected != null) {
      ref.read(dashboardProvider.notifier).changeMonth(selected);
      ref.read(moneyProvider.notifier).changeMonth(selected);
    }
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
            if (isPersonal)
              personalIncome += amount;
            else
              businessIncome += amount;
          } else if (t.type == TransactionType.expense) {
            totalExpense += amount;
            expByCode[code] = (expByCode[code] ?? 0) + amount; // ALL currencies
            if (isPersonal)
              personalExpense += amount;
            else
              businessExpense += amount;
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
          ),
        );
      }

      return monthlyData;
    } catch (e) {
      // print('❌ Error generating monthly comparison data: $e');
      rethrow;
    }
  }

  Widget _buildMonthlyComparisonSection(BuildContext context, WidgetRef ref) {
    final selectedMonth = ref.watch(moneyProvider).selectedMonth;
    final dashboardState = ref.watch(dashboardProvider);

    //  Get all currencies used
    final allCurrencies = {
      ...dashboardState.totalIncomeByCurrency.keys,
      ...dashboardState.totalExpenseByCurrency.keys,
    }.toList();

    // Sort: default first
    final defaultCurrency = CurrencyService.instance.code;
    allCurrencies.sort((a, b) {
      if (a == defaultCurrency) return -1;
      if (b == defaultCurrency) return 1;
      return a.compareTo(b);
    });

    final isDark = Theme.of(context).brightness == Brightness.dark;

    return FutureBuilder<List<MonthlyComparisonData>>(
      future: _getMonthlyComparisonData(ref),
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return Container(
            height: 400,
            margin: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: isDark ? const Color(0xFF182537) : Colors.white,
              borderRadius: BorderRadius.circular(16),
            ),
            child: const Center(child: CircularProgressIndicator()),
          );
        }

        if (snapshot.hasError) {
          return Container(
            height: 200,
            margin: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: isDark ? const Color(0xFF182537) : Colors.white,
              borderRadius: BorderRadius.circular(16),
            ),
            child: Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(Icons.error_outline, size: 48, color: Colors.red[300]),
                  const SizedBox(height: 12),
                  Text(
                    'Error loading data',
                    style: TextStyle(color: Colors.red[600]),
                  ),
                ],
              ),
            ),
          );
        }

        if (!snapshot.hasData || snapshot.data!.isEmpty) {
          return const SizedBox.shrink();
        }

        return Container(
          margin: const EdgeInsets.symmetric(horizontal: 16),
          decoration: BoxDecoration(
            color: isDark ? const Color(0xFF182537) : Colors.white,
            borderRadius: BorderRadius.circular(16),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withOpacity(0.05),
                blurRadius: 10,
                offset: const Offset(0, 4),
              ),
            ],
          ),
          child: EnhancedMonthlyComparisonChart(
            allData: snapshot.data!,
            selectedMonth: selectedMonth,
            availableCurrencies: snapshot.data!
                .expand(
                  (d) => [...d.incomeByCode.keys, ...d.expenseByCode.keys],
                )
                .toSet()
                .toList(),
            onBarTap: (monthData) {
              // print('Tapped: ${monthData.monthFull}');
            },
          ),
        );
      },
    );
  }

  // SUMMARY CARDS — updated to show SVG symbol for AED, text for all others
  Widget _buildSummaryCards(DashboardState state, LifeFlowScreenColors colors) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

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
        //  MAIN ROW - 3 cards with default currency (like before)
        Row(
          children: [
            Expanded(
              child: _buildSummaryCard(
                label: 'Income',
                amount: defaultIncome,
                currency: defaultCurrency,
                subtitle: 'This month',
                icon: Icons.arrow_downward,
                bgColor: LifeFlowFeatureColors.incomeCard(context),
                iconColor: isDark
                    ? LifeFlowPalette.darkSuccess
                    : LifeFlowPalette.lightSuccess,
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: _buildSummaryCard(
                label: 'Expense',
                amount: defaultExpense,
                currency: defaultCurrency,
                subtitle: 'This month',
                icon: Icons.arrow_upward,
                bgColor: LifeFlowFeatureColors.expenseCard(context),
                iconColor: isDark
                    ? LifeFlowPalette.darkDanger
                    : LifeFlowPalette.lightDanger,
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: _buildSummaryCard(
                label: 'Balance',
                amount: defaultBalance,
                currency: defaultCurrency,
                subtitle: 'Available',
                icon: Icons.account_balance_wallet,
                bgColor: LifeFlowFeatureColors.balanceCard(context),
                iconColor: isDark
                    ? LifeFlowPalette.darkPrimary
                    : LifeFlowPalette.lightPrimary,
              ),
            ),
          ],
        ),

        //  OTHER CURRENCIES BUTTON (if exists)
        if (otherCurrencies.isNotEmpty) ...[
          const SizedBox(height: 12),
          InkWell(
            onTap: () {
              HapticFeedback.lightImpact();
              _showDashboardMultiCurrencyDetails(state, colors);
            },
            borderRadius: BorderRadius.circular(LifeFlowTheme.radius),
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
              decoration: BoxDecoration(
                color: colors.card,
                borderRadius: BorderRadius.circular(LifeFlowTheme.radius),
                border: Border.all(
                  color: Theme.of(context).colorScheme.primary.withOpacity(0.3),
                  width: 1.5,
                ),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withOpacity(isDark ? 0.12 : 0.03),
                    blurRadius: 14,
                    offset: const Offset(0, 6),
                  ),
                ],
              ),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(
                    Icons.currency_exchange,
                    size: 20,
                    color: Theme.of(context).colorScheme.primary,
                  ),
                  const SizedBox(width: 12),
                  Text(
                    '+ ${otherCurrencies.length} more ${otherCurrencies.length == 1 ? "currency" : "currencies"}',
                    style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                      color: Theme.of(context).colorScheme.primary,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  const SizedBox(width: 8),
                  Icon(
                    Icons.arrow_forward_ios,
                    size: 14,
                    color: Theme.of(context).colorScheme.primary,
                  ),
                ],
              ),
            ),
          ),
        ],
      ],
    );
  }

  //NEW: Multi-currency card
  Widget _buildCurrencyCard(
    Currency currency,
    double amount,
    IconData icon,
    Color iconColor,
    LifeFlowScreenColors colors,
  ) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Container(
      margin: const EdgeInsets.only(bottom: 8),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: colors.card,
        borderRadius: BorderRadius.circular(LifeFlowTheme.radius),
        border: Border.all(
          color: iconColor.withOpacity(isDark ? 0.25 : 0.15),
          width: 1.5,
        ),
      ),
      child: Row(
        children: [
          Container(
            width: 40,
            height: 40,
            decoration: BoxDecoration(
              color: iconColor.withOpacity(isDark ? 0.20 : 0.18),
              borderRadius: BorderRadius.circular(14),
            ),
            child: Icon(icon, color: iconColor, size: 20),
          ),
          const SizedBox(width: 16),
          Expanded(
            child: Row(
              children: [
                if (currency.pngAsset != null)
                  Image.asset(
                    currency.pngAsset!,
                    width: 18,
                    height: 18,
                    color: iconColor,
                    colorBlendMode: BlendMode.srcIn,
                  )
                else
                  Text(
                    currency.symbol,
                    style: TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.bold,
                      color: iconColor,
                    ),
                  ),
                const SizedBox(width: 8),
                Text(
                  currency.code,
                  style: Theme.of(context).textTheme.bodySmall,
                ),
              ],
            ),
          ),
          Text(
            currency.format(amount, showSymbol: false),
            style: Theme.of(context).textTheme.titleLarge?.copyWith(
              color: iconColor,
              fontWeight: FontWeight.w700,
            ),
          ),
        ],
      ),
    );
  }

  //UPDATE: Single currency summary card
  Widget _buildSummaryCard({
    required String label,
    required double amount,
    required String currency,
    required String subtitle,
    required IconData icon,
    required Color bgColor,
    required Color iconColor,
  }) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final curr = Currencies.fromCode(currency);

    return AnimatedCard(
      child: Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: bgColor,
          borderRadius: BorderRadius.circular(LifeFlowTheme.radius),
          border: Border.all(
            color: iconColor.withOpacity(isDark ? 0.25 : 0.15),
            width: 1.5,
          ),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withOpacity(isDark ? 0.12 : 0.04),
              blurRadius: 16,
              offset: const Offset(0, 6),
            ),
          ],
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Container(
              width: 40,
              height: 40,
              decoration: BoxDecoration(
                color: iconColor.withOpacity(isDark ? 0.20 : 0.18),
                borderRadius: BorderRadius.circular(14),
              ),
              child: Icon(icon, color: iconColor, size: 20),
            ),
            const SizedBox(height: 12),
            Text(label, style: Theme.of(context).textTheme.bodySmall),
            const SizedBox(height: 4),
            Row(
              crossAxisAlignment: CrossAxisAlignment.center,
              children: [
                if (curr.pngAsset != null)
                  Image.asset(
                    curr.pngAsset!,
                    width: 18,
                    height: 18,
                    color: iconColor,
                    colorBlendMode: BlendMode.srcIn,
                  )
                else
                  Text(
                    curr.symbol,
                    style: Theme.of(context).textTheme.titleLarge?.copyWith(
                      color: iconColor,
                      fontWeight: FontWeight.w700,
                      fontSize: 18,
                    ),
                  ),
                const SizedBox(width: 4),
                Expanded(
                  child: FittedBox(
                    fit: BoxFit.scaleDown,
                    alignment: Alignment.centerLeft,
                    child: Text(
                      curr.format(amount, showSymbol: false),
                      style: Theme.of(context).textTheme.titleLarge?.copyWith(
                        color: iconColor,
                        fontWeight: FontWeight.w700,
                        fontSize: 20,
                      ),
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 2),
            Text(subtitle, style: Theme.of(context).textTheme.bodySmall),
          ],
        ),
      ),
    );
  }

  Widget _buildQuickActions(LifeFlowScreenColors colors) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text('Quick Actions', style: Theme.of(context).textTheme.titleLarge),
        const SizedBox(height: 12),
        Row(
          children: [
            Expanded(
              child: _buildQuickActionButton(
                colors,
                'Add Income',
                'Record earnings',
                Icons.add_circle_outline,
                isDark
                    ? LifeFlowPalette.darkSuccess
                    : LifeFlowPalette.lightSuccess,
                () async {
                  final result = await Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (context) => const AddTransactionScreen(
                        initialType: TransactionType.income,
                      ),
                    ),
                  );
                  if (result == true) {
                    ref.read(dashboardProvider.notifier).loadDashboard();
                  }
                },
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: _buildQuickActionButton(
                colors,
                'Add Expense',
                'Track spending',
                Icons.remove_circle_outline,
                isDark
                    ? LifeFlowPalette.darkDanger
                    : LifeFlowPalette.lightDanger,
                () async {
                  final result = await Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (context) => const AddTransactionScreen(
                        initialType: TransactionType.expense,
                      ),
                    ),
                  );
                  if (result == true) {
                    ref.read(dashboardProvider.notifier).loadDashboard();
                  }
                },
              ),
            ),
          ],
        ),
        const SizedBox(height: 12),
        Row(
          children: [
            Expanded(
              child: _buildQuickActionButton(
                colors,
                'Add Bill',
                'Schedule payment',
                Icons.receipt_long,
                isDark
                    ? LifeFlowPalette.darkWarning
                    : LifeFlowPalette.lightWarning,
                () async {
                  final result = await Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (context) => const AddEditBillScreen(),
                    ),
                  );
                  if (result == true) {
                    ref.read(dashboardProvider.notifier).loadDashboard();
                  }
                },
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: _buildQuickActionButton(
                colors,
                'Add Task',
                'Create reminder',
                Icons.check_circle_outline,
                isDark
                    ? LifeFlowPalette.darkPrimary
                    : LifeFlowPalette.lightPrimary,
                () async {
                  final result = await Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (context) => const AddEditTaskScreen(),
                    ),
                  );
                  if (result == true) {
                    ref.read(dashboardProvider.notifier).loadDashboard();
                  }
                },
              ),
            ),
          ],
        ),
        const SizedBox(height: 12),
        Row(
          children: [
            Expanded(
              child: _buildQuickActionButton(
                colors,
                'Add Asset',
                'Create an asset',
                Icons.inventory_2_outlined,
                isDark
                    ? LifeFlowPalette.darkPrimary
                    : LifeFlowPalette.lightPrimary,
                () async {
                  final result = await Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (context) => const AddEditAssetScreen(),
                    ),
                  );
                  if (result == true && mounted) {
                    ref.read(dashboardProvider.notifier).loadDashboard();
                  }
                },
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: _buildQuickActionButton(
                colors,
                'Add Service',
                'Schedule maintenance',
                Icons.build_circle_outlined,
                isDark
                    ? LifeFlowPalette.darkPurple
                    : LifeFlowPalette.lightPurple,
                () async {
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
            ),
          ],
        ),
      ],
    );
  }

  Widget _buildQuickActionButton(
    LifeFlowScreenColors colors,
    String label,
    String subtitle,
    IconData icon,
    Color accentColor,
    VoidCallback onTap,
  ) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return InkWell(
      onTap: () {
        HapticFeedback.lightImpact();
        onTap();
      },
      borderRadius: BorderRadius.circular(LifeFlowTheme.radius),
      child: AnimatedCard(
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 18),
          decoration: BoxDecoration(
            color: colors.card,
            borderRadius: BorderRadius.circular(LifeFlowTheme.radius),
            border: Border.all(color: Theme.of(context).dividerColor, width: 1),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withOpacity(isDark ? 0.16 : 0.04),
                blurRadius: 18,
                offset: const Offset(0, 8),
              ),
            ],
          ),
          child: Column(
            children: [
              Container(
                width: 48,
                height: 48,
                decoration: BoxDecoration(
                  color: accentColor.withOpacity(isDark ? 0.18 : 0.16),
                  borderRadius: BorderRadius.circular(16),
                  boxShadow: [
                    BoxShadow(
                      color: accentColor.withOpacity(0.2),
                      blurRadius: 8,
                      spreadRadius: -2,
                    ),
                  ],
                ),
                child: Icon(icon, color: accentColor, size: 22),
              ),
              const SizedBox(height: 12),
              Text(
                label,
                style: Theme.of(context).textTheme.labelLarge,
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 4),
              Text(
                subtitle,
                style: Theme.of(context).textTheme.bodySmall,
                textAlign: TextAlign.center,
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildSectionHeader(String title) {
    return Text(title, style: Theme.of(context).textTheme.titleLarge);
  }

  Widget _buildEmptyCard(
    LifeFlowScreenColors colors,
    IconData icon,
    String title,
    String subtitle,
  ) {
    return Container(
      margin: const EdgeInsets.only(bottom: 8),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: colors.card,
        borderRadius: BorderRadius.circular(LifeFlowTheme.radius),
        border: Border.all(color: Theme.of(context).dividerColor, width: 1),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(
              Theme.of(context).brightness == Brightness.dark ? 0.12 : 0.03,
            ),
            blurRadius: 14,
            offset: const Offset(0, 6),
          ),
        ],
      ),
      child: Row(
        children: [
          Container(
            width: 48,
            height: 48,
            decoration: BoxDecoration(
              color: Theme.of(context).colorScheme.secondary.withOpacity(0.1),
              borderRadius: BorderRadius.circular(16),
            ),
            child: Icon(icon, color: Theme.of(context).colorScheme.secondary),
          ),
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

  Widget _buildBillCard(Bill bill, LifeFlowScreenColors colors) {
    final daysUntil = bill.nextDueDate.difference(DateTime.now()).inDays;
    final isOverdue = daysUntil < 0;
    final isDark = Theme.of(context).brightness == Brightness.dark;

    final categoryColor = isOverdue
        ? (isDark ? LifeFlowPalette.darkDanger : LifeFlowPalette.lightDanger)
        : (isDark ? LifeFlowPalette.darkWarning : LifeFlowPalette.lightWarning);

    //Get currency from bill (not from global settings)
    final currency = Currencies.fromCode(bill.currency);

    return Container(
      margin: const EdgeInsets.only(bottom: 8),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: colors.card,
        borderRadius: BorderRadius.circular(LifeFlowTheme.radius),
        border: Border.all(color: Theme.of(context).dividerColor, width: 1),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(
              Theme.of(context).brightness == Brightness.dark ? 0.12 : 0.03,
            ),
            blurRadius: 14,
            offset: const Offset(0, 6),
          ),
        ],
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(LifeFlowTheme.radius),
        child: Row(
          children: [
            Container(width: 4, height: 96, color: categoryColor),
            Expanded(
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Row(
                  children: [
                    Container(
                      width: 48,
                      height: 48,
                      decoration: BoxDecoration(
                        color: categoryColor.withOpacity(0.15),
                        borderRadius: BorderRadius.circular(16),
                      ),
                      child: Icon(Icons.receipt, color: categoryColor),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            bill.name,
                            style: Theme.of(context).textTheme.labelLarge,
                          ),
                          const SizedBox(height: 4),
                          Text(
                            'Due: ${bill.nextDueDate.day}/${bill.nextDueDate.month}',
                            style: Theme.of(context).textTheme.bodySmall
                                ?.copyWith(color: categoryColor),
                          ),
                        ],
                      ),
                    ),
                    //FIXED: Display with bill's currency
                    Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        if (currency.pngAsset != null)
                          Image.asset(
                            currency.pngAsset!,
                            width: 14,
                            height: 14,
                            color: categoryColor,
                            colorBlendMode: BlendMode.srcIn,
                          )
                        else
                          Text(
                            currency.symbol,
                            style: TextStyle(
                              fontSize: 14,
                              fontWeight: FontWeight.bold,
                              color: categoryColor,
                            ),
                          ),
                        const SizedBox(width: 4),
                        Text(
                          currency.format(bill.amount, showSymbol: false),
                          style: Theme.of(context).textTheme.labelLarge
                              ?.copyWith(
                                color: isOverdue ? categoryColor : null,
                              ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildTaskCard(TaskItem task, LifeFlowScreenColors colors) {
    return Container(
      margin: const EdgeInsets.only(bottom: 8),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: colors.card,
        borderRadius: BorderRadius.circular(LifeFlowTheme.radius),
        border: Border.all(color: Theme.of(context).dividerColor, width: 1),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(
              Theme.of(context).brightness == Brightness.dark ? 0.12 : 0.03,
            ),
            blurRadius: 14,
            offset: const Offset(0, 6),
          ),
        ],
      ),
      child: Row(
        children: [
          Checkbox(
            value: task.isCompleted,
            onChanged: (_) {
              HapticFeedback.mediumImpact();
            },
          ),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(task.title, style: Theme.of(context).textTheme.labelLarge),
                if (task.description != null) ...[
                  const SizedBox(height: 4),
                  Text(
                    task.description!,
                    style: Theme.of(context).textTheme.bodySmall,
                  ),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildServiceCard(ServiceRecord service, LifeFlowScreenColors colors) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final purpleColor = isDark
        ? LifeFlowPalette.darkPurple
        : LifeFlowPalette.lightPurple;

    final state = ref.watch(dashboardProvider);
    final assetName = state.assetNames[service.assetId] ?? 'Unknown Asset';

    if (service.nextDueDate == null) {
      return Container(
        margin: const EdgeInsets.only(bottom: 12),
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: colors.card,
          borderRadius: BorderRadius.circular(18),
          border: Border.all(color: Theme.of(context).dividerColor, width: 1),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withOpacity(isDark ? 0.12 : 0.03),
              blurRadius: 14,
              offset: const Offset(0, 6),
            ),
          ],
        ),
        child: Row(
          children: [
            Container(
              width: 48,
              height: 48,
              decoration: BoxDecoration(
                color: purpleColor.withOpacity(0.15),
                borderRadius: BorderRadius.circular(16),
              ),
              child: Icon(Icons.build_outlined, color: purpleColor, size: 22),
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    '$assetName - ${service.serviceType}',
                    style: Theme.of(context).textTheme.labelLarge,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                  const SizedBox(height: 4),
                  Text(
                    'One-time service - Completed',
                    style: Theme.of(context).textTheme.bodySmall,
                  ),
                ],
              ),
            ),
          ],
        ),
      );
    }

    final daysUntil = service.nextDueDate!.difference(DateTime.now()).inDays;
    final dueText = daysUntil < 0
        ? 'Overdue by ${daysUntil.abs()} day${daysUntil.abs() == 1 ? '' : 's'}'
        : daysUntil == 0
        ? 'Due today'
        : 'Due in $daysUntil day${daysUntil == 1 ? '' : 's'}';

    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: colors.card,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: Theme.of(context).dividerColor, width: 1),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(isDark ? 0.12 : 0.03),
            blurRadius: 14,
            offset: const Offset(0, 6),
          ),
        ],
      ),
      child: Row(
        children: [
          Container(
            width: 48,
            height: 48,
            decoration: BoxDecoration(
              color: purpleColor.withOpacity(0.15),
              borderRadius: BorderRadius.circular(16),
            ),
            child: Icon(Icons.build_outlined, color: purpleColor, size: 22),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  '$assetName - ${service.serviceType}',
                  style: Theme.of(context).textTheme.labelLarge,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
                const SizedBox(height: 4),
                Text(
                  dueText,
                  style: Theme.of(
                    context,
                  ).textTheme.bodySmall?.copyWith(color: purpleColor),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildServiceCardUI(
    LifeFlowScreenColors colors,
    Color purpleColor,
    String title,
    String subtitle,
    Color? subtitleColor,
  ) {
    return Container(
      margin: const EdgeInsets.only(bottom: 8),
      decoration: BoxDecoration(
        color: colors.card,
        borderRadius: BorderRadius.circular(LifeFlowTheme.radius),
        border: Border.all(color: Theme.of(context).dividerColor, width: 1),
        boxShadow: [
          // BoxShadow(
          //   color: Colors.black.withOpacity(
          //     Theme.of(context).brightness == Brightness.dark ? 0.12 : 0.03,
          //   ),
          //   blurRadius: 14,
          //   offset: const Offset(0, 6),
          // ),
        ],
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(LifeFlowTheme.radius),
        child: Row(
          children: [
            Container(width: 4, height: 96, color: purpleColor),
            Expanded(
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Row(
                  children: [
                    Container(
                      width: 48,
                      height: 48,
                      decoration: BoxDecoration(
                        color: purpleColor.withOpacity(0.15),
                        borderRadius: BorderRadius.circular(16),
                      ),
                      child: Icon(Icons.build, color: purpleColor),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            title,
                            style: Theme.of(context).textTheme.labelLarge,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                          const SizedBox(height: 4),
                          Text(
                            subtitle,
                            style: Theme.of(context).textTheme.bodySmall
                                ?.copyWith(color: subtitleColor),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  String _getMonthName(int month) {
    const months = [
      'January',
      'February',
      'March',
      'April',
      'May',
      'June',
      'July',
      'August',
      'September',
      'October',
      'November',
      'December',
    ];
    return months[month - 1];
  }

  void _showDashboardMultiCurrencyDetails(
    DashboardState state,
    LifeFlowScreenColors colors,
  ) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (context) => Container(
        constraints: BoxConstraints(
          maxHeight: MediaQuery.of(context).size.height * 0.75,
        ),
        decoration: BoxDecoration(
          color: colors.card,
          borderRadius: const BorderRadius.vertical(top: Radius.circular(20)),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            // Handle bar
            Container(
              margin: const EdgeInsets.only(top: 12),
              width: 40,
              height: 4,
              decoration: BoxDecoration(
                color: Theme.of(context).dividerColor,
                borderRadius: BorderRadius.circular(2),
              ),
            ),

            // Header
            Padding(
              padding: const EdgeInsets.all(20),
              child: Row(
                children: [
                  Icon(
                    Icons.currency_exchange,
                    color: Theme.of(context).colorScheme.primary,
                  ),
                  const SizedBox(width: 12),
                  Text(
                    'All Currencies',
                    style: Theme.of(context).textTheme.titleLarge?.copyWith(
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const Spacer(),
                  IconButton(
                    icon: const Icon(Icons.close),
                    onPressed: () => Navigator.pop(context),
                  ),
                ],
              ),
            ),

            const Divider(height: 1),

            //  SCROLLABLE CONTENT WITH 4 SECTIONS
            Flexible(
              child: SingleChildScrollView(
                padding: const EdgeInsets.all(20),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    //  SECTION 1: Income
                    if (state.totalIncomeByCurrency.isNotEmpty) ...[
                      _buildDashboardSectionHeader(
                        'Income',
                        Icons.arrow_downward,
                        isDark
                            ? LifeFlowPalette.darkSuccess
                            : LifeFlowPalette.lightSuccess,
                      ),
                      const SizedBox(height: 12),
                      ...state.totalIncomeByCurrency.entries.map((entry) {
                        final currency = Currencies.fromCode(entry.key);
                        return _buildDashboardCurrencyRow(
                          currency,
                          entry.value,
                          isDark
                              ? LifeFlowPalette.darkSuccess
                              : LifeFlowPalette.lightSuccess,
                          colors,
                        );
                      }),
                      const SizedBox(height: 24),
                    ],

                    //  SECTION 2: Expense
                    if (state.totalExpenseByCurrency.isNotEmpty) ...[
                      _buildDashboardSectionHeader(
                        'Expense',
                        Icons.arrow_upward,
                        isDark
                            ? LifeFlowPalette.darkDanger
                            : LifeFlowPalette.lightDanger,
                      ),
                      const SizedBox(height: 12),
                      ...state.totalExpenseByCurrency.entries.map((entry) {
                        final currency = Currencies.fromCode(entry.key);
                        return _buildDashboardCurrencyRow(
                          currency,
                          entry.value,
                          isDark
                              ? LifeFlowPalette.darkDanger
                              : LifeFlowPalette.lightDanger,
                          colors,
                        );
                      }),
                      const SizedBox(height: 24),
                    ],

                    //  SECTION 3: Balance (Only currencies with income)
                    if (state.balanceByCurrency.isNotEmpty) ...[
                      _buildDashboardSectionHeader(
                        'Balance (Net Position)',
                        Icons.account_balance_wallet,
                        isDark
                            ? LifeFlowPalette.darkPrimary
                            : LifeFlowPalette.lightPrimary,
                      ),
                      const SizedBox(height: 12),
                      ...state.balanceByCurrency.entries.map((entry) {
                        final currency = Currencies.fromCode(entry.key);
                        final isPositive = entry.value >= 0;
                        return _buildDashboardCurrencyRow(
                          currency,
                          entry.value,
                          isPositive
                              ? (isDark
                                    ? LifeFlowPalette.darkSuccess
                                    : LifeFlowPalette.lightSuccess)
                              : (isDark
                                    ? LifeFlowPalette.darkDanger
                                    : LifeFlowPalette.lightDanger),
                          colors,
                        );
                      }),
                      const SizedBox(height: 24),
                    ],

                    //  SECTION 4: Total Spent (Expense-only currencies)
                    if (state.expenseOnlyCurrencies.isNotEmpty) ...[
                      _buildDashboardSectionHeader(
                        'Total Spent (No Income)',
                        Icons.money_off,
                        isDark
                            ? LifeFlowPalette.darkWarning
                            : LifeFlowPalette.lightWarning,
                      ),
                      const SizedBox(height: 8),
                      Container(
                        padding: const EdgeInsets.all(12),
                        decoration: BoxDecoration(
                          color:
                              (isDark
                                      ? LifeFlowPalette.darkWarning
                                      : LifeFlowPalette.lightWarning)
                                  .withOpacity(0.1),
                          borderRadius: BorderRadius.circular(8),
                          border: Border.all(
                            color:
                                (isDark
                                        ? LifeFlowPalette.darkWarning
                                        : LifeFlowPalette.lightWarning)
                                    .withOpacity(0.3),
                          ),
                        ),
                        child: Row(
                          children: [
                            Icon(
                              Icons.info_outline,
                              size: 16,
                              color: isDark
                                  ? LifeFlowPalette.darkWarning
                                  : LifeFlowPalette.lightWarning,
                            ),
                            const SizedBox(width: 8),
                            Expanded(
                              child: Text(
                                'These currencies have expenses but no income',
                                style: Theme.of(context).textTheme.bodySmall
                                    ?.copyWith(
                                      color: isDark
                                          ? LifeFlowPalette.darkWarning
                                          : LifeFlowPalette.lightWarning,
                                    ),
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 12),
                      ...state.expenseOnlyCurrencies.entries.map((entry) {
                        final currency = Currencies.fromCode(entry.key);
                        return _buildDashboardCurrencyRow(
                          currency,
                          entry.value,
                          isDark
                              ? LifeFlowPalette.darkWarning
                              : LifeFlowPalette.lightWarning,
                          colors,
                        );
                      }),
                    ],
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildDashboardSectionHeader(
    String title,
    IconData icon,
    Color color,
  ) {
    return Row(
      children: [
        Container(
          padding: const EdgeInsets.all(8),
          decoration: BoxDecoration(
            color: color.withOpacity(0.15),
            borderRadius: BorderRadius.circular(8),
          ),
          child: Icon(icon, size: 20, color: color),
        ),
        const SizedBox(width: 12),
        Text(
          title,
          style: Theme.of(
            context,
          ).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.bold),
        ),
      ],
    );
  }

  Widget _buildDashboardCurrencyRow(
    Currency currency,
    double amount,
    Color color,
    LifeFlowScreenColors colors,
  ) {
    return Container(
      margin: const EdgeInsets.only(bottom: 8),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: colors.elevatedCard,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: color.withOpacity(0.2), width: 1),
      ),
      child: Row(
        children: [
          // Currency icon/symbol
          Container(
            width: 40,
            height: 40,
            decoration: BoxDecoration(
              color: color.withOpacity(0.15),
              borderRadius: BorderRadius.circular(10),
            ),
            child: Center(
              child: currency.pngAsset != null
                  ? Image.asset(
                      currency.pngAsset!,
                      width: 20,
                      height: 20,
                      color: color,
                      colorBlendMode: BlendMode.srcIn,
                    )
                  : Text(
                      currency.symbol,
                      style: TextStyle(
                        fontSize: 20,
                        fontWeight: FontWeight.bold,
                        color: color,
                      ),
                    ),
            ),
          ),
          const SizedBox(width: 16),

          // Currency name and code
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  currency.name,
                  style: Theme.of(
                    context,
                  ).textTheme.bodyMedium?.copyWith(fontWeight: FontWeight.w600),
                ),
                const SizedBox(height: 2),
                Text(
                  currency.code,
                  style: Theme.of(context).textTheme.bodySmall,
                ),
              ],
            ),
          ),

          // Amount
          Text(
            currency.format(amount, showSymbol: false),
            style: Theme.of(context).textTheme.titleLarge?.copyWith(
              fontWeight: FontWeight.w700,
              color: color,
            ),
          ),
        ],
      ),
    );
  }
}

// Month Picker Dialog

class _MonthPickerDialog extends StatefulWidget {
  final DateTime initialDate;

  const _MonthPickerDialog({required this.initialDate});

  @override
  State<_MonthPickerDialog> createState() => _MonthPickerDialogState();
}

class _MonthPickerDialogState extends State<_MonthPickerDialog> {
  late int selectedYear;
  late int selectedMonth;

  @override
  void initState() {
    super.initState();
    selectedYear = widget.initialDate.year;
    selectedMonth = widget.initialDate.month;
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: const Text('Select Month'),
      content: SizedBox(
        width: 300,
        height: 300,
        child: Column(
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                IconButton(
                  icon: const Icon(Icons.chevron_left),
                  onPressed: () {
                    HapticFeedback.lightImpact();
                    setState(() => selectedYear--);
                  },
                ),
                Text(
                  selectedYear.toString(),
                  style: const TextStyle(
                    fontSize: 20,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                IconButton(
                  icon: const Icon(Icons.chevron_right),
                  onPressed: () {
                    HapticFeedback.lightImpact();
                    setState(() => selectedYear++);
                  },
                ),
              ],
            ),
            const Divider(),
            Expanded(
              child: GridView.builder(
                gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                  crossAxisCount: 3,
                  childAspectRatio: 2,
                  crossAxisSpacing: 8,
                  mainAxisSpacing: 8,
                ),
                itemCount: 12,
                itemBuilder: (context, index) {
                  final month = index + 1;
                  final isSelected = month == selectedMonth;

                  return InkWell(
                    onTap: () {
                      HapticFeedback.lightImpact();
                      setState(() => selectedMonth = month);
                    },
                    child: Container(
                      decoration: BoxDecoration(
                        color: isSelected
                            ? Theme.of(
                                context,
                              ).colorScheme.primary.withOpacity(0.1)
                            : null,
                        borderRadius: BorderRadius.circular(8),
                        border: Border.all(
                          color: isSelected
                              ? Theme.of(context).colorScheme.primary
                              : Colors.grey.shade300,
                          width: 1,
                        ),
                        boxShadow: [
                          BoxShadow(
                            color: Colors.black.withOpacity(
                              Theme.of(context).brightness == Brightness.dark
                                  ? 0.12
                                  : 0.03,
                            ),
                            blurRadius: 14,
                            offset: const Offset(0, 6),
                          ),
                        ],
                      ),
                      alignment: Alignment.center,
                      child: Text(
                        _getMonthShortName(month),
                        style: TextStyle(
                          fontWeight: isSelected
                              ? FontWeight.bold
                              : FontWeight.normal,
                          color: isSelected
                              ? Colors.white
                              : Theme.of(context).textTheme.bodyMedium?.color,
                        ),
                      ),
                    ),
                  );
                },
              ),
            ),
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: const Text('Cancel'),
        ),
        FilledButton(
          onPressed: () {
            HapticFeedback.mediumImpact();
            Navigator.pop(context, DateTime(selectedYear, selectedMonth));
          },
          child: const Text('Select'),
        ),
      ],
    );
  }

  String _getMonthShortName(int month) {
    const months = [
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
    return months[month - 1];
  }
}
