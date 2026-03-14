import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lifeflow/app/theme/theme_provider.dart';
import 'package:lifeflow/app/theme/lifeflow_theme.dart';
import 'package:lifeflow/core/widgets/swipeable_widgets.dart';
import 'package:lifeflow/features/onboarding/quick_start_dialog.dart';
import 'package:lifeflow/features/settings/help_screen.dart';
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
import 'package:flutter/services.dart';

class DashboardScreen extends ConsumerStatefulWidget {
  const DashboardScreen({super.key});

  @override
  ConsumerState<DashboardScreen> createState() => _DashboardScreenState();
}

class _DashboardScreenState extends ConsumerState<DashboardScreen> {
  @override
  void initState() {
    super.initState();
    // Load dashboard data on init
    Future.microtask(() {
      ref.read(dashboardProvider.notifier).loadDashboard();
      //First Launch Tutorial dialog
      _checkFirstLaunch();
    });
  }

  Future<void> _checkFirstLaunch() async {
    final prefs = await SharedPreferences.getInstance();
    final isFirstLaunch = prefs.getBool('first_launch') ?? true;
    // final colors = LifeFlowScreenTheme.dashboard(context);

    if (isFirstLaunch && mounted) {
      // Show after a short delay
      Future.delayed(const Duration(milliseconds: 800), () {
        if (mounted) {
          QuickStartDialog.show(context);
          prefs.setBool('first_launch', false);
        }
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
    final colors = LifeFlowScreenTheme.dashboard(context); // ← ADD THIS

    return Scaffold(
      backgroundColor: colors.body, // ← CHANGED (was default)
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
                        // padding: const EdgeInsets.fromLTRB(16, 20, 16, 120),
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
                  : LifeFlowPalette.lightSuccess, // ← MUTED COLOR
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
                  : LifeFlowPalette.lightDanger, // ← MUTED COLOR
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
                  : LifeFlowPalette.lightWarning, // ← MUTED COLOR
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
                  : LifeFlowPalette.lightPrimary, // ← MUTED COLOR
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

  // Help Card Widget - UPDATED FOR NEW THEME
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
        // ✨ ENHANCED: Better shadow for more depth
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
              // Icon with enhanced design
              Container(
                width: 52, // ✨ ENHANCED: Slightly larger (was 48)
                height: 52,
                decoration: BoxDecoration(
                  // ✨ ENHANCED: Increased opacity
                  color: primaryColor.withOpacity(isDark ? 0.18 : 0.15),
                  borderRadius: BorderRadius.circular(16),
                  // ✨ NEW: Add subtle glow effect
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

              // Text
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Need Help?',
                      style: Theme.of(context).textTheme.titleMedium?.copyWith(
                        color: primaryColor,
                        fontWeight: FontWeight.w700, // ✨ ENHANCED: Bolder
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

              // Arrow with subtle animation hint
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

  //ADD THIS METHOD to generate data for the chart
  Future<List<MonthlyComparisonData>> _getMonthlyComparisonData(
    WidgetRef ref,
  ) async {
    try {
      final state = ref.read(moneyProvider);
      final allTransactions = state.transactions;

      print(
        '📊 Generating monthly comparison data from ${allTransactions.length} transactions',
      );

      // Get all unique months from transactions
      final monthsSet =
          allTransactions
              .map((t) => DateTime(t.date.year, t.date.month, 1))
              .toSet()
              .toList()
            ..sort();

      // Ensure we have at least 12 months of data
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

      // Calculate data for each month
      List<MonthlyComparisonData> monthlyData = [];

      for (var month in monthsSet) {
        final nextMonth = DateTime(month.year, month.month + 1, 1);

        // Filter transactions for this month
        final monthTransactions = allTransactions.where((transaction) {
          return !transaction.date.isBefore(month) &&
              transaction.date.isBefore(nextMonth);
        }).toList();

        //  Calculate totals using the CORRECT field (isPersonal)
        double totalIncome = 0;
        double totalExpense = 0;
        double personalIncome = 0;
        double personalExpense = 0;
        double businessIncome = 0;
        double businessExpense = 0;

        for (var transaction in monthTransactions) {
          final amount = transaction.amount;

          //  CORRECT: Use isPersonal boolean field
          // final isPersonal = transaction.isPersonal;
          final isPersonal = transaction.scope == TransactionScope.personal;

          if (transaction.type == TransactionType.income) {
            totalIncome += amount;
            if (isPersonal) {
              personalIncome += amount;
            } else {
              businessIncome += amount;
            }
          } else if (transaction.type == TransactionType.expense) {
            totalExpense += amount;
            if (isPersonal) {
              personalExpense += amount;
            } else {
              businessExpense += amount;
            }
          }
        }

        // Debug output
        if (monthTransactions.isNotEmpty) {
          print(
            '${month.month}/${month.year}: ${monthTransactions.length} transactions',
          );
          print('  Total: Income=$totalIncome, Expense=$totalExpense');
          print('  Personal: Income=$personalIncome, Expense=$personalExpense');
          print('  Business: Income=$businessIncome, Expense=$businessExpense');
        }

        monthlyData.add(
          MonthlyComparisonData(
            month: month,
            income: totalIncome,
            expense: totalExpense,
            personalIncome: personalIncome,
            personalExpense: personalExpense,
            businessIncome: businessIncome,
            businessExpense: businessExpense,
          ),
        );
      }

      print(
        ' Generated ${monthlyData.length} months of data with scope filtering',
      );

      // Print summary
      final totalPersonalExpense = monthlyData.fold(
        0.0,
        (sum, d) => sum + d.personalExpense,
      );
      final totalBusinessExpense = monthlyData.fold(
        0.0,
        (sum, d) => sum + d.businessExpense,
      );
      print(
        '📊 Summary: Personal Expense=$totalPersonalExpense, Business Expense=$totalBusinessExpense',
      );

      return monthlyData;
    } catch (e) {
      print('❌ Error generating monthly comparison data: $e');
      print('Stack trace: ${StackTrace.current}');
      rethrow;
    }
  }

  //  ADD THIS WIDGET to your dashboard build method
  // Place it after your summary cards and before upcoming bills
  Widget _buildMonthlyComparisonSection(BuildContext context, WidgetRef ref) {
    final selectedMonth = ref.watch(moneyProvider).selectedMonth;

    return FutureBuilder<List<MonthlyComparisonData>>(
      future: _getMonthlyComparisonData(ref),
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return Container(
            height: 400,
            margin: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: Theme.of(context).brightness == Brightness.dark
                  ? const Color(0xFF182537)
                  : Colors.white,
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
              color: Theme.of(context).brightness == Brightness.dark
                  ? const Color(0xFF182537)
                  : Colors.white,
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
                  const SizedBox(height: 8),
                  Padding(
                    padding: const EdgeInsets.all(16),
                    child: Text(
                      snapshot.error.toString(),
                      style: const TextStyle(fontSize: 10, color: Colors.grey),
                      textAlign: TextAlign.center,
                    ),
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
          margin: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: Theme.of(context).brightness == Brightness.dark
                ? const Color(0xFF182537)
                : Colors.white,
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
            onBarTap: (monthData) {
              print('Tapped: ${monthData.monthFull}');
            },
          ),
        );
      },
    );
  }

  // UPDATED: Professional summary cards with muted colors
  Widget _buildSummaryCards(DashboardState state, LifeFlowScreenColors colors) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Row(
      children: [
        Expanded(
          child: _buildSummaryCard(
            'Income',
            'AED ${state.totalIncome.toStringAsFixed(0)}',
            'This month',
            Icons.arrow_downward,
            LifeFlowFeatureColors.incomeCard(context),
            isDark ? LifeFlowPalette.darkSuccess : LifeFlowPalette.lightSuccess,
          ),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: _buildSummaryCard(
            'Expense',
            'AED ${state.totalExpense.toStringAsFixed(0)}',
            'This month',
            Icons.arrow_upward,
            LifeFlowFeatureColors.expenseCard(context),
            isDark ? LifeFlowPalette.darkDanger : LifeFlowPalette.lightDanger,
          ),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: _buildSummaryCard(
            'Balance',
            'AED ${state.balance.toStringAsFixed(0)}',
            'Available',
            Icons.account_balance_wallet,
            LifeFlowFeatureColors.balanceCard(context),
            isDark ? LifeFlowPalette.darkPrimary : LifeFlowPalette.lightPrimary,
          ),
        ),
      ],
    );
  }

  // NEW: Professional summary card builder
  Widget _buildSummaryCard(
    String label,
    String value,
    String subtitle,
    IconData icon,
    Color bgColor,
    Color iconColor,
  ) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return AnimatedCard(
      child: Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: bgColor,
          borderRadius: BorderRadius.circular(LifeFlowTheme.radius),
          // ✨ ENHANCED: Add subtle border for better definition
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
            // Icon with enhanced background
            Container(
              width: 40,
              height: 40,
              decoration: BoxDecoration(
                // ✨ ENHANCED: Increased opacity from 0.15 to 0.20 for better contrast
                color: iconColor.withOpacity(isDark ? 0.20 : 0.18),
                borderRadius: BorderRadius.circular(14),
              ),
              child: Icon(icon, color: iconColor, size: 20),
            ),
            const SizedBox(height: 12),

            // Label
            Text(label, style: Theme.of(context).textTheme.bodySmall),
            const SizedBox(height: 4),

            // Value - slightly larger and bolder
            Text(
              value,
              style: Theme.of(context).textTheme.titleLarge?.copyWith(
                color: iconColor,
                fontWeight: FontWeight.w700,
                fontSize: 19, // ✨ ENHANCED: Slightly larger (was 18)
                letterSpacing: -0.5, // ✨ ENHANCED: Tighter spacing for numbers
              ),
            ),
            const SizedBox(height: 2),

            // Subtitle
            Text(subtitle, style: Theme.of(context).textTheme.bodySmall),
          ],
        ),
      ),
    );
  }

  // UPDATED: Professional quick actions
  Widget _buildQuickActions(LifeFlowScreenColors colors) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text('Quick Actions', style: Theme.of(context).textTheme.titleLarge),
        const SizedBox(height: 12),

        // Row 1: Income & Expense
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

        // Row 2: Bill & Task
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

        // Row 3: Asset & Service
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

  // NEW: Professional quick action button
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
              // ✨ ENHANCED: Better icon background visibility
              Container(
                width: 48, // ✨ ENHANCED: Slightly larger (was 42)
                height: 48,
                decoration: BoxDecoration(
                  // ✨ ENHANCED: Increased opacity from 0.14 to 0.18
                  color: accentColor.withOpacity(isDark ? 0.18 : 0.16),
                  borderRadius: BorderRadius.circular(16),
                  // ✨ NEW: Add subtle inner glow
                  boxShadow: [
                    BoxShadow(
                      color: accentColor.withOpacity(0.2),
                      blurRadius: 8,
                      spreadRadius: -2,
                    ),
                  ],
                ),
                child: Icon(
                  icon,
                  color: accentColor,
                  size: 22,
                ), // ✨ ENHANCED: Slightly larger icon
              ),
              const SizedBox(height: 12),

              // Label
              Text(
                label,
                style: Theme.of(context).textTheme.labelLarge,
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 4),

              // Subtitle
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

  // NEW: Empty state card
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

  // UPDATED: Professional bill card
  Widget _buildBillCard(Bill bill, LifeFlowScreenColors colors) {
    final daysUntil = bill.nextDueDate.difference(DateTime.now()).inDays;
    final isOverdue = daysUntil < 0;
    final isDark = Theme.of(context).brightness == Brightness.dark;

    final categoryColor = isOverdue
        ? (isDark ? LifeFlowPalette.darkDanger : LifeFlowPalette.lightDanger)
        : (isDark ? LifeFlowPalette.darkWarning : LifeFlowPalette.lightWarning);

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
                    Text(
                      '${bill.currency} ${bill.amount.toStringAsFixed(0)}',
                      style: Theme.of(context).textTheme.labelLarge?.copyWith(
                        color: isOverdue ? categoryColor : null,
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

  // UPDATED: Professional task card
  Widget _buildTaskCard(TaskItem task, LifeFlowScreenColors colors) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final primaryColor = isDark
        ? LifeFlowPalette.darkPrimary
        : LifeFlowPalette.lightPrimary;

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

    // ✅ Get asset name from preloaded map
    final state = ref.watch(dashboardProvider);
    final assetName = state.assetNames[service.assetId] ?? 'Unknown Asset';

    // One-time service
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
            // Icon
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

            // Content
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

    // Recurring service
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
          // Icon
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

          // Content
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

  // ✅ NEW: Extracted UI builder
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
}

// Month Picker Dialog (unchanged - already professional)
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
        height: 400,
        child: Column(
          children: [
            // Year selector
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

            // Month grid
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
                            ? Theme.of(context).colorScheme.primaryContainer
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
                              ? Theme.of(context).colorScheme.primary
                              : null,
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
