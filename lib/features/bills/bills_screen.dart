import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import 'package:lifeflow/app/theme/lifeflow_theme.dart';
import 'package:lifeflow/core/widgets/module_header.dart';
import 'package:lifeflow/core/widgets/module_tab_bar.dart';
import 'package:lifeflow/core/widgets/sheet_actions.dart';
import 'package:lifeflow/data/models/category.dart';
import 'package:lifeflow/data/models/currency_model.dart';
import 'package:lifeflow/services/currency_service.dart';

import '../../core/utils/category_colors.dart';
import '../../core/widgets/floating_nav_bar.dart';
import '../../core/widgets/icon_picker.dart';
import '../../core/widgets/lifeflow_fab.dart';
import '../../core/widgets/motion.dart';
import '../../core/widgets/skeleton_widgets.dart';
import '../../core/widgets/swipeable_widgets.dart';
import '../../data/models/account.dart';
import '../../data/models/bill.dart';
import '../../data/repositories/account_repository.dart';
import '../../services/automation/bill_to_money_automation.dart';
import '../dashboard/dashboard_conroller.dart';
import '../money/widgets/money_list_parts.dart' show DetailInfoCard;
import 'add_edit_bill_screen.dart';
import 'bill_schedule.dart';
import 'bills_controller.dart';
import 'widgets/bill_parts.dart';

enum _DateRange { all, today, week, month, lastMonth, custom }

enum _BillsTab { upcoming, overdue, paid }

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

  Future<void> _reload() async {
    await ref.read(billsProvider.notifier).loadData();
    ref.read(dashboardProvider.notifier).loadDashboard();
  }

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(billsProvider);
    final colors = LifeFlowScreenTheme.bills(context);
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final amber = isDark
        ? LifeFlowPalette.darkWarning
        : LifeFlowPalette.lightWarning;

    final query = _searchController.text.toLowerCase().trim();
    List<Bill> filterBills(List<Bill> bills, {bool usePaidDate = false}) {
      return bills.where((b) {
        if (_filterAccount != null && b.accountId != _filterAccount!.id) {
          return false;
        }
        if (query.isNotEmpty) {
          final nameMatch = b.name.toLowerCase().contains(query);
          final amountMatch = b.amount.toString().contains(query);
          final cat = state.categories
              .where((c) => c.id == b.categoryId)
              .firstOrNull;
          final catMatch = cat?.name.toLowerCase().contains(query) ?? false;
          if (!nameMatch && !amountMatch && !catMatch) return false;
        }
        return _inDateRange(usePaidDate ? b.lastPaidAt : b.nextDueDate);
      }).toList();
    }

    final filteredUpcoming = filterBills(state.upcomingBills);
    final filteredOverdue = filterBills(state.overdueBills);
    final filteredPaid = filterBills(state.paidBills, usePaidDate: true);

    return Scaffold(
      resizeToAvoidBottomInset: false,
      backgroundColor: colors.body,
      appBar: AppBar(
        backgroundColor: colors.header,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        scrolledUnderElevation: 0,
        toolbarHeight: kModuleToolbarHeight,
        titleSpacing: 16,
        title: ModuleTitle(
          icon: Icons.receipt_long_rounded,
          color: amber,
          title: 'Bills & Payments',
          subtitle: 'Track payments & due dates',
        ),
        actions: [
          HeaderAction(
            icon: Icons.date_range_rounded,
            tooltip: 'Filter by date',
            active: _dateFilter != _DateRange.all,
            onPressed: () => _showDateFilterSheet(context),
          ),
          HeaderAction(
            icon: _searchActive
                ? Icons.search_off_rounded
                : Icons.search_rounded,
            tooltip: 'Search bills',
            active: _searchActive,
            onPressed: () => setState(() {
              _searchActive = !_searchActive;
              if (!_searchActive) _searchController.clear();
            }),
          ),
          const SizedBox(width: 10),
        ],
        bottom: ModuleTabBar(
          controller: _tabController,
          tabs: [
            ModuleTab(
              icon: Icons.schedule_rounded,
              label: 'Upcoming',
              count: state.upcomingBills.length,
              color: amber,
            ),
            ModuleTab(
              icon: Icons.warning_amber_rounded,
              label: 'Overdue',
              count: state.overdueBills.length,
              color: billToneColor(context, BillTone.late),
            ),
            ModuleTab(
              icon: Icons.task_alt_rounded,
              label: 'Paid',
              color: billToneColor(context, BillTone.paid),
            ),
          ],
        ),
      ),
      body: state.isLoading
          ? const SkeletonBillsContent()
          : TabBarView(
              controller: _tabController,
              children: [
                _buildTab(_BillsTab.upcoming, filteredUpcoming, state),
                _buildTab(_BillsTab.overdue, filteredOverdue, state),
                _buildTab(_BillsTab.paid, filteredPaid, state),
              ],
            ),
      floatingActionButtonLocation: NavBarInset.fabLocation(context),
      floatingActionButton: LifeFlowFab(
        icon: Icons.add,
        label: 'Add Bill',
        onPressed: _addBill,
      ),
    );
  }

  Future<void> _addBill() async {
    final result = await Navigator.push(
      context,
      MaterialPageRoute(builder: (context) => const AddEditBillScreen()),
    );
    if (result == true) _reload();
  }

  Future<void> _editBill(Bill bill) async {
    final result = await Navigator.push(
      context,
      MaterialPageRoute(builder: (context) => AddEditBillScreen(bill: bill)),
    );
    if (result == true) _reload();
  }

  // ─── Tabs ─────────────────────────────────────────────────────────────

  Widget _buildTab(_BillsTab tab, List<Bill> bills, BillsState state) {
    final colors = LifeFlowScreenTheme.bills(context);
    final now = DateTime.now();
    final query = _searchController.text.trim();
    final searching = query.isNotEmpty;

    final groups = switch (tab) {
      _BillsTab.upcoming => groupUpcomingBills(bills, now),
      _BillsTab.overdue => groupOverdueBills(bills, now),
      _BillsTab.paid => groupPaidBills(bills),
    };

    final header = <Widget>[
      if (!searching)
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 4, 16, 0),
          child: EntranceMotion(
            style: EntranceStyle.flip,
            child: _buildHero(tab, bills, state, now),
          ),
        ),
      _buildSearchBar(),
      if (_dateFilter != _DateRange.all) _buildDateFilterChip(),
      _buildBillAccountFilterRow(state.bills),
      const SizedBox(height: 10),
    ];

    return RefreshIndicator(
      onRefresh: _reload,
      child: CustomScrollView(
        key: PageStorageKey<String>('bills_${tab.name}'),
        physics: const AlwaysScrollableScrollPhysics(),
        slivers: [
          SliverList(delegate: SliverChildListDelegate(header)),
          if (bills.isEmpty)
            SliverFillRemaining(
              hasScrollBody: false,
              child: Center(child: _buildEmpty(tab, query)),
            )
          else
            SliverPadding(
              padding: EdgeInsets.fromLTRB(
                16,
                0,
                16,
                24 + navListBottomSpace(context),
              ),
              sliver: SliverList.builder(
                itemCount: groups.length,
                itemBuilder: (context, index) {
                  final (title, list) = groups[index];
                  return Padding(
                    padding: const EdgeInsets.only(bottom: 12),
                    child: EntranceMotion(
                      index: index.clamp(0, 4),
                      child: BillGroupCard(
                        title: title,
                        bills: list,
                        colors: colors,
                        totalColor: switch (tab) {
                          _BillsTab.upcoming => null,
                          _BillsTab.overdue => billToneColor(
                            context,
                            BillTone.late,
                          ),
                          _BillsTab.paid => billToneColor(
                            context,
                            BillTone.paid,
                          ),
                        },
                        rowBuilder: (b) => tab == _BillsTab.paid
                            ? _buildBillRow(b, state, now)
                            : SwipeableListItem(
                                itemName: b.name,
                                onDelete: () {
                                  HapticFeedback.mediumImpact();
                                  _deleteBill(b.id);
                                },
                                child: _buildBillRow(b, state, now),
                              ),
                      ),
                    ),
                  );
                },
              ),
            ),
        ],
      ),
    );
  }

  Widget _buildHero(
    _BillsTab tab,
    List<Bill> bills,
    BillsState state,
    DateTime now,
  ) {
    final colors = LifeFlowScreenTheme.bills(context);
    final code = CurrencyService.instance.code;
    final others = bills.where((b) => b.currency != code).length;
    final otherNote = others == 0 ? null : '+$others in other currencies';
    String plural(int n, String one, String many) =>
        '$n ${n == 1 ? one : many}';

    switch (tab) {
      case _BillsTab.upcoming:
        final thisWeek = bills
            .where((b) => billDaysUntil(b.nextDueDate, now) <= 7)
            .length;
        final next = bills.firstOrNull;
        return BillsHero(
          label: 'To pay',
          total: billsTotal(bills, code),
          currencyCode: code,
          tone: billToneColor(context, BillTone.soon),
          colors: colors,
          facts: [
            plural(bills.length, 'bill', 'bills'),
            otherNote ?? '$thisWeek due this week',
          ],
          footerIcon: Icons.arrow_forward_rounded,
          footer: next == null
              ? null
              : 'Next: ${next.name} · ${billDueLabel(next, now).$1}',
        );
      case _BillsTab.overdue:
        final oldest = bills.firstOrNull;
        final lateDays = oldest == null
            ? 0
            : -billDaysUntil(oldest.nextDueDate, now);
        return BillsHero(
          label: 'Overdue total',
          total: billsTotal(bills, code),
          currencyCode: code,
          tone: billToneColor(context, BillTone.late),
          colors: colors,
          facts: [
            plural(bills.length, 'bill', 'bills'),
            otherNote ??
                (oldest == null
                    ? 'All on time'
                    : 'oldest ${plural(lateDays, 'day', 'days')} late'),
          ],
          footerIcon: oldest == null ? null : Icons.priority_high_rounded,
          footer: oldest == null
              ? null
              : 'Pay ${oldest.name} first · tap ✓ when done',
        );
      case _BillsTab.paid:
        // Every payment this month, including repeating bills.
        final paidThisMonth = state.paidBills.where((b) {
          final p = b.lastPaidAt;
          return p != null && p.year == now.year && p.month == now.month;
        }).toList();
        return BillsHero(
          label: 'Paid in ${DateFormat('MMMM').format(now)}',
          total: billsTotal(paidThisMonth, code),
          currencyCode: code,
          tone: billToneColor(context, BillTone.paid),
          colors: colors,
          facts: [
            plural(paidThisMonth.length, 'payment', 'payments'),
            ?otherNote,
          ],
        );
    }
  }

  Widget _buildEmpty(_BillsTab tab, String query) {
    if (query.isNotEmpty) {
      return BillsEmptyState(
        icon: Icons.search_off_rounded,
        tone: LifeFlowPalette.brandEndOf(context),
        title: 'No results for "$query"',
        message: 'Try a bill name, a category or an amount.',
      );
    }
    switch (tab) {
      case _BillsTab.upcoming:
        return BillsEmptyState(
          icon: Icons.event_available_rounded,
          tone: billToneColor(context, BillTone.soon),
          title: 'No bills coming up',
          message: 'Add rent, utilities or subscriptions to get reminded.',
          onAdd: _addBill,
        );
      case _BillsTab.overdue:
        return BillsEmptyState(
          icon: Icons.verified_rounded,
          tone: billToneColor(context, BillTone.paid),
          title: 'Nothing overdue',
          message: 'Every bill is on time. Nice work!',
        );
      case _BillsTab.paid:
        return BillsEmptyState(
          icon: Icons.task_alt_rounded,
          tone: billToneColor(context, BillTone.paid),
          title: 'No payment history',
          message: 'Every bill you mark as paid shows up here.',
        );
    }
  }

  Bill _realBill(Bill bill, BillsState state) =>
      state.bills.where((b) => b.id == bill.id).firstOrNull ?? bill;

  Category? _categoryOf(Bill bill, BillsState state) =>
      state.categories.where((c) => c.id == bill.categoryId).firstOrNull;

  Color _categoryColor(Bill bill, Category? category) =>
      categoryColorFor(id: bill.categoryId, colorValue: category?.colorValue);

  Widget _buildBillRow(Bill bill, BillsState state, DateTime now) {
    final category = _categoryOf(bill, state);
    final account = bill.accountId == null
        ? null
        : _accountCache[bill.accountId];
    final isPaid = bill.status == BillStatus.paid;
    return BillRow(
      bill: bill,
      now: now,
      background: LifeFlowScreenTheme.bills(context).card,
      categoryName: category?.name ?? 'Unknown',
      categoryIcon: IconPicker.getIcon(category?.iconKey ?? 'receipt'),
      categoryColor: _categoryColor(bill, category),
      accountName: account?.name,
      accountColor: account == null ? null : Color(account.color),
      showCurrencyCode: bill.currency != CurrencyService.instance.code,
      // Paid-tab rows are copies (one per payment): open the real bill.
      onTap: () => isPaid
          ? _showBillDetails(_realBill(bill, state), payment: bill)
          : _showBillDetails(bill),
      onLongPress: () {
        HapticFeedback.mediumImpact();
        _editBill(_realBill(bill, state));
      },
      onPay: isPaid ? null : () => _showMarkAsPaidDialog(bill),
    );
  }

  // ─── Filters ──────────────────────────────────────────────────────────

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
    if (_dateFilter == _DateRange.custom) {
      final r = _customDateRange;
      if (r == null) return 'Custom';
      return '${_shortDate(r.start)} – ${_shortDate(r.end)}';
    }
    return _labelForDateRange(_dateFilter);
  }

  String _labelForDateRange(_DateRange r) {
    switch (r) {
      case _DateRange.all:
        return 'All time';
      case _DateRange.today:
        return 'Today';
      case _DateRange.week:
        return 'This week';
      case _DateRange.month:
        return 'This month';
      case _DateRange.lastMonth:
        return 'Last month';
      case _DateRange.custom:
        return 'Custom';
    }
  }

  String _shortDate(DateTime d) => DateFormat('d MMM y').format(d);

  void _showDateFilterSheet(BuildContext context) {
    final brand = LifeFlowPalette.brandEndOf(context);
    showModalBottomSheet(
      context: context,
      showDragHandle: true,
      backgroundColor: LifeFlowScreenTheme.bills(context).card,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (ctx) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 0, 20, 16),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                'Show bills due in',
                style: Theme.of(
                  context,
                ).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w800),
              ),
              const SizedBox(height: 4),
              Text(
                'Paid bills use the date they were paid.',
                style: Theme.of(context).textTheme.bodySmall,
              ),
              const SizedBox(height: 14),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  for (final r in _DateRange.values.where(
                    (r) => r != _DateRange.custom,
                  ))
                    ChoiceChip(
                      label: Text(_labelForDateRange(r)),
                      selected: _dateFilter == r,
                      showCheckmark: false,
                      selectedColor: brand.withValues(alpha: 0.16),
                      labelStyle: TextStyle(
                        fontWeight: _dateFilter == r
                            ? FontWeight.w800
                            : FontWeight.w500,
                        color: _dateFilter == r ? brand : null,
                      ),
                      onSelected: (_) {
                        HapticFeedback.selectionClick();
                        setState(() => _dateFilter = r);
                        Navigator.pop(ctx);
                      },
                    ),
                ],
              ),
              const SizedBox(height: 14),
              OutlinedButton.icon(
                icon: const Icon(Icons.edit_calendar_rounded, size: 18),
                label: const Text('Pick dates…'),
                onPressed: () async {
                  Navigator.pop(ctx);
                  final range = await showDateRangePicker(
                    context: context,
                    firstDate: DateTime(2020),
                    lastDate: DateTime(2035),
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
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildDateFilterChip() {
    final brand = LifeFlowPalette.brandEndOf(context);
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 10, 16, 0),
      child: Container(
        padding: const EdgeInsets.fromLTRB(12, 4, 4, 4),
        decoration: BoxDecoration(
          color: brand.withValues(alpha: 0.08),
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: brand.withValues(alpha: 0.25)),
        ),
        child: Row(
          children: [
            Icon(Icons.date_range_rounded, size: 16, color: brand),
            const SizedBox(width: 8),
            Expanded(
              child: Text(
                'Showing: $_dateFilterLabel',
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: Theme.of(context).textTheme.bodySmall?.copyWith(
                  color: brand,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
            TextButton(
              onPressed: () => setState(() {
                _dateFilter = _DateRange.all;
                _customDateRange = null;
              }),
              style: TextButton.styleFrom(
                visualDensity: VisualDensity.compact,
                padding: const EdgeInsets.symmetric(horizontal: 8),
              ),
              child: const Text('Clear'),
            ),
          ],
        ),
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
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 0),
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
    final colors = LifeFlowScreenTheme.bills(context);
    return AnimatedSize(
      duration: const Duration(milliseconds: 220),
      curve: Curves.easeInOut,
      alignment: Alignment.topCenter,
      child: _searchActive
          ? Padding(
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 0),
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
                  fillColor: colors.card,
                  contentPadding: const EdgeInsets.symmetric(vertical: 8),
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12),
                    borderSide: BorderSide(
                      color: Theme.of(context).dividerColor,
                    ),
                  ),
                  enabledBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12),
                    borderSide: BorderSide(
                      color: Theme.of(context).dividerColor,
                    ),
                  ),
                  focusedBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12),
                    borderSide: BorderSide(
                      color: Theme.of(context).colorScheme.primary,
                    ),
                  ),
                ),
              ),
            )
          : const SizedBox.shrink(),
    );
  }

  // ─── Actions ──────────────────────────────────────────────────────────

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
      ref.read(dashboardProvider.notifier).loadDashboard();
    }
  }

  void _showDeleteDialog(Bill bill) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Delete Bill'),
        content: Text(
          'Are you sure you want to delete "${bill.name}"?'
          '${bill.recurrence == BillRecurrence.oneTime ? '' : '\n\nThe bill and all its payments are deleted. To take back one payment, use Mark unpaid.'}',
        ),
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

  void _showMarkAsUnpaidDialog(Bill bill) {
    final recurring = bill.recurrence != BillRecurrence.oneTime;
    final undoDate = DateFormat(
      'd MMM y',
    ).format(previousBillDueDate(bill.nextDueDate, bill.recurrence));
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(recurring ? 'Undo last payment' : 'Mark as Unpaid'),
        content: Text(
          recurring
              ? 'Undo the last payment of "${bill.name}"?\n\n'
                    'It goes back to due $undoDate.'
              : 'Mark "${bill.name}" as unpaid?\n\n'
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
            child: Text(recurring ? 'Undo payment' : 'Mark as Unpaid'),
          ),
        ],
      ),
    );
  }

  /// Mark one payment from the Paid tab as unpaid. [payment] is its row.
  void _showUndoPaymentDialog(Bill bill, Bill payment) {
    final history = bill.payments;
    final latest = history.isEmpty || history.last.paidAt == payment.lastPaidAt;
    final recurring = bill.recurrence != BillRecurrence.oneTime;
    final forDate = DateFormat('d MMM y').format(payment.nextDueDate);
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Mark as unpaid'),
        content: Text(
          !recurring
              ? 'Mark "${bill.name}" as unpaid?\n\n'
                    'It goes back to the bills to pay.'
              : latest
              ? 'Mark the $forDate payment of "${bill.name}" as unpaid?\n\n'
                    'The bill goes back to due $forDate.'
              : 'Remove the $forDate payment of "${bill.name}" from the '
                    'history?\n\nLater payments stay, so the next due date '
                    'does not change.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () {
              ref
                  .read(billsProvider.notifier)
                  .removePayment(bill.id, payment.lastPaidAt);
              ref.read(dashboardProvider.notifier).loadDashboard();
              Navigator.pop(context);
            },
            style: FilledButton.styleFrom(
              backgroundColor: Theme.of(context).brightness == Brightness.dark
                  ? LifeFlowPalette.darkWarning
                  : LifeFlowPalette.lightWarning,
            ),
            child: Text(latest ? 'Mark as unpaid' : 'Remove payment'),
          ),
        ],
      ),
    );
  }

  void _showMarkAsPaidDialog(Bill bill) async {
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

    await ref.read(billsProvider.notifier).markAsPaid(bill.id);
    await ref.read(dashboardProvider.notifier).loadDashboard();

    if (!mounted) return;

    // Offer to record the payment as an expense.
    final shouldCreateExpense = await BillToMoneyAutomation.instance
        .showCreateExpenseDialog(context: context, bill: bill);

    if (shouldCreateExpense && mounted) {
      await BillToMoneyAutomation.instance.createExpenseFromBill(
        context: context,
        bill: bill,
        categoryId: bill.categoryId,
      );
      if (mounted) {
        await ref.read(dashboardProvider.notifier).loadDashboard();
      }
    }
  }

  // ─── Details pop-up ───────────────────────────────────────────────────

  /// [payment]: opened from a Paid-tab row — shows that payment and offers
  /// "Mark unpaid" for it, even though a repeating bill itself is already
  /// waiting for its next due date.
  void _showBillDetails(Bill bill, {Bill? payment}) {
    final state = ref.read(billsProvider);
    final category = _categoryOf(bill, state);
    final account = bill.accountId == null
        ? null
        : _accountCache[bill.accountId];
    final isPaid = payment != null || bill.status == BillStatus.paid;
    final recurring = bill.recurrence != BillRecurrence.oneTime;
    final now = DateTime.now();
    String full(DateTime d) => DateFormat('EEE, d MMM y').format(d);
    String short(DateTime d) => DateFormat('d MMM y').format(d);
    final history = billPaymentHistory(bill);

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      backgroundColor: LifeFlowScreenTheme.bills(context).card,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (context) => DraggableScrollableSheet(
        initialChildSize: 0.66,
        minChildSize: 0.3,
        maxChildSize: 0.92,
        expand: false,
        // Details scroll; the buttons stay pinned at the bottom.
        builder: (context, scrollController) => Column(
          children: [
            Expanded(
              child: SingleChildScrollView(
                controller: scrollController,
                padding: const EdgeInsets.fromLTRB(20, 0, 20, 12),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    EntranceMotion(
                      style: EntranceStyle.pop,
                      child: BillDetailHero(
                        bill: payment ?? bill,
                        now: now,
                        categoryIcon: IconPicker.getIcon(
                          category?.iconKey ?? 'receipt',
                        ),
                        categoryColor: _categoryColor(bill, category),
                      ),
                    ),
                    const SizedBox(height: 18),
                    DetailInfoCard(
                      rows: [
                        (
                          Icons.category_outlined,
                          'Category',
                          category?.name ?? 'Unknown',
                        ),
                        if (payment != null) ...[
                          (
                            Icons.event_rounded,
                            'Payment for',
                            full(payment.nextDueDate),
                          ),
                          if (payment.lastPaidAt != null)
                            (
                              Icons.task_alt_rounded,
                              'Paid on',
                              full(payment.lastPaidAt!),
                            ),
                        ] else if (!isPaid)
                          (
                            Icons.event_rounded,
                            'Due date',
                            full(bill.nextDueDate),
                          ),
                        (
                          Icons.autorenew_rounded,
                          'Repeats',
                          [
                            billRecurrenceName(bill.recurrence),
                            ?billTimesPerYear(bill.recurrence),
                          ].join(' · '),
                        ),
                        if (recurring && !isPaid)
                          (
                            Icons.redo_rounded,
                            'After that',
                            full(
                              nextBillDueDate(
                                bill.nextDueDate,
                                bill.recurrence,
                              ),
                            ),
                          ),
                        if (account != null)
                          (Icons.credit_card_rounded, 'Pay from', account.name),
                        if (bill.currency != CurrencyService.instance.code)
                          (
                            Icons.currency_exchange_rounded,
                            'Currency',
                            '${bill.currency} · '
                                '${Currencies.fromCode(bill.currency).name}',
                          ),
                      ],
                    ),
                    if (history.isNotEmpty) ...[
                      const SizedBox(height: 18),
                      Row(
                        children: [
                          Expanded(
                            child: Text(
                              history.length == 1
                                  ? 'Payment'
                                  : 'Payments (${history.length})',
                              style: Theme.of(context).textTheme.titleSmall
                                  ?.copyWith(fontWeight: FontWeight.w800),
                            ),
                          ),
                          if (recurring)
                            TextButton.icon(
                              onPressed: () {
                                Navigator.pop(context);
                                _showMarkAsUnpaidDialog(bill);
                              },
                              icon: const Icon(Icons.undo_rounded, size: 18),
                              label: const Text('Undo last'),
                            ),
                        ],
                      ),
                      const SizedBox(height: 6),
                      DetailInfoCard(
                        rows: [
                          for (final p in history.take(12))
                            (
                              Icons.task_alt_rounded,
                              p.dueDate == null
                                  ? 'Payment'
                                  : 'For ${short(p.dueDate!)}',
                              [
                                if (p.paidAt != null)
                                  'Paid ${short(p.paidAt!)}',
                                if (p.amount != null && p.amount != bill.amount)
                                  Currencies.fromCode(
                                    bill.currency,
                                  ).format(p.amount!),
                              ].join(' · '),
                            ),
                        ],
                      ),
                    ],
                  ],
                ),
              ),
            ),
            SafeArea(
              top: false,
              child: Padding(
                padding: const EdgeInsets.fromLTRB(20, 8, 20, 12),
                child: SheetActionBar(
                  actions: [
                    SheetAction(
                      label: 'Delete',
                      icon: Icons.delete_outline_rounded,
                      destructive: true,
                      onTap: () {
                        Navigator.pop(context);
                        _showDeleteDialog(bill);
                      },
                    ),
                    SheetAction(
                      label: 'Edit',
                      icon: Icons.edit_rounded,
                      // Main action once paid; a tile while still due.
                      primary: isPaid,
                      onTap: () {
                        Navigator.pop(context);
                        _editBill(bill);
                      },
                    ),
                    if (isPaid)
                      SheetAction(
                        label: 'Mark unpaid',
                        icon: Icons.replay_rounded,
                        onTap: () {
                          Navigator.pop(context);
                          payment != null
                              ? _showUndoPaymentDialog(bill, payment)
                              : _showMarkAsUnpaidDialog(bill);
                        },
                      )
                    else
                      SheetAction(
                        label: 'Mark paid',
                        icon: Icons.check_rounded,
                        primary: true,
                        onTap: () {
                          Navigator.pop(context);
                          _showMarkAsPaidDialog(bill);
                        },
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
}
