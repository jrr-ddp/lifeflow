import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lifeflow/app/theme/theme_provider.dart';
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

    if (isFirstLaunch && mounted) {
      // Show after a short delay
      Future.delayed(Duration(milliseconds: 800), () {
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
    return Scaffold(
      appBar: AppBar(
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
              ref.read(themeProvider.notifier).toggleTheme();
            },
          ),
          IconButton(
            icon: const Icon(Icons.settings),
            onPressed: () {
              Navigator.push(
                context,
                MaterialPageRoute(builder: (context) => const SettingsScreen()),
              );
            },
          ),
          IconButton(
            icon: const Icon(Icons.logout),
            onPressed: () => _logout(context),
          ),
          // IconButton(
          //   icon: const Icon(Icons.account_balance_wallet),
          //   onPressed: () {
          //     Navigator.push(
          //       context,
          //       MaterialPageRoute(builder: (context) => const MoneyScreen()),
          //     );
          //   },
          // ),
          // IconButton(
          //   icon: const Icon(Icons.logout),
          //   onPressed: () => _logout(context),
          // ),
        ],
      ),
      body: RefreshIndicator(
        onRefresh: () => ref.read(dashboardProvider.notifier).loadDashboard(),
        child: state.isLoading
            ? const Center(child: CircularProgressIndicator())
            : SingleChildScrollView(
                physics: const AlwaysScrollableScrollPhysics(),
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    //Need Help
                    _buildHelpCard(),
                    const SizedBox(height: 16),

                    // Month header with navigation
                    _buildMonthHeader(),
                    const SizedBox(height: 16),

                    // Summary cards
                    _buildSummaryCards(state),
                    const SizedBox(height: 24),

                    // Quick actions
                    _buildQuickActions(),
                    const SizedBox(height: 24),

                    // UPCOMING BILLS - Always show
                    _buildSectionHeader('Upcoming Bills (Next 7 Days)'),
                    const SizedBox(height: 8),
                    if (state.upcomingBills.isEmpty)
                      Card(
                        child: ListTile(
                          leading: Icon(Icons.receipt_long, color: Colors.grey),
                          title: const Text(
                            'No upcoming bills',
                            style: TextStyle(color: Colors.grey),
                          ),
                          subtitle: Text(
                            'Bills due in the next 7 days will appear here',
                            style: TextStyle(
                              color: Colors.grey.shade600,
                              fontSize: 12,
                            ),
                          ),
                        ),
                      )
                    else
                      ...state.upcomingBills.map(
                        (bill) => _buildBillCard(bill),
                      ),
                    const SizedBox(height: 24),

                    // TODAY'S TASKS - Always show
                    _buildSectionHeader('Today\'s Tasks'),
                    const SizedBox(height: 8),
                    if (state.todayTasks.isEmpty)
                      Card(
                        child: ListTile(
                          leading: Icon(
                            Icons.check_circle_outline,
                            color: Colors.grey,
                          ),
                          title: const Text(
                            'No tasks for today',
                            style: TextStyle(color: Colors.grey),
                          ),
                          subtitle: Text(
                            'Tasks due today will appear here',
                            style: TextStyle(
                              color: Colors.grey.shade600,
                              fontSize: 12,
                            ),
                          ),
                        ),
                      )
                    else
                      ...state.todayTasks.map((task) => _buildTaskCard(task)),
                    const SizedBox(height: 24),

                    // SERVICE REMINDERS - Always show
                    _buildSectionHeader('Service Reminders (Next 30 Days)'),
                    const SizedBox(height: 8),
                    if (state.upcomingServices.isEmpty)
                      Card(
                        child: ListTile(
                          leading: Icon(
                            Icons.build_circle_outlined,
                            color: Colors.grey,
                          ),
                          title: const Text(
                            'No services due soon',
                            style: TextStyle(color: Colors.grey),
                          ),
                          subtitle: Text(
                            'Services due in the next 30 days will appear here',
                            style: TextStyle(
                              color: Colors.grey.shade600,
                              fontSize: 12,
                            ),
                          ),
                        ),
                      )
                    else
                      ...state.upcomingServices.map(
                        (service) => _buildServiceCard(service),
                      ),
                  ],
                ),
              ),
      ),

      // floatingActionButton: FloatingActionButton.extended(
      //   onPressed: _testBillNotification,
      //   icon: const Icon(Icons.notification_add),
      //   label: const Text('Test Bill Reminder'),
      //   backgroundColor: Colors.orange,
      // ),
    );
  }

  // Help Card Widget
  Widget _buildHelpCard() {
    return Card(
      elevation: 2,
      color: Colors.blue.withOpacity(0.1),
      child: InkWell(
        onTap: () {
          Navigator.push(
            context,
            MaterialPageRoute(builder: (context) => const HelpScreen()),
          );
        },
        borderRadius: BorderRadius.circular(12),
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Row(
            children: [
              // Icon
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: Colors.blue,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: const Icon(
                  Icons.help_outline,
                  color: Colors.white,
                  size: 28,
                ),
              ),
              const SizedBox(width: 16),

              // Text
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'Need Help?',
                      style: TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.bold,
                        color: Colors.blue,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      'Learn how to use LifeFlow effectively',
                      style: TextStyle(fontSize: 14, color: Colors.grey[700]),
                    ),
                  ],
                ),
              ),

              // Arrow
              const Icon(Icons.arrow_forward_ios, size: 16, color: Colors.blue),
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
        Text(
          monthYear,
          style: const TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
        ),
        Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            IconButton(
              icon: const Icon(Icons.chevron_left),
              tooltip: 'Previous Month',
              onPressed: () {
                final previousMonth = DateTime(now.year, now.month - 1);
                ref.read(dashboardProvider.notifier).changeMonth(previousMonth);
              },
            ),
            IconButton(
              icon: const Icon(Icons.calendar_today),
              tooltip: 'Select Month',
              onPressed: () => _showMonthPicker(now),
            ),
            IconButton(
              icon: const Icon(Icons.chevron_right),
              tooltip: 'Next Month',
              onPressed: () {
                final nextMonth = DateTime(now.year, now.month + 1);
                ref.read(dashboardProvider.notifier).changeMonth(nextMonth);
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
    }
  }

  Future<void> _testBillNotification() async {
    try {
      await NotificationService.instance.initialize();

      // Create a notification that fires in 10 seconds
      final testTime = DateTime.now().add(const Duration(seconds: 10));

      await NotificationService.instance.scheduleImmediateBillTest(
        'Test Bill',
        100.0,
        'AED',
        testTime,
      );

      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
            '✅ Bill notification will appear in 10 seconds! Check your notification tray.',
          ),
          backgroundColor: Colors.green,
          duration: Duration(seconds: 3),
        ),
      );
    } catch (e) {
      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('❌ Failed: $e'), backgroundColor: Colors.red),
      );
    }
  }

  Widget _buildSummaryCards(DashboardState state) {
    return Row(
      children: [
        Expanded(
          child: _SummaryCard(
            title: 'Income',
            amount: state.totalIncome,
            icon: Icons.arrow_downward,
            color: Colors.green,
          ),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: _SummaryCard(
            title: 'Expense',
            amount: state.totalExpense,
            icon: Icons.arrow_upward,
            color: Colors.red,
          ),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: _SummaryCard(
            title: 'Balance',
            amount: state.balance,
            icon: Icons.account_balance_wallet,
            color: Colors.blue,
          ),
        ),
      ],
    );
  }

  Widget _buildQuickActions() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          'Quick Actions',
          style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
        ),
        const SizedBox(height: 12),

        // Row 1: Income & Expense
        Row(
          children: [
            Expanded(
              child: _QuickActionButton(
                label: 'Add Income',
                icon: Icons.add_circle_outline,
                color: Colors.green,
                onTap: () async {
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
              child: _QuickActionButton(
                label: 'Add Expense',
                icon: Icons.remove_circle_outline,
                color: Colors.red,
                onTap: () async {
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
              child: _QuickActionButton(
                label: 'Add Bill',
                icon: Icons.receipt_long,
                color: Colors.orange,
                onTap: () async {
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
              child: _QuickActionButton(
                label: 'Add Task',
                icon: Icons.check_circle_outline,
                color: Colors.blue,
                onTap: () async {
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

        // Row 3: Service
        Row(
          children: [
            Expanded(
              child: _QuickActionButton(
                label: 'Add Service',
                icon: Icons.build_circle_outlined,
                color: Colors.purple,
                onTap: () async {
                  // Check if there are any assets first
                  final assets = await AssetRepository().getAll();

                  if (assets.isEmpty) {
                    if (!mounted) return;

                    // Show dialog to create asset first
                    final createAsset = await showDialog<bool>(
                      context: context,
                      builder: (context) => AlertDialog(
                        title: const Text('No Assets'),
                        content: const Text(
                          'You need to create an asset first before adding a service.\n\n'
                          'Would you like to create an asset now?',
                        ),
                        actions: [
                          TextButton(
                            onPressed: () => Navigator.pop(context, false),
                            child: const Text('Cancel'),
                          ),
                          FilledButton(
                            onPressed: () => Navigator.pop(context, true),
                            child: const Text('Create Asset'),
                          ),
                        ],
                      ),
                    );

                    if (createAsset == true && mounted) {
                      await Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (context) => const AddEditAssetScreen(),
                        ),
                      );
                    }
                  } else {
                    // Has assets, go to add service
                    final result = await Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (context) => const AddEditServiceScreen(),
                      ),
                    );
                    if (result == true) {
                      ref.read(dashboardProvider.notifier).loadDashboard();
                    }
                  }
                },
              ),
            ),
            const SizedBox(width: 12),
            const Expanded(child: SizedBox()), // Empty space
          ],
        ),
      ],
    );
  }

  Widget _buildSectionHeader(String title) {
    return Text(
      title,
      style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
    );
  }

  Widget _buildBillCard(Bill bill) {
    final daysUntil = bill.nextDueDate.difference(DateTime.now()).inDays;
    final isOverdue = daysUntil < 0;

    return Card(
      margin: const EdgeInsets.only(bottom: 8),
      child: ListTile(
        leading: CircleAvatar(
          backgroundColor: isOverdue
              ? Colors.red.withOpacity(0.2)
              : Colors.orange.withOpacity(0.2),
          child: Icon(
            Icons.receipt,
            color: isOverdue ? Colors.red : Colors.orange,
          ),
        ),
        title: Text(bill.name),
        subtitle: Text(
          'Due: ${bill.nextDueDate.day}/${bill.nextDueDate.month}',
        ),
        trailing: Text(
          '${bill.currency} ${bill.amount.toStringAsFixed(2)}',
          style: TextStyle(
            fontWeight: FontWeight.bold,
            color: isOverdue ? Colors.red : null,
          ),
        ),
      ),
    );
  }

  Widget _buildTaskCard(TaskItem task) {
    return Card(
      margin: const EdgeInsets.only(bottom: 8),
      child: ListTile(
        leading: Checkbox(value: task.isCompleted, onChanged: (_) {}),
        title: Text(task.title),
        subtitle: task.description != null ? Text(task.description!) : null,
      ),
    );
  }

  Widget _buildServiceCard(ServiceRecord service) {
    // ✅ Handle one-time services
    if (service.nextDueDate == null) {
      return Card(
        margin: const EdgeInsets.only(bottom: 8),
        child: ListTile(
          leading: const CircleAvatar(
            backgroundColor: Colors.grey,
            child: Icon(Icons.build, color: Colors.white),
          ),
          title: Text(service.serviceType),
          subtitle: const Text('One-time service - Completed'),
        ),
      );
    }

    // Recurring service
    final daysUntil = service.nextDueDate!.difference(DateTime.now()).inDays;

    return Card(
      margin: const EdgeInsets.only(bottom: 8),
      child: ListTile(
        leading: const CircleAvatar(
          backgroundColor: Colors.purple,
          child: Icon(Icons.build, color: Colors.white),
        ),
        title: Text(service.serviceType),
        subtitle: Text('Due in $daysUntil days'),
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

// Summary Card Widget
class _SummaryCard extends StatelessWidget {
  final String title;
  final double amount;
  final IconData icon;
  final Color color;

  const _SummaryCard({
    required this.title,
    required this.amount,
    required this.icon,
    required this.color,
  });

  @override
  Widget build(BuildContext context) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          children: [
            Icon(icon, color: color, size: 24),
            const SizedBox(height: 8),
            Text(
              title,
              style: const TextStyle(fontSize: 12, color: Colors.grey),
            ),
            const SizedBox(height: 4),
            Text(
              amount.toStringAsFixed(2),
              style: TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.bold,
                color: color,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// Quick Action Button Widget
class _QuickActionButton extends StatelessWidget {
  final String label;
  final IconData icon;
  final Color color;
  final VoidCallback onTap;

  const _QuickActionButton({
    required this.label,
    required this.icon,
    required this.color,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Card(
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(12),
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            children: [
              Icon(icon, color: color, size: 32),
              const SizedBox(height: 8),
              Text(
                label,
                textAlign: TextAlign.center,
                style: const TextStyle(fontSize: 12),
              ),
            ],
          ),
        ),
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
                        ),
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
