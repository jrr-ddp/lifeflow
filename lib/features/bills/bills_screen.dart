import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lifeflow/data/models/category.dart';
import 'bills_controller.dart';
import 'add_edit_bill_screen.dart';
import '../../data/models/bill.dart';
import '../dashboard/dashboard_conroller.dart';
import '../../core/widgets/icon_picker.dart';
import '../../services/automation/bill_to_money_automation.dart'; // ✅ FIXED PATH
import '../../data/repositories/category_repository.dart';

class BillsScreen extends ConsumerStatefulWidget {
  const BillsScreen({super.key});

  @override
  ConsumerState<BillsScreen> createState() => _BillsScreenState();
}

class _BillsScreenState extends ConsumerState<BillsScreen>
    with SingleTickerProviderStateMixin {
  late TabController _tabController;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 3, vsync: this);

    // Load data on init
    Future.microtask(() {
      ref.read(billsProvider.notifier).loadData();
    });
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  void _showMarkAsUnpaidDialog(Bill bill) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Mark as Unpaid'),
        content: Text(
          'Mark "${bill.name}" as unpaid?\n\n'
          'This will reset the payment status.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () {
              ref.read(billsProvider.notifier).markAsUnpaid(bill.id);
              ref.read(dashboardProvider.notifier).loadDashboard();
              Navigator.pop(context);
            },
            style: FilledButton.styleFrom(backgroundColor: Colors.orange),
            child: const Text('Mark as Unpaid'),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(billsProvider);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Bills & Payments'),
        bottom: TabBar(
          controller: _tabController,
          tabs: [
            Tab(
              text: 'Upcoming',
              icon: Badge(
                label: Text('${state.upcomingBills.length}'),
                child: const Icon(Icons.access_time),
              ),
            ),
            Tab(
              text: 'Overdue',
              icon: Badge(
                label: Text('${state.overdueBills.length}'),
                backgroundColor: Colors.red,
                child: const Icon(Icons.warning),
              ),
            ),
            const Tab(text: 'Paid', icon: Icon(Icons.check_circle)),
          ],
        ),
      ),
      body: state.isLoading
          ? const Center(child: CircularProgressIndicator())
          : TabBarView(
              controller: _tabController,
              children: [
                _buildBillsList(state.upcomingBills, BillStatus.pending),
                _buildBillsList(state.overdueBills, BillStatus.overdue),
                _buildPaidBillsList(),
              ],
            ),
      floatingActionButton: FloatingActionButton(
        onPressed: () async {
          final result = await Navigator.push(
            context,
            MaterialPageRoute(builder: (context) => const AddEditBillScreen()),
          );

          if (result == true) {
            ref.read(billsProvider.notifier).loadData();
            ref.read(dashboardProvider.notifier).loadDashboard();
          }
        },
        child: const Icon(Icons.add),
      ),
    );
  }

  Widget _buildBillsList(List<Bill> bills, BillStatus filterStatus) {
    if (bills.isEmpty) {
      return Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(_getStatusIcon(filterStatus), size: 64, color: Colors.grey),
            const SizedBox(height: 16),
            Text(
              _getEmptyMessage(filterStatus),
              style: const TextStyle(color: Colors.grey),
            ),
          ],
        ),
      );
    }

    return RefreshIndicator(
      onRefresh: () => ref.read(billsProvider.notifier).loadData(),
      child: ListView.builder(
        padding: const EdgeInsets.all(8),
        itemCount: bills.length,
        itemBuilder: (context, index) {
          final bill = bills[index];
          return _buildBillCard(bill);
        },
      ),
    );
  }

  Widget _buildPaidBillsList() {
    final state = ref.watch(billsProvider);

    final paidBills =
        state.bills.where((b) => b.status == BillStatus.paid).toList()..sort(
          (a, b) => (b.lastPaidAt ?? DateTime(2000)).compareTo(
            a.lastPaidAt ?? DateTime(2000),
          ),
        );

    if (paidBills.isEmpty) {
      return const Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(Icons.check_circle, size: 64, color: Colors.grey),
            SizedBox(height: 16),
            Text('No payment history', style: TextStyle(color: Colors.grey)),
          ],
        ),
      );
    }

    return RefreshIndicator(
      onRefresh: () => ref.read(billsProvider.notifier).loadData(),
      child: ListView.builder(
        padding: const EdgeInsets.all(8),
        itemCount: paidBills.length,
        itemBuilder: (context, index) {
          final bill = paidBills[index];
          return _buildPaidBillCard(bill);
        },
      ),
    );
  }

  Widget _buildPaidBillCard(Bill bill) {
    final state = ref.watch(billsProvider);
    final category = state.categories.firstWhere(
      (c) => c.id == bill.categoryId,
      orElse: () =>
          state.categories.isNotEmpty ? state.categories.first : Category()
            ..id = 0
            ..name = 'Unknown'
            ..type = CategoryType.money
            ..isCustom = false,
    );

    return Card(
      margin: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      color: Colors.green.withOpacity(0.05),
      child: InkWell(
        onTap: () => _showBillDetails(bill),
        onLongPress: () => _showDeleteDialog(bill),
        borderRadius: BorderRadius.circular(12),
        child: Padding(
          padding: const EdgeInsets.all(12),
          child: Row(
            children: [
              CircleAvatar(
                backgroundColor: Colors.green.withOpacity(0.2),
                child: Icon(
                  _getCategoryIcon(category.iconKey),
                  color: Colors.green,
                  size: 20,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      bill.name,
                      style: const TextStyle(
                        fontWeight: FontWeight.w600,
                        fontSize: 15,
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                    const SizedBox(height: 2),
                    Text(
                      category.name,
                      style: const TextStyle(fontSize: 12, color: Colors.grey),
                    ),
                    const SizedBox(height: 4),
                    Row(
                      children: [
                        const Icon(
                          Icons.check_circle,
                          size: 12,
                          color: Colors.green,
                        ),
                        const SizedBox(width: 4),
                        Text(
                          'Paid: ${bill.lastPaidAt != null ? _formatDate(bill.lastPaidAt!) : "Recently"}',
                          style: const TextStyle(
                            fontSize: 11,
                            color: Colors.green,
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              Column(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  Text(
                    bill.currency,
                    style: const TextStyle(fontSize: 10, color: Colors.grey),
                  ),
                  Text(
                    bill.amount.toStringAsFixed(2),
                    style: const TextStyle(
                      fontWeight: FontWeight.bold,
                      color: Colors.green,
                      fontSize: 16,
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildBillCard(Bill bill) {
    final state = ref.watch(billsProvider);
    final category = state.categories.firstWhere(
      (c) => c.id == bill.categoryId,
      orElse: () =>
          state.categories.isNotEmpty ? state.categories.first : Category()
            ..id = 0
            ..name = 'Unknown'
            ..type = CategoryType.money
            ..isCustom = false,
    );

    final isOverdue = bill.status == BillStatus.overdue;
    final isPaid = bill.status == BillStatus.paid;
    final daysUntilDue = bill.nextDueDate.difference(DateTime.now()).inDays;

    return Card(
      margin: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      color: isOverdue
          ? Colors.red.withOpacity(0.1)
          : isPaid
          ? Colors.green.withOpacity(0.1)
          : null,
      child: InkWell(
        onTap: () => _showBillDetails(bill),
        onLongPress: () => _showDeleteDialog(bill),
        borderRadius: BorderRadius.circular(12),
        child: Padding(
          padding: const EdgeInsets.all(12),
          child: Row(
            children: [
              CircleAvatar(
                backgroundColor: isOverdue
                    ? Colors.red.withOpacity(0.2)
                    : isPaid
                    ? Colors.green.withOpacity(0.2)
                    : Colors.orange.withOpacity(0.2),
                child: Icon(
                  _getCategoryIcon(category.iconKey),
                  color: isOverdue
                      ? Colors.red
                      : isPaid
                      ? Colors.green
                      : Colors.orange,
                  size: 20,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      bill.name,
                      style: TextStyle(
                        fontWeight: FontWeight.bold,
                        fontSize: 16,
                        decoration: isPaid ? TextDecoration.lineThrough : null,
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                    const SizedBox(height: 4),
                    Text(
                      category.name,
                      style: const TextStyle(fontSize: 12, color: Colors.grey),
                    ),
                    const SizedBox(height: 4),
                    Row(
                      children: [
                        Icon(
                          Icons.calendar_today,
                          size: 12,
                          color: isOverdue ? Colors.red : Colors.grey,
                        ),
                        const SizedBox(width: 4),
                        Expanded(
                          child: Text(
                            isPaid && bill.lastPaidAt != null
                                ? 'Paid: ${_formatDate(bill.lastPaidAt!)}'
                                : 'Due: ${_formatDate(bill.nextDueDate)}',
                            style: TextStyle(
                              color: isOverdue ? Colors.red : Colors.grey,
                              fontSize: 11,
                            ),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                        if (!isPaid && daysUntilDue >= 0) ...[
                          const SizedBox(width: 4),
                          Text(
                            '($daysUntilDue ${daysUntilDue == 1 ? 'day' : 'days'})',
                            style: TextStyle(
                              color: daysUntilDue <= 3
                                  ? Colors.orange
                                  : Colors.grey,
                              fontSize: 11,
                            ),
                          ),
                        ],
                      ],
                    ),
                    if (bill.recurrence != BillRecurrence.oneTime)
                      Padding(
                        padding: const EdgeInsets.only(top: 4),
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 8,
                            vertical: 2,
                          ),
                          decoration: BoxDecoration(
                            color: Colors.blue.withOpacity(0.1),
                            borderRadius: BorderRadius.circular(12),
                          ),
                          child: Text(
                            _getRecurrenceShortName(bill.recurrence),
                            style: const TextStyle(
                              fontSize: 10,
                              color: Colors.blue,
                            ),
                          ),
                        ),
                      ),
                  ],
                ),
              ),
              const SizedBox(width: 12),
              Column(
                crossAxisAlignment: CrossAxisAlignment.end,
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Text(
                    bill.currency,
                    style: const TextStyle(fontSize: 10, color: Colors.grey),
                  ),
                  Text(
                    bill.amount.toStringAsFixed(2),
                    style: TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.bold,
                      color: isOverdue
                          ? Colors.red
                          : isPaid
                          ? Colors.green
                          : Colors.orange,
                    ),
                  ),
                  if (!isPaid)
                    TextButton(
                      onPressed: () => _showMarkAsPaidDialog(bill),
                      style: TextButton.styleFrom(
                        padding: const EdgeInsets.symmetric(horizontal: 8),
                        minimumSize: const Size(50, 28),
                        tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                      ),
                      child: const Text('Pay', style: TextStyle(fontSize: 11)),
                    ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  void _showMarkAsPaidDialog(Bill bill) async {
    // First show confirmation
    final shouldMarkPaid = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Mark as Paid'),
        content: Text(
          'Mark "${bill.name}" as paid?\n\n'
          'Amount: ${bill.currency} ${bill.amount.toStringAsFixed(2)}',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Mark as Paid'),
          ),
        ],
      ),
    );

    if (shouldMarkPaid != true) return;

    // Mark bill as paid
    await ref.read(billsProvider.notifier).markAsPaid(bill.id);
    await ref.read(dashboardProvider.notifier).loadDashboard();

    if (!mounted) return;

    // 🎯 NEW: Show automation dialog
    final shouldCreateExpense = await BillToMoneyAutomation.instance
        .showCreateExpenseDialog(context: context, bill: bill);

    if (shouldCreateExpense && mounted) {
      // Category is already available from bill.categoryId
      // Just create the expense using the existing categoryId
      await BillToMoneyAutomation.instance.createExpenseFromBill(
        context: context,
        bill: bill,
        categoryId: bill.categoryId,
      );

      // Reload dashboard to show new expense
      if (mounted) {
        await ref.read(dashboardProvider.notifier).loadDashboard();
      }
    }
  }

  void _showDeleteDialog(Bill bill) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Delete Bill'),
        content: Text('Are you sure you want to delete "${bill.name}"?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () {
              ref.read(billsProvider.notifier).deleteBill(bill.id);
              ref.read(dashboardProvider.notifier).loadDashboard();
              Navigator.pop(context);
            },
            child: const Text('Delete', style: TextStyle(color: Colors.red)),
          ),
        ],
      ),
    );
  }

  void _showBillDetails(Bill bill) {
    final state = ref.watch(billsProvider);
    final category = state.categories.firstWhere(
      (c) => c.id == bill.categoryId,
      orElse: () =>
          state.categories.isNotEmpty ? state.categories.first : Category()
            ..id = 0
            ..name = 'Unknown'
            ..type = CategoryType.money
            ..isCustom = false,
    );

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      builder: (context) => DraggableScrollableSheet(
        initialChildSize: 0.6,
        minChildSize: 0.4,
        maxChildSize: 0.9,
        expand: false,
        builder: (context, scrollController) => SingleChildScrollView(
          controller: scrollController,
          child: Container(
            padding: const EdgeInsets.all(24),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  bill.name,
                  style: const TextStyle(
                    fontSize: 24,
                    fontWeight: FontWeight.bold,
                  ),
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                ),
                const SizedBox(height: 16),
                _DetailRow(
                  icon: Icons.category,
                  label: 'Category',
                  value: category.name,
                ),
                _DetailRow(
                  icon: Icons.attach_money,
                  label: 'Amount',
                  value: '${bill.currency} ${bill.amount.toStringAsFixed(2)}',
                ),
                _DetailRow(
                  icon: Icons.calendar_today,
                  label: 'Due Date',
                  value: _formatDate(bill.nextDueDate),
                ),
                _DetailRow(
                  icon: Icons.repeat,
                  label: 'Recurrence',
                  value: _getRecurrenceName(bill.recurrence),
                ),
                _DetailRow(
                  icon: Icons.info,
                  label: 'Status',
                  value: _getStatusName(bill.status),
                ),
                if (bill.lastPaidAt != null)
                  _DetailRow(
                    icon: Icons.check_circle,
                    label: 'Last Paid',
                    value: _formatDate(bill.lastPaidAt!),
                  ),
                const SizedBox(height: 24),
                Row(
                  children: [
                    Expanded(
                      child: OutlinedButton.icon(
                        onPressed: () {
                          Navigator.pop(context);
                          _showDeleteDialog(bill);
                        },
                        icon: const Icon(Icons.delete),
                        label: const Text('Delete'),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: FilledButton.icon(
                        onPressed: () async {
                          Navigator.pop(context);
                          final result = await Navigator.push(
                            context,
                            MaterialPageRoute(
                              builder: (context) =>
                                  AddEditBillScreen(bill: bill),
                            ),
                          );
                          if (result == true) {
                            ref.read(billsProvider.notifier).loadData();
                            ref
                                .read(dashboardProvider.notifier)
                                .loadDashboard();
                          }
                        },
                        icon: const Icon(Icons.edit),
                        label: const Text('Edit'),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),

                if (bill.status == BillStatus.paid)
                  SizedBox(
                    width: double.infinity,
                    child: OutlinedButton.icon(
                      onPressed: () {
                        Navigator.pop(context);
                        _showMarkAsUnpaidDialog(bill);
                      },
                      icon: const Icon(Icons.replay),
                      label: const Text('Mark as Unpaid'),
                      style: OutlinedButton.styleFrom(
                        foregroundColor: Colors.orange,
                      ),
                    ),
                  )
                else
                  SizedBox(
                    width: double.infinity,
                    child: FilledButton.icon(
                      onPressed: () {
                        Navigator.pop(context);
                        _showMarkAsPaidDialog(bill);
                      },
                      icon: const Icon(Icons.check),
                      label: const Text('Mark Paid'),
                    ),
                  ),
                const SizedBox(height: 16),
              ],
            ),
          ),
        ),
      ),
    );
  }

  String _getRecurrenceName(BillRecurrence recurrence) {
    switch (recurrence) {
      case BillRecurrence.oneTime:
        return 'One-time';
      case BillRecurrence.monthly:
        return 'Monthly';
      case BillRecurrence.everyTwoMonths:
        return 'Every 2 Months';
      case BillRecurrence.everyThreeMonths:
        return 'Every 3 Months (Quarterly)';
      case BillRecurrence.everyFourMonths:
        return 'Every 4 Months';
      case BillRecurrence.everySixMonths:
        return 'Every 6 Months (Semi-annually)';
      case BillRecurrence.yearly:
        return 'Yearly';
    }
  }

  String _getRecurrenceShortName(BillRecurrence recurrence) {
    switch (recurrence) {
      case BillRecurrence.oneTime:
        return 'One-time';
      case BillRecurrence.monthly:
        return 'Monthly';
      case BillRecurrence.everyTwoMonths:
        return 'Every 2 Mo';
      case BillRecurrence.everyThreeMonths:
        return 'Quarterly';
      case BillRecurrence.everyFourMonths:
        return 'Every 4 Mo';
      case BillRecurrence.everySixMonths:
        return 'Semi-annual';
      case BillRecurrence.yearly:
        return 'Yearly';
    }
  }

  String _getStatusName(BillStatus status) {
    switch (status) {
      case BillStatus.pending:
        return 'Pending';
      case BillStatus.paid:
        return 'Paid';
      case BillStatus.overdue:
        return 'Overdue';
    }
  }

  String _formatDate(DateTime date) {
    return '${date.day}/${date.month}/${date.year}';
  }

  IconData _getStatusIcon(BillStatus status) {
    switch (status) {
      case BillStatus.pending:
        return Icons.access_time;
      case BillStatus.overdue:
        return Icons.warning;
      case BillStatus.paid:
        return Icons.check_circle;
    }
  }

  String _getEmptyMessage(BillStatus status) {
    switch (status) {
      case BillStatus.pending:
        return 'No upcoming bills';
      case BillStatus.overdue:
        return 'No overdue bills';
      case BillStatus.paid:
        return 'No payment history';
    }
  }

  IconData _getCategoryIcon(String? iconKey) {
    return IconPicker.getIcon(iconKey ?? 'receipt');
  }
}

class _DetailRow extends StatelessWidget {
  final IconData icon;
  final String label;
  final String value;

  const _DetailRow({
    required this.icon,
    required this.label,
    required this.value,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, size: 20, color: Colors.grey),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  label,
                  style: const TextStyle(fontSize: 12, color: Colors.grey),
                ),
                const SizedBox(height: 2),
                Text(
                  value,
                  style: const TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w500,
                  ),
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
