import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lifeflow/data/models/category.dart';
import 'package:lifeflow/data/models/currency_model.dart';
import 'package:lifeflow/services/currency_service.dart';
import 'bills_controller.dart';
import 'add_edit_bill_screen.dart';
import '../../data/models/bill.dart';
import '../dashboard/dashboard_conroller.dart';
import '../../core/widgets/icon_picker.dart';
import '../../data/models/account.dart';
import '../../data/repositories/account_repository.dart';
import '../../services/automation/bill_to_money_automation.dart';
import '../../core/widgets/swipeable_widgets.dart';
import '../../core/widgets/skeleton_widgets.dart';
import 'package:flutter/services.dart';
import 'package:lifeflow/app/theme/lifeflow_theme.dart';
import '../../core/config/premium_config.dart';
import '../../core/widgets/premium_gate.dart';

enum _DateRange { all, today, week, month, lastMonth, custom }

class BillsScreen extends ConsumerStatefulWidget {
  const BillsScreen({super.key});

  @override
  ConsumerState<BillsScreen> createState() => _BillsScreenState();
}

class _BillsScreenState extends ConsumerState<BillsScreen>
    with SingleTickerProviderStateMixin {
  late TabController _tabController;
  final _searchController = TextEditingController();
  bool _searchActive = false;
  _DateRange _dateFilter = _DateRange.all;
  DateTimeRange? _customDateRange;
  final _accountRepo = AccountRepository();
  Map<int, Account> _accountCache = {};
  Account? _filterAccount;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 3, vsync: this);
    _loadAccounts();

    // Load data on init
    Future.microtask(() {
      ref.read(billsProvider.notifier).loadData();
    });
  }

  Future<void> _loadAccounts() async {
    try {
      final accounts = await _accountRepo.getAll();
      if (mounted) {
        setState(() {
          _accountCache = {for (var a in accounts) a.id: a};
        });
      }
    } catch (_) {
      // DB not yet available (e.g., test environment) — continue without filter
    }
  }

  @override
  void dispose() {
    _tabController.dispose();
    _searchController.dispose();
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
            style: FilledButton.styleFrom(
              backgroundColor: Theme.of(context).brightness == Brightness.dark
                  ? LifeFlowPalette.darkWarning
                  : LifeFlowPalette.lightWarning,
            ),
            child: const Text('Mark as Unpaid'),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(billsProvider);
    final colors = LifeFlowScreenTheme.bills(context);

    final query = _searchController.text.toLowerCase().trim();
    List<Bill> filterBills(List<Bill> bills, {bool usePaidDate = false}) {
      return bills.where((b) {
        if (_filterAccount != null && b.accountId != _filterAccount!.id) {
          return false;
        }
        if (query.isNotEmpty) {
          final nameMatch = b.name.toLowerCase().contains(query);
          final amountMatch = b.amount.toString().contains(query);
          final cat = state.categories.where((c) => c.id == b.categoryId).firstOrNull;
          final catMatch = cat?.name.toLowerCase().contains(query) ?? false;
          if (!nameMatch && !amountMatch && !catMatch) return false;
        }
        return _inDateRange(usePaidDate ? b.lastPaidAt : b.nextDueDate);
      }).toList();
    }
    final filteredUpcoming = filterBills(state.upcomingBills);
    final filteredOverdue = filterBills(state.overdueBills);
    final filteredPaid = filterBills(
      state.bills.where((b) => b.status == BillStatus.paid).toList()
        ..sort((a, b) => (b.lastPaidAt ?? DateTime(2000)).compareTo(a.lastPaidAt ?? DateTime(2000))),
      usePaidDate: true,
    );

    return Scaffold(
      resizeToAvoidBottomInset: false,
      backgroundColor: colors.body,
      appBar: AppBar(
        backgroundColor: colors.header,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        scrolledUnderElevation: 0,
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text('Bills & Payments', style: TextStyle(fontSize: 20)),
            Text(
              'Track payments & due dates',
              style: TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.normal,
                color: Theme.of(context).textTheme.bodySmall?.color,
              ),
            ),
          ],
        ),
        actions: [
          IconButton(
            icon: Icon(
              Icons.date_range,
              color: _dateFilter != _DateRange.all
                  ? Theme.of(context).colorScheme.primary
                  : null,
            ),
            tooltip: 'Filter by date',
            onPressed: () => _showDateFilterSheet(context),
          ),
          IconButton(
            icon: Icon(_searchActive ? Icons.search_off : Icons.search),
            tooltip: 'Search bills',
            onPressed: () => setState(() {
              _searchActive = !_searchActive;
              if (!_searchActive) _searchController.clear();
            }),
          ),
        ],
        bottom: TabBar(
          controller: _tabController,
          dividerColor: Colors.transparent,
          labelColor: Theme.of(context).colorScheme.primary,
          unselectedLabelColor: Theme.of(context).textTheme.bodySmall?.color,
          indicatorColor: Theme.of(context).colorScheme.primary,
          tabs: [
            Tab(
              text: 'Upcoming',
              icon: state.upcomingBills.isNotEmpty
                  ? Badge(
                      label: Text('${state.upcomingBills.length}'),
                      child: const Icon(Icons.access_time),
                    )
                  : const Icon(Icons.access_time),
            ),
            Tab(
              text: 'Overdue',
              icon: state.overdueBills.isNotEmpty
                  ? Badge(
                      label: Text('${state.overdueBills.length}'),
                      backgroundColor: Theme.of(context).colorScheme.error,
                      child: const Icon(Icons.warning),
                    )
                  : const Icon(Icons.warning),
            ),
            const Tab(text: 'Paid', icon: Icon(Icons.check_circle)),
          ],
        ),
      ),
      body: state.isLoading
          ? const SkeletonBillsContent()
          : Column(
              children: [
                _buildSearchBar(),
                if (_dateFilter != _DateRange.all) _buildDateFilterChip(),
                _buildBillAccountFilterRow(state.bills),
                Expanded(
                  child: TabBarView(
                    controller: _tabController,
                    children: [
                      _buildBillsList(filteredUpcoming, BillStatus.pending),
                      _buildBillsList(filteredOverdue, BillStatus.overdue),
                      _buildPaidBillsList(filteredPaid),
                    ],
                  ),
                ),
              ],
            ),
      floatingActionButton: PremiumLimitGate(
        featureName: 'bills',
        currentCount: state.bills.length,
        freeLimit: PremiumConfig.freeBillLimit,
        child: FloatingActionButton(
          heroTag: 'bills_add_fab',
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
      ),
    );
  }

  DateTimeRange? get _activeDateRange {
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    switch (_dateFilter) {
      case _DateRange.all:
        return null;
      case _DateRange.today:
        return DateTimeRange(
          start: today,
          end: DateTime(today.year, today.month, today.day, 23, 59, 59),
        );
      case _DateRange.week:
        final weekStart = today.subtract(Duration(days: today.weekday - 1));
        return DateTimeRange(start: weekStart, end: now);
      case _DateRange.month:
        return DateTimeRange(start: DateTime(now.year, now.month, 1), end: now);
      case _DateRange.lastMonth:
        return DateTimeRange(
          start: DateTime(now.year, now.month - 1, 1),
          end: DateTime(now.year, now.month, 0, 23, 59, 59),
        );
      case _DateRange.custom:
        return _customDateRange;
    }
  }

  bool _inDateRange(DateTime? date) {
    final range = _activeDateRange;
    if (range == null) return true;
    if (date == null) return false;
    return !date.isBefore(range.start) && !date.isAfter(range.end);
  }

  String get _dateFilterLabel {
    switch (_dateFilter) {
      case _DateRange.all:
        return 'All Time';
      case _DateRange.today:
        return 'Today';
      case _DateRange.week:
        return 'This Week';
      case _DateRange.month:
        return 'This Month';
      case _DateRange.lastMonth:
        return 'Last Month';
      case _DateRange.custom:
        final r = _customDateRange;
        if (r == null) return 'Custom';
        return '${_formatDate(r.start)} – ${_formatDate(r.end)}';
    }
  }

  String _labelForDateRange(_DateRange r) {
    switch (r) {
      case _DateRange.all:
        return 'All Time';
      case _DateRange.today:
        return 'Today';
      case _DateRange.week:
        return 'This Week';
      case _DateRange.month:
        return 'This Month';
      case _DateRange.lastMonth:
        return 'Last Month';
      case _DateRange.custom:
        return 'Custom';
    }
  }

  void _showDateFilterSheet(BuildContext context) {
    showModalBottomSheet(
      context: context,
      builder: (ctx) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('Filter by Date',
                  style: Theme.of(context).textTheme.titleLarge),
              const SizedBox(height: 16),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: _DateRange.values
                    .where((r) => r != _DateRange.custom)
                    .map(
                      (r) => ChoiceChip(
                        label: Text(_labelForDateRange(r)),
                        selected: _dateFilter == r,
                        onSelected: (_) {
                          setState(() => _dateFilter = r);
                          Navigator.pop(ctx);
                        },
                      ),
                    )
                    .toList(),
              ),
              const SizedBox(height: 8),
              SizedBox(
                width: double.infinity,
                child: OutlinedButton.icon(
                  icon: const Icon(Icons.calendar_today, size: 18),
                  label: const Text('Custom Range…'),
                  onPressed: () async {
                    Navigator.pop(ctx);
                    final range = await showDateRangePicker(
                      context: context,
                      firstDate: DateTime(2020),
                      lastDate: DateTime(2030),
                      initialDateRange: _customDateRange,
                    );
                    if (range != null) {
                      setState(() {
                        _customDateRange = range;
                        _dateFilter = _DateRange.custom;
                      });
                    }
                  },
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildDateFilterChip() {
    return Container(
      color: Theme.of(context)
          .colorScheme
          .primaryContainer
          .withValues(alpha: 0.4),
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
      child: Row(
        children: [
          Icon(Icons.date_range,
              size: 16, color: Theme.of(context).colorScheme.primary),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              _dateFilterLabel,
              style: Theme.of(context).textTheme.bodySmall?.copyWith(
                    color: Theme.of(context).colorScheme.primary,
                  ),
            ),
          ),
          TextButton(
            onPressed: () => setState(() {
              _dateFilter = _DateRange.all;
              _customDateRange = null;
            }),
            style: TextButton.styleFrom(
              padding: const EdgeInsets.symmetric(horizontal: 8),
              minimumSize: Size.zero,
              tapTargetSize: MaterialTapTargetSize.shrinkWrap,
            ),
            child: const Text('Clear', style: TextStyle(fontSize: 12)),
          ),
        ],
      ),
    );
  }

  Widget _buildBillAccountFilterRow(List<Bill> allBills) {
    final accountsInBills = _accountCache.values
        .where((a) => allBills.any((b) => b.accountId == a.id))
        .toList();
    if (accountsInBills.isEmpty) return const SizedBox.shrink();

    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      padding: const EdgeInsets.fromLTRB(8, 4, 8, 0),
      child: Row(
        children: [
          if (_filterAccount != null)
            Padding(
              padding: const EdgeInsets.only(right: 6),
              child: ActionChip(
                label: const Text('Clear'),
                visualDensity: VisualDensity.compact,
                onPressed: () => setState(() => _filterAccount = null),
              ),
            ),
          ...accountsInBills.map((account) {
            final selected = _filterAccount?.id == account.id;
            final color = Color(account.color);
            return Padding(
              padding: const EdgeInsets.only(right: 6),
              child: FilterChip(
                avatar: Icon(
                  IconPicker.getIcon(account.iconKey),
                  size: 14,
                  color: selected ? Colors.white : color,
                ),
                label: Text(
                  account.name,
                  style: TextStyle(
                    fontSize: 12,
                    color: selected
                        ? Colors.white
                        : Theme.of(context).textTheme.bodyMedium?.color,
                  ),
                ),
                selected: selected,
                selectedColor: color,
                checkmarkColor: Colors.white,
                visualDensity: VisualDensity.compact,
                onSelected: (_) => setState(() {
                  _filterAccount = selected ? null : account;
                }),
              ),
            );
          }),
        ],
      ),
    );
  }

  Widget _buildSearchBar() {
    return AnimatedSize(
      duration: const Duration(milliseconds: 220),
      curve: Curves.easeInOut,
      alignment: Alignment.topCenter,
      child: _searchActive
          ? Padding(
              padding: const EdgeInsets.fromLTRB(8, 6, 8, 4),
              child: TextField(
                controller: _searchController,
                autofocus: true,
                onChanged: (_) => setState(() {}),
                decoration: InputDecoration(
                  hintText: 'Search bills…',
                  prefixIcon: const Icon(Icons.search, size: 20),
                  suffixIcon: _searchController.text.isNotEmpty
                      ? IconButton(
                          icon: const Icon(Icons.close, size: 18),
                          onPressed: () {
                            _searchController.clear();
                            setState(() {});
                          },
                        )
                      : null,
                  filled: true,
                  fillColor: Theme.of(context).colorScheme.surfaceContainerHighest,
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12),
                    borderSide: BorderSide.none,
                  ),
                  contentPadding: const EdgeInsets.symmetric(vertical: 0),
                ),
              ),
            )
          : const SizedBox.shrink(),
    );
  }

  Widget _buildBillsList(List<Bill> bills, BillStatus filterStatus) {
    if (bills.isEmpty) {
      return Center(
        child: Container(
          margin: const EdgeInsets.all(24),
          padding: const EdgeInsets.all(24),
          decoration: BoxDecoration(
            color: LifeFlowScreenTheme.bills(context).card,
            borderRadius: BorderRadius.circular(LifeFlowTheme.radius),
            border: Border.all(color: Theme.of(context).dividerColor, width: 1),
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(
                _getStatusIcon(filterStatus),
                size: 52,
                color: Theme.of(context).textTheme.bodySmall?.color,
              ),
              const SizedBox(height: 12),
              Text(
                _getEmptyMessage(filterStatus),
                style: Theme.of(context).textTheme.bodyMedium,
              ),
            ],
          ),
        ),
      );
    }

    return RefreshIndicator(
      onRefresh: () => ref.read(billsProvider.notifier).loadData(),
      child: ListView.builder(
        padding: const EdgeInsets.all(8),
        physics: const AlwaysScrollableScrollPhysics(),
        itemCount: bills.length,
        itemBuilder: (context, index) {
          final bill = bills[index];

          return Padding(
            padding: const EdgeInsets.only(bottom: 4),
            child: SwipeableListItem(
              itemName: bill.name,
              onDelete: () {
                HapticFeedback.mediumImpact();
                _deleteBill(bill.id);
              },
              child: _buildBillCard(bill),
            ),
          );
        },
      ),
    );
  }

  Widget _buildPaidBillsList(List<Bill> paidBills) {
    if (paidBills.isEmpty) {
      return Center(
        child: Container(
          margin: const EdgeInsets.all(24),
          padding: const EdgeInsets.all(24),
          decoration: BoxDecoration(
            color: LifeFlowScreenTheme.bills(context).card,
            borderRadius: BorderRadius.circular(LifeFlowTheme.radius),
            border: Border.all(color: Theme.of(context).dividerColor, width: 1),
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(
                Icons.check_circle,
                size: 52,
                color: Theme.of(context).textTheme.bodySmall?.color,
              ),
              const SizedBox(height: 12),
              Text(
                'No payment history',
                style: Theme.of(context).textTheme.bodyMedium,
              ),
            ],
          ),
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
            ..iconKey = 'help_outline'
            ..type = CategoryType.money
            ..isCustom = false
            ..isFavorite = false
            ..createdAt = DateTime(2000)
            ..updatedAt = DateTime(2000)
            ..isCustom = false,
    );

    final paidColor = Theme.of(context).brightness == Brightness.dark
        ? LifeFlowPalette.darkSuccess
        : LifeFlowPalette.lightSuccess;

    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
      decoration: BoxDecoration(
        color: LifeFlowScreenTheme.bills(context).card,
        borderRadius: BorderRadius.circular(LifeFlowTheme.radius),
        border: Border.all(color: Theme.of(context).dividerColor, width: 1),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 
              Theme.of(context).brightness == Brightness.dark ? 0.10 : 0.03,
            ),
            blurRadius: 14,
            offset: const Offset(0, 6),
          ),
        ],
      ),
      child: InkWell(
        onTap: () => _showBillDetails(bill),
        onLongPress: () => _showDeleteDialog(bill),
        borderRadius: BorderRadius.circular(LifeFlowTheme.radius),
        child: Padding(
          padding: const EdgeInsets.all(14),
          child: Row(
            children: [
              Container(
                width: 46,
                height: 46,
                decoration: BoxDecoration(
                  color: paidColor.withValues(alpha: 0.14),
                  borderRadius: BorderRadius.circular(14),
                ),
                child: Icon(
                  _getCategoryIcon(category.iconKey),
                  color: paidColor,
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
                      style: Theme.of(context).textTheme.labelLarge,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                    const SizedBox(height: 2),
                    Text(
                      category.name,
                      style: Theme.of(context).textTheme.bodySmall,
                    ),
                    const SizedBox(height: 6),
                    Row(
                      children: [
                        Icon(Icons.check_circle, size: 12, color: paidColor),
                        const SizedBox(width: 4),
                        Expanded(
                          child: Text(
                            'Paid: ${bill.lastPaidAt != null ? _formatDate(bill.lastPaidAt!) : "Recently"}',
                            style: Theme.of(
                              context,
                            ).textTheme.bodySmall?.copyWith(color: paidColor),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 12),
              Column(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      _buildCurrencySymbol(bill.currency, false),
                      const SizedBox(width: 4),
                      Text(
                        Currencies.fromCode(
                          bill.currency,
                        ).format(bill.amount, showSymbol: false),
                        style: Theme.of(context).textTheme.labelLarge?.copyWith(
                          color: paidColor,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ],
                  ),
                  if (bill.currency != CurrencyService.instance.code)
                    Text(
                      bill.currency,
                      style: TextStyle(
                        fontSize: 10,
                        color: paidColor.withValues(alpha: 0.7),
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
            ..iconKey = 'help_outline'
            ..type = CategoryType.money
            ..isCustom = false
            ..isFavorite = false
            ..createdAt = DateTime(2000)
            ..updatedAt = DateTime(2000)
            ..isCustom = false,
    );

    final isOverdue = bill.status == BillStatus.overdue;
    final isPaid = bill.status == BillStatus.paid;
    final daysUntilDue = bill.nextDueDate.difference(DateTime.now()).inDays;

    final accentColor = isOverdue
        ? Theme.of(context).colorScheme.error
        : isPaid
        ? (Theme.of(context).brightness == Brightness.dark
              ? LifeFlowPalette.darkSuccess
              : LifeFlowPalette.lightSuccess)
        : (Theme.of(context).brightness == Brightness.dark
              ? LifeFlowPalette.darkWarning
              : LifeFlowPalette.lightWarning);

    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
      decoration: BoxDecoration(
        color: LifeFlowScreenTheme.bills(context).card,
        borderRadius: BorderRadius.circular(LifeFlowTheme.radius),
        border: Border.all(color: Theme.of(context).dividerColor, width: 1),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 
              Theme.of(context).brightness == Brightness.dark ? 0.10 : 0.03,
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
            Container(width: 4, height: 110, color: accentColor),
            Expanded(
              child: InkWell(
                onTap: () => _showBillDetails(bill),
                onLongPress: () => _showDeleteDialog(bill),
                child: Padding(
                  padding: const EdgeInsets.all(14),
                  child: Row(
                    children: [
                      Container(
                        width: 46,
                        height: 46,
                        decoration: BoxDecoration(
                          color: accentColor.withValues(alpha: 0.14),
                          borderRadius: BorderRadius.circular(14),
                        ),
                        child: Icon(
                          _getCategoryIcon(category.iconKey),
                          color: accentColor,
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
                              style: Theme.of(context).textTheme.labelLarge
                                  ?.copyWith(
                                    decoration: isPaid
                                        ? TextDecoration.lineThrough
                                        : null,
                                  ),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                            const SizedBox(height: 4),
                            Text(
                              category.name,
                              style: Theme.of(context).textTheme.bodySmall,
                            ),
                            if (bill.accountId != null &&
                                _accountCache[bill.accountId] != null) ...[
                              const SizedBox(height: 3),
                              Row(
                                children: [
                                  Icon(
                                    IconPicker.getIcon(
                                      _accountCache[bill.accountId]!.iconKey,
                                    ),
                                    size: 10,
                                    color: Color(
                                      _accountCache[bill.accountId]!.color,
                                    ).withValues(alpha: 0.85),
                                  ),
                                  const SizedBox(width: 3),
                                  Text(
                                    _accountCache[bill.accountId]!.name,
                                    style: Theme.of(context)
                                        .textTheme
                                        .bodySmall
                                        ?.copyWith(
                                          fontSize: 10,
                                          color: Color(
                                            _accountCache[bill.accountId]!
                                                .color,
                                          ).withValues(alpha: 0.85),
                                        ),
                                  ),
                                ],
                              ),
                            ],
                            const SizedBox(height: 6),
                            Row(
                              children: [
                                Icon(
                                  Icons.calendar_today,
                                  size: 12,
                                  color: isOverdue
                                      ? accentColor
                                      : Theme.of(
                                          context,
                                        ).textTheme.bodySmall?.color,
                                ),
                                const SizedBox(width: 4),
                                Expanded(
                                  child: Text(
                                    isPaid && bill.lastPaidAt != null
                                        ? 'Paid: ${_formatDate(bill.lastPaidAt!)}'
                                        : 'Due: ${_formatDate(bill.nextDueDate)}',
                                    style: Theme.of(context).textTheme.bodySmall
                                        ?.copyWith(
                                          color: isOverdue ? accentColor : null,
                                        ),
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                  ),
                                ),
                                if (!isPaid && daysUntilDue >= 0) ...[
                                  const SizedBox(width: 4),
                                  Text(
                                    '($daysUntilDue ${daysUntilDue == 1 ? 'day' : 'days'})',
                                    style: Theme.of(context).textTheme.bodySmall
                                        ?.copyWith(
                                          color: daysUntilDue <= 3
                                              ? accentColor
                                              : Theme.of(
                                                  context,
                                                ).textTheme.bodySmall?.color,
                                        ),
                                  ),
                                ],
                              ],
                            ),
                            if (bill.recurrence != BillRecurrence.oneTime)
                              Padding(
                                padding: const EdgeInsets.only(top: 6),
                                child: Container(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 8,
                                    vertical: 3,
                                  ),
                                  decoration: BoxDecoration(
                                    color: Theme.of(
                                      context,
                                    ).colorScheme.primary.withValues(alpha: 0.10),
                                    borderRadius: BorderRadius.circular(999),
                                  ),
                                  child: Text(
                                    _getRecurrenceShortName(bill.recurrence),
                                    style: Theme.of(context).textTheme.bodySmall
                                        ?.copyWith(
                                          color: Theme.of(
                                            context,
                                          ).colorScheme.primary,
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
                          Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              _buildCurrencySymbol(bill.currency, false),
                              const SizedBox(width: 4),
                              Text(
                                Currencies.fromCode(
                                  bill.currency,
                                ).format(bill.amount, showSymbol: false),
                                style: Theme.of(context).textTheme.labelLarge
                                    ?.copyWith(
                                      color: accentColor,
                                      fontWeight: FontWeight.w700,
                                    ),
                              ),
                            ],
                          ),
                          if (bill.currency != CurrencyService.instance.code)
                            Text(
                              bill.currency,
                              style: TextStyle(
                                fontSize: 10,
                                color: accentColor.withValues(alpha: 0.7),
                              ),
                            ),
                          if (!isPaid)
                            TextButton(
                              onPressed: () {
                                HapticFeedback.mediumImpact();
                                _showMarkAsPaidDialog(bill);
                              },
                              style: TextButton.styleFrom(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 8,
                                ),
                                minimumSize: const Size(50, 28),
                                tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                                foregroundColor: accentColor,
                              ),
                              child: const Text(
                                'Pay',
                                style: TextStyle(fontSize: 11),
                              ),
                            ),
                        ],
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _deleteBill(int id) async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Delete Bill'),
        content: const Text('Are you sure you want to delete this bill?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            style: TextButton.styleFrom(
              foregroundColor: Theme.of(context).colorScheme.error,
            ),
            child: const Text('Delete'),
          ),
        ],
      ),
    );

    if (confirm == true) {
      await ref.read(billsProvider.notifier).deleteBill(id);
    }
  }

  void _showMarkAsPaidDialog(Bill bill) async {
    // First show confirmation
    final shouldMarkPaid = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Mark as Paid'),
        content: Text(
          'Mark "${bill.name}" as paid?\n\n'
          'Amount: ${Currencies.fromCode(bill.currency).format(bill.amount)}',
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
            child: Text(
              'Delete',
              style: TextStyle(color: Theme.of(context).colorScheme.error),
            ),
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
            ..iconKey = 'help_outline'
            ..type = CategoryType.money
            ..isCustom = false
            ..isFavorite = false
            ..createdAt = DateTime(2000)
            ..updatedAt = DateTime(2000)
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
                  style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                    fontWeight: FontWeight.w700,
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
                  value: Currencies.fromCode(bill.currency).format(bill.amount),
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
                          HapticFeedback.mediumImpact();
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
                        foregroundColor:
                            Theme.of(context).brightness == Brightness.dark
                            ? LifeFlowPalette.darkWarning
                            : LifeFlowPalette.lightWarning,
                      ),
                    ),
                  )
                else
                  SizedBox(
                    width: double.infinity,
                    child: FilledButton.icon(
                      onPressed: () {
                        HapticFeedback.mediumImpact();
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

  Widget _buildCurrencySymbol(String currencyCode, bool isOverdue) {
    final currency = Currencies.fromCode(currencyCode);
    final isDark = Theme.of(context).brightness == Brightness.dark;

    // Use red/orange for overdue, primary for normal
    final color = isOverdue
        ? (isDark ? LifeFlowPalette.darkDanger : LifeFlowPalette.lightDanger)
        : (isDark ? LifeFlowPalette.darkWarning : LifeFlowPalette.lightWarning);

    if (currency.pngAsset != null) {
      return Image.asset(
        currency.pngAsset!,
        width: 14,
        height: 14,
        color: color,
        colorBlendMode: BlendMode.srcIn,
      );
    } else {
      return Text(
        currency.symbol,
        style: TextStyle(
          fontSize: 14,
          fontWeight: FontWeight.bold,
          color: color,
        ),
      );
    }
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
      padding: const EdgeInsets.symmetric(vertical: 10),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(
            icon,
            size: 20,
            color: Theme.of(context).textTheme.bodySmall?.color,
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(label, style: Theme.of(context).textTheme.bodySmall),
                const SizedBox(height: 4),
                Text(
                  value,
                  style: Theme.of(
                    context,
                  ).textTheme.bodyLarge?.copyWith(fontWeight: FontWeight.w600),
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
