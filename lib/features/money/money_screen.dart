import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:lifeflow/features/dashboard/dashboard_conroller.dart';
import 'package:lifeflow/features/money/recurring_transactions_tab.dart';
import 'package:lifeflow/features/recurring/add_recurring_screen.dart';
import 'package:lifeflow/services/currency_service.dart';
import 'package:lifeflow/data/models/currency_model.dart';
import '../../core/widgets/floating_nav_bar.dart';
import '../../core/widgets/lifeflow_fab.dart';
import '../../core/utils/category_allocations.dart';
import 'money_controller.dart';
import 'add_transaction_screen.dart';
import 'widgets/confirm_transaction_sheet.dart';
import '../../data/models/transaction.dart';
import 'reports_screen.dart';
import '../../core/widgets/premium_gate.dart';
import '../../core/widgets/icon_picker.dart';
import '../../data/repositories/category_repository.dart';
import '../../data/models/category.dart';
import '../../core/widgets/swipeable_widgets.dart';
import '../../core/widgets/skeleton_widgets.dart';
import '../../core/widgets/icon_picker.dart' show IconPicker;
import '../../data/models/account.dart';
import '../../data/repositories/account_repository.dart';
import 'package:flutter/services.dart';
import 'package:lifeflow/app/theme/lifeflow_theme.dart';
import '../accounts/accounts_screen.dart';
import '../navigation_intent.dart';
import 'package:lifeflow/core/widgets/module_header.dart';
import 'package:lifeflow/core/widgets/sheet_actions.dart';
import 'package:lifeflow/core/widgets/module_tab_bar.dart';
import 'package:lifeflow/core/utils/category_colors.dart';
import 'package:lifeflow/core/widgets/motion.dart';
import 'package:lifeflow/features/dashboard/widgets/currency_breakdown.dart';
import 'package:lifeflow/features/dashboard/widgets/month_switcher.dart';
import 'package:lifeflow/features/money/widgets/money_list_parts.dart';

class MoneyScreen extends ConsumerStatefulWidget {
  const MoneyScreen({super.key});

  @override
  ConsumerState<MoneyScreen> createState() => _MoneyScreenState();
}

class _MoneyScreenState extends ConsumerState<MoneyScreen>
    with SingleTickerProviderStateMixin {
  late TabController _tabController;
  final _categoryRepo = CategoryRepository();
  final _accountRepo = AccountRepository();
  Map<int, Category> _categoryCache = {};
  Map<int, Account> _accountCache = {};
  Account? _filterAccount;

  /// Set when the user taps a category row on a dashboard summary card; the
  /// transaction list is then filtered to that category until "Clear" is tapped.
  int? _filterCategoryId;

  // Search state — one controller per tab
  final _expenseSearchController = TextEditingController();
  final _incomeSearchController = TextEditingController();
  bool _expenseSearchActive = false;
  bool _incomeSearchActive = false;

  // One scroll controller per list tab, so opening search can bring the
  // (scrolling) search bar back into view.
  final _expenseScroll = ScrollController();
  final _incomeScroll = ScrollController();

  // Quick Add strip can be collapsed; the choice is remembered.
  static const _quickAddExpandedKey = 'money_quick_add_expanded';
  bool _quickAddExpanded = true;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 4, vsync: this);
    _loadCategories();
    _loadAccounts();
    _loadQuickAddPreference();

    Future.microtask(() {
      ref.read(moneyProvider.notifier).loadData();
    });
  }

  Future<void> _loadAccounts() async {
    final accounts = await _accountRepo.getAll();
    if (mounted) {
      setState(() {
        _accountCache = {for (var a in accounts) a.id: a};
      });
    }
  }

  @override
  void dispose() {
    _tabController.dispose();
    _expenseScroll.dispose();
    _incomeScroll.dispose();
    _expenseSearchController.dispose();
    _incomeSearchController.dispose();
    super.dispose();
  }

  Future<void> _loadCategories() async {
    final categories = await _categoryRepo.getAll();
    setState(() {
      _categoryCache = {for (var cat in categories) cat.id: cat};
    });
  }

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(moneyProvider);
    final colors = LifeFlowScreenTheme.money(context);

    // A dashboard summary card can ask us to open a specific inner tab,
    // optionally pre-filtered to one category.
    ref.listen<MoneyViewRequest?>(moneyViewRequestProvider, (_, request) {
      if (request == null) return;
      _tabController.animateTo(request.innerTab);
      setState(() => _filterCategoryId = request.categoryId);
    });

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
          icon: Icons.account_balance_wallet_rounded,
          color: Theme.of(context).brightness == Brightness.dark
              ? LifeFlowPalette.darkSuccess
              : LifeFlowPalette.lightSuccess,
          title: 'Money',
          subtitle: 'Income, expenses & reports',
        ),
        actions: [
          // Search only makes sense on the Expenses / Income lists.
          AnimatedBuilder(
            animation: _tabController,
            builder: (context, _) {
              final i = _tabController.index;
              if (i > 1) return const SizedBox.shrink();
              final active = i == 0
                  ? _expenseSearchActive
                  : _incomeSearchActive;
              return HeaderAction(
                icon: active ? Icons.search_off_rounded : Icons.search_rounded,
                tooltip: active ? 'Close search' : 'Search transactions',
                active: active,
                onPressed: _toggleSearch,
              );
            },
          ),
          HeaderAction(
            icon: Icons.credit_card_rounded,
            tooltip: 'My Accounts',
            onPressed: () async {
              await Navigator.push<bool>(
                context,
                MaterialPageRoute(builder: (_) => const AccountsScreen()),
              );
              ref.read(moneyProvider.notifier).loadData();
            },
          ),
          const SizedBox(width: 10),
        ],
        bottom: ModuleTabBar(
          controller: _tabController,
          tabs: [
            ModuleTab(
              icon: Icons.north_east_rounded,
              label: 'Expenses',
              count: state.expenses.length,
              color: moneyTypeColor(context, TransactionType.expense),
            ),
            ModuleTab(
              icon: Icons.south_west_rounded,
              label: 'Income',
              count: state.incomes.length,
              color: moneyTypeColor(context, TransactionType.income),
            ),
            const ModuleTab(icon: Icons.pie_chart_rounded, label: 'Reports'),
            const ModuleTab(icon: Icons.repeat_rounded, label: 'Recurring'),
          ],
        ),
      ),

      body: state.isLoading && state.transactions.isEmpty
          ? const SkeletonMoneyContent()
          : Column(
              children: [
                // Thin refresh indicator for background reloads
                if (state.isLoading)
                  const LinearProgressIndicator(minHeight: 2),

                // Month Header
                AnimatedBuilder(
                  animation: _tabController,
                  builder: (context, child) {
                    if (_tabController.index < 3) {
                      return _buildMonthHeader(state);
                    }
                    return const SizedBox.shrink();
                  },
                ),

                // Tab Content
                Expanded(
                  child: TabBarView(
                    controller: _tabController,
                    children: [
                      _buildTransactionsList(
                        state.expenses,
                        TransactionType.expense,
                      ),
                      _buildTransactionsList(
                        state.incomes,
                        TransactionType.income,
                      ),
                      const PremiumGate(
                        featureName: 'Advanced Reports & Analytics',
                        child: ReportsScreen(),
                      ),
                      const RecurringTransactionsTab(),
                    ],
                  ),
                ),
              ],
            ),
      floatingActionButtonLocation: NavBarInset.fabLocation(context),
      floatingActionButton: AnimatedBuilder(
        animation: _tabController,
        builder: (context, _) => LifeFlowFab(
          icon: Icons.add,
          label: const [
            'Add Expense',
            'Add Income',
            'Add',
            'Add Recurring',
          ][_tabController.index],
          onPressed: () async {
            if (_tabController.index == 3) {
              final result = await Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (context) => const AddRecurringScreen(),
                ),
              );
              if (result == true) {
                // Refresh recurring if needed
              }
              return;
            }

            TransactionType? initialType;
            if (_tabController.index == 0) {
              initialType = TransactionType.expense;
            } else if (_tabController.index == 1) {
              initialType = TransactionType.income;
            }

            final result = await Navigator.push(
              context,
              MaterialPageRoute(
                builder: (context) =>
                    AddTransactionScreen(initialType: initialType),
              ),
            );

            if (result == true) {
              _loadData();
            }
          },
        ),
      ),
    );
  }

  Widget _buildMonthHeader(MoneyState state) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 2, 16, 8),
      child: MonthSwitcher(
        month: DateTime(state.selectedMonth.year, state.selectedMonth.month),
        colors: LifeFlowScreenTheme.money(context),
        onChanged: (month) {
          ref.read(moneyProvider.notifier).changeMonth(month);
          _clearSearch();
          setState(() => _filterAccount = null);
        },
      ),
    );
  }

  /// Opens / closes search on the current list and scrolls it to the top
  /// so the search field is in view.
  void _toggleSearch() {
    final isExpenseTab = _tabController.index == 0;
    setState(() {
      if (isExpenseTab) {
        _expenseSearchActive = !_expenseSearchActive;
        if (!_expenseSearchActive) _expenseSearchController.clear();
      } else {
        _incomeSearchActive = !_incomeSearchActive;
        if (!_incomeSearchActive) _incomeSearchController.clear();
      }
    });
    final scroll = isExpenseTab ? _expenseScroll : _incomeScroll;
    if (scroll.hasClients && scroll.offset > 0) {
      scroll.animateTo(
        0,
        duration: const Duration(milliseconds: 250),
        curve: Curves.easeOut,
      );
    }
  }

  /// "Money by currency" pop-up for months with more than one currency.
  void _showCurrencies(MoneyState state) {
    final defaultCode = CurrencyService.instance.code;
    showCurrencyBreakdownSheet(
      context,
      month: state.selectedMonth,
      defaultCode: defaultCode,
      currencies: currencyMonths(
        income: state.totalIncomeByCurrency,
        expense: state.totalExpenseByCurrency,
        defaultCode: defaultCode,
      ),
    );
  }

  Future<void> _loadData() async {
    await ref.read(moneyProvider.notifier).loadData();
    await ref.read(dashboardProvider.notifier).loadDashboard();
  }

  void _clearSearch() {
    setState(() {
      _expenseSearchController.clear();
      _incomeSearchController.clear();
      _expenseSearchActive = false;
      _incomeSearchActive = false;
    });
  }

  Widget _buildCategoryFilterBanner() {
    final name = _categoryCache[_filterCategoryId]?.name ?? 'Category';
    return Padding(
      padding: const EdgeInsets.fromLTRB(12, 8, 12, 0),
      child: Row(
        children: [
          Icon(
            Icons.filter_alt,
            size: 16,
            color: Theme.of(context).colorScheme.primary,
          ),
          const SizedBox(width: 6),
          Expanded(
            child: Text(
              'Filtered to "$name"',
              style: Theme.of(
                context,
              ).textTheme.bodySmall?.copyWith(fontWeight: FontWeight.w600),
              overflow: TextOverflow.ellipsis,
            ),
          ),
          TextButton(
            onPressed: () => setState(() => _filterCategoryId = null),
            style: TextButton.styleFrom(
              visualDensity: VisualDensity.compact,
              padding: const EdgeInsets.symmetric(horizontal: 8),
            ),
            child: const Text('Clear'),
          ),
        ],
      ),
    );
  }

  Widget _buildAccountFilterRow(List<Account> accounts) {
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
          ...accounts.map((account) {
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

  Widget _buildTransactionsList(
    List<Transaction> transactions,
    TransactionType type,
  ) {
    final state = ref.watch(moneyProvider);
    final colors = LifeFlowScreenTheme.money(context);
    final pending = type == TransactionType.income
        ? state.pendingIncomes
        : state.pendingExpenses;

    final isExpense = type == TransactionType.expense;
    final searchController = isExpense
        ? _expenseSearchController
        : _incomeSearchController;
    final searchActive = isExpense ? _expenseSearchActive : _incomeSearchActive;

    // Filter transactions by query + account filter
    final query = searchController.text.trim().toLowerCase();
    final filtered = transactions.where((t) {
      if (_filterAccount != null && t.accountId != _filterAccount!.id) {
        return false;
      }
      if (_filterCategoryId != null &&
          !transactionReferencesCategory(t, _filterCategoryId!)) {
        return false;
      }
      if (query.isNotEmpty) {
        final categoryIds = categoryAllocationsFor(
          t,
        ).map((alloc) => alloc.categoryId);
        final matchesCategory = categoryIds.any((id) {
          final category = state.categories.firstWhere(
            (c) => c.id == id,
            orElse: () => state.categories.isNotEmpty
                ? state.categories.first
                : Category(),
          );
          return category.name.toLowerCase().contains(query);
        });
        return matchesCategory ||
            (t.note?.toLowerCase().contains(query) ?? false) ||
            t.amount.toString().contains(query);
      }
      return true;
    }).toList();

    // Accounts that have transactions in this list (for filter chips)
    final accountsInList = _accountCache.values
        .where((a) => transactions.any((t) => t.accountId == a.id))
        .toList();

    final defaultCode = CurrencyService.instance.code;
    final otherCurrencies = {
      for (final t in transactions) t.currency,
    }.where((c) => c != defaultCode).toList();

    final groups = groupTransactionsByDay(filtered);

    // Summary, Quick Add, search, filters and the pending card scroll with
    // the list.
    final header = <Widget>[
      if (!searchActive) ...[
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 4, 16, 0),
          child: EntranceMotion(
            style: EntranceStyle.flip,
            child: MoneyListHero(
              type: type,
              transactions: transactions,
              month: state.selectedMonth,
              currencyCode: defaultCode,
              categoryNames: {for (final c in state.categories) c.id: c.name},
              colorFor: _categoryColor,
              colors: colors,
            ),
          ),
        ),
        if (otherCurrencies.isNotEmpty)
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 10, 16, 0),
            child: MoreCurrenciesButton(
              codes: otherCurrencies,
              colors: colors,
              onTap: () => _showCurrencies(state),
            ),
          ),
        const SizedBox(height: 10),
        _buildQuickAdd(state, type),
      ],
      _buildSearchBar(searchController, searchActive, isExpense),
      // Category filter (set from a dashboard summary-card breakdown row)
      if (_filterCategoryId != null) _buildCategoryFilterBanner(),
      // Account filter chips (only when accounts are linked to transactions)
      if (accountsInList.isNotEmpty) _buildAccountFilterRow(accountsInList),
      // Pending confirmation card
      if (pending.isNotEmpty && !searchActive)
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 10, 16, 0),
          child: PendingMoneyCard(
            pending: pending,
            colors: colors,
            onConfirm: _confirmPending,
          ),
        ),
      const SizedBox(height: 10),
    ];

    return RefreshIndicator(
      onRefresh: _loadData,
      child: CustomScrollView(
        key: PageStorageKey<String>('money_list_${type.name}'),
        controller: isExpense ? _expenseScroll : _incomeScroll,
        physics: const AlwaysScrollableScrollPhysics(),
        slivers: [
          SliverList(delegate: SliverChildListDelegate(header)),
          if (filtered.isEmpty)
            SliverFillRemaining(
              hasScrollBody: false,
              child: Center(
                child: MoneyEmptyState(
                  type: type,
                  query: query,
                  onAdd: () => _addTransaction(type),
                ),
              ),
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
                  final (day, list) = groups[index];
                  return Padding(
                    padding: const EdgeInsets.only(bottom: 12),
                    child: EntranceMotion(
                      index: index.clamp(0, 4),
                      child: TransactionDayCard(
                        day: day,
                        transactions: list,
                        colors: colors,
                        rowBuilder: (t) => SwipeableListItem(
                          itemName: '${t.amount}',
                          onDelete: () {
                            HapticFeedback.mediumImpact();
                            ref
                                .read(moneyProvider.notifier)
                                .deleteTransaction(t.id);
                          },
                          child: _buildTransactionRow(t, colors),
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

  /// A category's colour (its own, or its fixed "Auto" colour) — same as
  /// Reports and Manage Categories.
  Color _categoryColor(int categoryId) => categoryColorFor(
    id: categoryId,
    colorValue: _categoryCache[categoryId]?.colorValue,
  );

  Widget _buildTransactionRow(Transaction t, LifeFlowScreenColors colors) {
    final category = _categoryCache[t.categoryId];
    final account = t.accountId == null ? null : _accountCache[t.accountId];
    return TransactionRow(
      transaction: t,
      background: colors.card,
      categoryName: category?.name ?? 'Unknown',
      categoryIcon: category != null
          ? IconPicker.getIcon(category.iconKey)
          : Icons.category_rounded,
      categoryColor: _categoryColor(t.categoryId),
      accountName: account?.name,
      accountColor: account == null ? null : Color(account.color),
      showCurrencyCode: t.currency != CurrencyService.instance.code,
      onTap: () => _showTransactionDetails(t),
      onLongPress: () {
        HapticFeedback.mediumImpact();
        _editTransaction(t);
      },
    );
  }

  Future<void> _confirmPending(Transaction t) async {
    final result = await showModalBottomSheet<bool>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => Container(
        decoration: BoxDecoration(
          color: Theme.of(context).scaffoldBackgroundColor,
          borderRadius: const BorderRadius.vertical(top: Radius.circular(20)),
        ),
        child: ConfirmTransactionSheet(pendingTransaction: t),
      ),
    );
    if (result == true) _loadData();
  }

  Future<void> _addTransaction(TransactionType type) async {
    final result = await Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => AddTransactionScreen(initialType: type),
      ),
    );
    if (result == true) _loadData();
  }

  Widget _buildSearchBar(
    TextEditingController controller,
    bool isActive,
    bool isExpense,
  ) {
    final colors = LifeFlowScreenTheme.money(context);

    return AnimatedSize(
      duration: const Duration(milliseconds: 220),
      curve: Curves.easeInOut,
      alignment: Alignment.topCenter,
      child: isActive
          ? Padding(
              padding: const EdgeInsets.fromLTRB(8, 6, 8, 4),
              child: TextField(
                controller: controller,
                autofocus: true,
                onChanged: (_) => setState(() {}),
                decoration: InputDecoration(
                  hintText: isExpense ? 'Search expenses…' : 'Search income…',
                  prefixIcon: const Icon(Icons.search, size: 20),
                  suffixIcon: controller.text.isNotEmpty
                      ? IconButton(
                          icon: const Icon(Icons.close, size: 18),
                          onPressed: () {
                            controller.clear();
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

  void _showDeleteDialog(Transaction transaction) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Delete Transaction'),
        content: const Text(
          'Are you sure you want to delete this transaction?',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () {
              ref
                  .read(moneyProvider.notifier)
                  .deleteTransaction(transaction.id);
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

  void _showTransactionDetails(Transaction transaction) {
    final category = _categoryCache[transaction.categoryId];
    final isIncome = transaction.type == TransactionType.income;
    final currency = Currencies.fromCode(transaction.currency);
    final splits = transaction.categorySplits ?? const [];
    final account = transaction.accountId == null
        ? null
        : _accountCache[transaction.accountId];

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      backgroundColor: LifeFlowScreenTheme.money(context).card,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (context) => DraggableScrollableSheet(
        initialChildSize: 0.62,
        minChildSize: 0.3,
        maxChildSize: 0.92,
        expand: false,
        // Details scroll; the buttons stay pinned at the bottom so Edit is
        // always in view.
        builder: (context, scrollController) => Column(
          children: [
            Expanded(
              child: SingleChildScrollView(
                controller: scrollController,
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(20, 0, 20, 12),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      EntranceMotion(
                        style: EntranceStyle.pop,
                        child: TransactionDetailHero(
                          transaction: transaction,
                          categoryName: splits.length > 1
                              ? '${category?.name ?? 'Unknown'} +${splits.length - 1}'
                              : (category?.name ?? 'Unknown'),
                          categoryIcon: category != null
                              ? IconPicker.getIcon(category.iconKey)
                              : (isIncome ? Icons.add : Icons.remove),
                          categoryColor: _categoryColor(transaction.categoryId),
                        ),
                      ),
                      const SizedBox(height: 18),
                      // Split: each category's share.
                      if (splits.length > 1) ...[
                        DetailInfoCard(
                          rows: [
                            for (final split in splits)
                              (
                                IconPicker.getIcon(
                                  _categoryCache[split.categoryId]?.iconKey ??
                                      'category',
                                ),
                                _categoryCache[split.categoryId]?.name ??
                                    'Unknown',
                                currency.format(split.amount),
                              ),
                          ],
                        ),
                        const SizedBox(height: 10),
                      ],
                      DetailInfoCard(
                        rows: [
                          (
                            isIncome
                                ? Icons.south_west_rounded
                                : Icons.north_east_rounded,
                            'Type',
                            isIncome ? 'Income' : 'Expense',
                          ),
                          (
                            Icons.work_outline_rounded,
                            'Scope',
                            transaction.scope == TransactionScope.personal
                                ? 'Personal'
                                : 'Business',
                          ),
                          if (account != null)
                            (
                              Icons.credit_card_rounded,
                              'Account',
                              account.name,
                            ),
                          if (transaction.currency !=
                              CurrencyService.instance.code)
                            (
                              Icons.currency_exchange_rounded,
                              'Currency',
                              '${currency.code} · ${currency.name}',
                            ),
                          if (transaction.note != null &&
                              transaction.note!.isNotEmpty)
                            (Icons.notes_rounded, 'Note', transaction.note!),
                        ],
                      ),
                    ],
                  ),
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
                        _showDeleteDialog(transaction);
                      },
                    ),
                    SheetAction(
                      label: 'Copy',
                      icon: Icons.copy_rounded,
                      onTap: () {
                        Navigator.pop(context);
                        _copyTransaction(transaction);
                      },
                    ),
                    SheetAction(
                      label: 'Edit',
                      icon: Icons.edit_rounded,
                      primary: true,
                      onTap: () {
                        Navigator.pop(context);
                        _editTransaction(transaction);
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

  Future<void> _editTransaction(Transaction transaction) async {
    final result = await Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => AddTransactionScreen(transaction: transaction),
      ),
    );
    if (result == true) _loadData();
  }

  void _copyTransaction(Transaction transaction) async {
    final result = await Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => AddTransactionScreen(
          initialType: transaction.type,
          prefilledData: {
            'amount': transaction.amount.toString(),
            'categoryId': transaction.categoryId,
            'categorySplits': transaction.categorySplits,
            'scope': transaction.scope,
            'currency': transaction.currency,
            'date': transaction.date,
            'note': transaction.note != null
                ? '${transaction.note} (Copy)'
                : null,
          },
        ),
      ),
    );

    if (result == true) {
      _loadData();
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: const Text('✅ Transaction copied successfully'),
          backgroundColor: Theme.of(context).brightness == Brightness.dark
              ? LifeFlowPalette.darkSuccess
              : LifeFlowPalette.lightSuccess,
          duration: const Duration(seconds: 2),
        ),
      );
    }
  }

  Widget _buildQuickAdd(MoneyState state, TransactionType type) {
    final recentTransactions = state.recentTransactions
        .where((t) => t.type == type)
        .toList();

    if (recentTransactions.isEmpty) {
      return const SizedBox.shrink();
    }

    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final colors = LifeFlowScreenTheme.money(context);
    final isIncome = type == TransactionType.income;
    final accentColor = isIncome
        ? (isDark ? LifeFlowPalette.darkSuccess : LifeFlowPalette.lightSuccess)
        : (isDark ? LifeFlowPalette.darkDanger : LifeFlowPalette.lightDanger);

    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
      child: Container(
        decoration: BoxDecoration(
          color: colors.card,
          borderRadius: BorderRadius.circular(LifeFlowTheme.radius),
          border: Border.all(color: theme.dividerColor),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // Header — tap anywhere on it to show / hide the chips
            InkWell(
              borderRadius: BorderRadius.circular(LifeFlowTheme.radius),
              onTap: _toggleQuickAdd,
              child: Padding(
                padding: const EdgeInsets.fromLTRB(12, 8, 6, 8),
                child: Row(
                  children: [
                    Container(
                      width: 26,
                      height: 26,
                      decoration: BoxDecoration(
                        color: accentColor.withValues(alpha: 0.12),
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: Icon(Icons.bolt, size: 16, color: accentColor),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Text(
                        isIncome ? 'Quick Add Income' : 'Quick Add Expense',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: theme.textTheme.labelLarge?.copyWith(
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                    if (_quickAddExpanded)
                      Text('Tap to add again', style: theme.textTheme.bodySmall)
                    else
                      Text(
                        '${recentTransactions.length} recent',
                        style: theme.textTheme.bodySmall,
                      ),
                    AnimatedRotation(
                      turns: _quickAddExpanded ? 0.5 : 0,
                      duration: const Duration(milliseconds: 200),
                      child: Icon(
                        Icons.keyboard_arrow_down_rounded,
                        color: theme.textTheme.bodySmall?.color,
                      ),
                    ),
                  ],
                ),
              ),
            ),
            // Chips
            AnimatedSize(
              duration: const Duration(milliseconds: 220),
              curve: Curves.easeOut,
              alignment: Alignment.topCenter,
              child: !_quickAddExpanded
                  ? const SizedBox(width: double.infinity)
                  : SizedBox(
                      // Grows with the phone's text size: two text lines
                      // (~32px at 100%) or the 30px icon, + padding + border.
                      height:
                          10 +
                          12 +
                          math.max(
                            30.0,
                            MediaQuery.textScalerOf(context).scale(34),
                          ),
                      child: ListView.separated(
                        padding: const EdgeInsets.fromLTRB(10, 0, 10, 10),
                        scrollDirection: Axis.horizontal,
                        itemCount: recentTransactions.length,
                        separatorBuilder: (_, _) => const SizedBox(width: 8),
                        itemBuilder: (context, index) => _buildQuickAddChip(
                          recentTransactions[index],
                          colors,
                        ),
                      ),
                    ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildQuickAddChip(
    Transaction transaction,
    LifeFlowScreenColors colors,
  ) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final category = _categoryCache[transaction.categoryId];
    final itemAccent = transaction.type == TransactionType.income
        ? (isDark ? LifeFlowPalette.darkSuccess : LifeFlowPalette.lightSuccess)
        : (isDark ? LifeFlowPalette.darkDanger : LifeFlowPalette.lightDanger);
    final amount = transaction.amount;
    final amountText = amount == amount.roundToDouble()
        ? amount.toStringAsFixed(0)
        : amount.toStringAsFixed(2);

    return Material(
      color: colors.elevatedCard,
      borderRadius: BorderRadius.circular(14),
      child: InkWell(
        borderRadius: BorderRadius.circular(14),
        onTap: () {
          HapticFeedback.lightImpact();
          _quickAddTransaction(transaction);
        },
        child: Container(
          constraints: const BoxConstraints(maxWidth: 170),
          padding: const EdgeInsets.fromLTRB(6, 5, 10, 5),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: theme.dividerColor),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 30,
                height: 30,
                decoration: BoxDecoration(
                  color: itemAccent.withValues(alpha: 0.12),
                  shape: BoxShape.circle,
                ),
                child: Icon(
                  category != null
                      ? IconPicker.getIcon(category.iconKey)
                      : Icons.category,
                  size: 16,
                  color: itemAccent,
                ),
              ),
              const SizedBox(width: 8),
              Flexible(
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      category?.name ?? 'Unknown',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: theme.textTheme.labelMedium?.copyWith(
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    Text(
                      amountText,
                      maxLines: 1,
                      style: theme.textTheme.labelSmall?.copyWith(
                        color: itemAccent,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 6),
              Icon(
                Icons.add_circle,
                size: 18,
                color: theme.colorScheme.primary,
              ),
            ],
          ),
        ),
      ),
    );
  }

  Future<void> _loadQuickAddPreference() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final expanded = prefs.getBool(_quickAddExpandedKey);
      if (expanded != null && mounted) {
        setState(() => _quickAddExpanded = expanded);
      }
    } catch (_) {}
  }

  Future<void> _toggleQuickAdd() async {
    HapticFeedback.selectionClick();
    setState(() => _quickAddExpanded = !_quickAddExpanded);
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setBool(_quickAddExpandedKey, _quickAddExpanded);
    } catch (_) {
      // Remembering the choice is a convenience only.
    }
  }

  void _quickAddTransaction(Transaction template) async {
    final result = await Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => AddTransactionScreen(
          initialType: template.type,
          prefilledData: {
            'amount': template.amount.toString(),
            'categoryId': template.categoryId,
            'categorySplits': template.categorySplits,
            'scope': template.scope,
            'currency': template.currency,
            'date': template.date,
            'note': template.note,
          },
        ),
      ),
    );

    if (result == true) {
      _loadData();
    }
  }
}
