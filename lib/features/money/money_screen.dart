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
        bottom: TabBar(
          controller: _tabController,
          isScrollable: false,
          tabAlignment: TabAlignment.fill,
          dividerColor: Colors.transparent,
          labelColor: Theme.of(context).colorScheme.primary,
          unselectedLabelColor: Theme.of(context).textTheme.bodySmall?.color,
          indicatorColor: Theme.of(context).colorScheme.primary,
          tabs: [
            Tab(
              height: 56,
              child: FittedBox(
                fit: BoxFit.scaleDown,
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Badge(
                      label: Text('${state.expenses.length}'),
                      child: const Icon(Icons.remove_circle_outline),
                    ),
                    const SizedBox(height: 4),
                    const Text('Expenses', style: TextStyle(fontSize: 11)),
                  ],
                ),
              ),
            ),
            Tab(
              height: 56,
              child: FittedBox(
                fit: BoxFit.scaleDown,
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Badge(
                      label: Text('${state.incomes.length}'),
                      child: const Icon(Icons.add_circle_outline),
                    ),
                    const SizedBox(height: 4),
                    const Text('Income', style: TextStyle(fontSize: 11)),
                  ],
                ),
              ),
            ),
            const Tab(
              height: 56,
              child: FittedBox(
                fit: BoxFit.scaleDown,
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Icon(Icons.bar_chart),
                    SizedBox(height: 4),
                    Text('Reports', style: TextStyle(fontSize: 11)),
                  ],
                ),
              ),
            ),
            const Tab(
              height: 56,
              child: FittedBox(
                fit: BoxFit.scaleDown,
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Icon(Icons.repeat),
                    SizedBox(height: 4),
                    Text('Recurring', style: TextStyle(fontSize: 11)),
                  ],
                ),
              ),
            ),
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

                // Month summary + Quick Add stay fixed (Expenses / Income)
                AnimatedBuilder(
                  animation: _tabController,
                  builder: (context, child) {
                    final i = _tabController.index;
                    if (i > 1) return const SizedBox.shrink();
                    return Column(
                      children: [
                        _buildMonthSummary(state),
                        _buildQuickAdd(
                          state,
                          i == 0
                              ? TransactionType.expense
                              : TransactionType.income,
                        ),
                      ],
                    );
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
    final monthNames = [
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

    final colors = LifeFlowScreenTheme.money(context);

    // Determine search state for the active tab
    final isExpenseTab = _tabController.index == 0;
    final isIncomeTab = _tabController.index == 1;
    final searchActive = isExpenseTab
        ? _expenseSearchActive
        : (isIncomeTab ? _incomeSearchActive : false);
    final showSearch = isExpenseTab || isIncomeTab;

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 1),
      color: colors.header,
      child: Row(
        children: [
          IconButton(
            icon: const Icon(Icons.chevron_left),
            padding: const EdgeInsets.all(12),
            constraints: const BoxConstraints(),
            onPressed: () {
              final newMonth = DateTime(
                state.selectedMonth.year,
                state.selectedMonth.month - 1,
              );
              ref.read(moneyProvider.notifier).changeMonth(newMonth);
              _clearSearch();
              setState(() => _filterAccount = null);
            },
          ),
          Expanded(
            child: Text(
              '${monthNames[state.selectedMonth.month - 1]} ${state.selectedMonth.year}',
              style: Theme.of(context).textTheme.titleLarge,
              textAlign: TextAlign.center,
            ),
          ),
          IconButton(
            icon: const Icon(Icons.chevron_right),
            padding: const EdgeInsets.all(12),
            constraints: const BoxConstraints(),
            onPressed: () {
              final newMonth = DateTime(
                state.selectedMonth.year,
                state.selectedMonth.month + 1,
              );
              ref.read(moneyProvider.notifier).changeMonth(newMonth);
              _clearSearch();
              setState(() => _filterAccount = null);
            },
          ),
          if (showSearch)
            IconButton(
              icon: Icon(
                searchActive ? Icons.search_off : Icons.search,
                color: searchActive
                    ? Theme.of(context).colorScheme.primary
                    : null,
              ),
              padding: const EdgeInsets.all(12),
              constraints: const BoxConstraints(),
              tooltip: searchActive ? 'Close search' : 'Search transactions',
              onPressed: () {
                setState(() {
                  if (isExpenseTab) {
                    _expenseSearchActive = !_expenseSearchActive;
                    if (!_expenseSearchActive) {
                      _expenseSearchController.clear();
                    }
                  } else {
                    _incomeSearchActive = !_incomeSearchActive;
                    if (!_incomeSearchActive) {
                      _incomeSearchController.clear();
                    }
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
              },
            )
          else
            const SizedBox(width: 48),
        ],
      ),
    );
  }

  //  Multi-currency month summary

  Widget _buildMonthSummary(MoneyState state) {
    final colors = LifeFlowScreenTheme.money(context);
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

    return Container(
      color: colors.body,
      padding: const EdgeInsets.fromLTRB(16, 10, 16, 6),
      child: Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: colors.card,
          borderRadius: BorderRadius.circular(LifeFlowTheme.radius),
          border: Border.all(color: Theme.of(context).dividerColor, width: 1),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: isDark ? 0.12 : 0.03),
              blurRadius: 14,
              offset: const Offset(0, 6),
            ),
          ],
        ),
        child: Column(
          children: [
            // ✅ MAIN ROW - Default currency (compact like before)
            Row(
              children: [
                // ← remove mainAxisAlignment.spaceAround
                Expanded(
                  // ← wrap each item in Expanded
                  child: _buildSummaryItem(
                    'Income',
                    defaultIncome,
                    defaultCurrency,
                    isDark
                        ? LifeFlowPalette.darkSuccess
                        : LifeFlowPalette.lightSuccess,
                  ),
                ),
                Expanded(
                  child: _buildSummaryItem(
                    'Expense',
                    defaultExpense,
                    defaultCurrency,
                    isDark
                        ? LifeFlowPalette.darkDanger
                        : LifeFlowPalette.lightDanger,
                  ),
                ),
                Expanded(
                  child: _buildSummaryItem(
                    'Balance',
                    defaultBalance,
                    defaultCurrency,
                    defaultBalance >= 0
                        ? (isDark
                              ? LifeFlowPalette.darkSuccess
                              : LifeFlowPalette.lightSuccess)
                        : (isDark
                              ? LifeFlowPalette.darkDanger
                              : LifeFlowPalette.lightDanger),
                  ),
                ),
              ],
            ),

            // ✅ OTHER CURRENCIES BUTTON (if exists)
            if (otherCurrencies.isNotEmpty) ...[
              const SizedBox(height: 12),
              InkWell(
                onTap: () {
                  HapticFeedback.lightImpact();
                  _showMultiCurrencyDetails(state, colors);
                },
                borderRadius: BorderRadius.circular(8),
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 8,
                  ),
                  decoration: BoxDecoration(
                    color: Theme.of(
                      context,
                    ).colorScheme.primary.withValues(alpha: 0.1),
                    borderRadius: BorderRadius.circular(8),
                    border: Border.all(
                      color: Theme.of(
                        context,
                      ).colorScheme.primary.withValues(alpha: 0.3),
                      width: 1,
                    ),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(
                        Icons.currency_exchange,
                        size: 16,
                        color: Theme.of(context).colorScheme.primary,
                      ),
                      const SizedBox(width: 8),
                      Text(
                        '+ ${otherCurrencies.length} more ${otherCurrencies.length == 1 ? "currency" : "currencies"}',
                        style: Theme.of(context).textTheme.bodySmall?.copyWith(
                          color: Theme.of(context).colorScheme.primary,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      const SizedBox(width: 4),
                      Icon(
                        Icons.arrow_forward_ios,
                        size: 12,
                        color: Theme.of(context).colorScheme.primary,
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }

  // ✅ COMPACT SUMMARY ITEM (same as before)
  Widget _buildSummaryItem(
    String label,
    double amount,
    String currencyCode,
    Color color,
  ) {
    final currency = Currencies.fromCode(currencyCode);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.center,
      children: [
        Text(label, style: Theme.of(context).textTheme.bodySmall),
        const SizedBox(height: 4),

        // Symbol + amount row — auto shrinks to fit
        FittedBox(
          // ← KEY FIX
          fit: BoxFit.scaleDown,
          child: Row(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              // PNG or text symbol
              if (currency.pngAsset != null)
                Image.asset(
                  currency.pngAsset!,
                  width: 13,
                  height: 13,
                  color: color,
                  colorBlendMode: BlendMode.srcIn,
                )
              else
                Text(
                  currency.symbol,
                  style: TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.bold,
                    color: color,
                  ),
                ),
              const SizedBox(width: 3),
              Text(
                currency.format(amount, showSymbol: false),
                style: TextStyle(
                  fontSize: 15,
                  fontWeight: FontWeight.w700,
                  color: color,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  // ✅ EXPANDABLE MULTI-CURRENCY DETAILS DIALOG
  void _showMultiCurrencyDetails(
    MoneyState state,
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

            // ✅ SCROLLABLE CONTENT WITH 4 SECTIONS
            Flexible(
              child: SingleChildScrollView(
                padding: const EdgeInsets.all(20),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // ✅ SECTION 1: Income
                    if (state.totalIncomeByCurrency.isNotEmpty) ...[
                      _buildSectionHeader(
                        'Income',
                        Icons.arrow_downward,
                        isDark
                            ? LifeFlowPalette.darkSuccess
                            : LifeFlowPalette.lightSuccess,
                      ),
                      const SizedBox(height: 12),
                      ...state.totalIncomeByCurrency.entries.map((entry) {
                        final currency = Currencies.fromCode(entry.key);
                        return _buildCurrencyDetailRow(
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

                    // ✅ SECTION 2: Expense
                    if (state.totalExpenseByCurrency.isNotEmpty) ...[
                      _buildSectionHeader(
                        'Expense',
                        Icons.arrow_upward,
                        isDark
                            ? LifeFlowPalette.darkDanger
                            : LifeFlowPalette.lightDanger,
                      ),
                      const SizedBox(height: 12),
                      ...state.totalExpenseByCurrency.entries.map((entry) {
                        final currency = Currencies.fromCode(entry.key);
                        return _buildCurrencyDetailRow(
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

                    // ✅ SECTION 3: Balance (Only currencies with income)
                    if (state.balanceByCurrency.isNotEmpty) ...[
                      _buildSectionHeader(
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
                        return _buildCurrencyDetailRow(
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

                    // ✅ SECTION 4: Total Spent (Expense-only currencies)
                    if (state.expenseOnlyCurrencies.isNotEmpty) ...[
                      _buildSectionHeader(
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
                                  .withValues(alpha: 0.1),
                          borderRadius: BorderRadius.circular(8),
                          border: Border.all(
                            color:
                                (isDark
                                        ? LifeFlowPalette.darkWarning
                                        : LifeFlowPalette.lightWarning)
                                    .withValues(alpha: 0.3),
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
                        return _buildCurrencyDetailRow(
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

  // ✅ SECTION HEADER
  Widget _buildSectionHeader(String title, IconData icon, Color color) {
    return Row(
      children: [
        Container(
          padding: const EdgeInsets.all(8),
          decoration: BoxDecoration(
            color: color.withValues(alpha: 0.15),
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

  // ✅ CURRENCY DETAIL ROW (in modal)
  Widget _buildCurrencyDetailRow(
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
        border: Border.all(color: color.withValues(alpha: 0.2), width: 1),
      ),
      child: Row(
        children: [
          // Currency icon/symbol
          Container(
            width: 40,
            height: 40,
            decoration: BoxDecoration(
              color: color.withValues(alpha: 0.15),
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

    // Search, filters and the pending banner scroll with the list; the
    // month summary and Quick Add stay fixed above the tabs' content.
    final header = <Widget>[
      _buildSearchBar(searchController, searchActive, isExpense),
      // Category filter (set from a dashboard summary-card breakdown row)
      if (_filterCategoryId != null) _buildCategoryFilterBanner(),
      // Account filter chips (only when accounts are linked to transactions)
      if (accountsInList.isNotEmpty) _buildAccountFilterRow(accountsInList),
      // Pending confirmation banner
      if (pending.isNotEmpty && !searchActive) _buildPendingBanner(pending),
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
              child: Center(child: _buildEmptyList(query, type)),
            )
          else
            SliverPadding(
              padding: EdgeInsets.only(
                bottom: 24 + navListBottomSpace(context),
              ),
              sliver: SliverList.builder(
                itemCount: filtered.length,
                itemBuilder: (context, index) {
                  final transaction = filtered[index];
                  return AnimatedCard(
                    index: index,
                    child: SwipeableListItem(
                      itemName: '${transaction.amount}',
                      onDelete: () {
                        HapticFeedback.mediumImpact();
                        ref
                            .read(moneyProvider.notifier)
                            .deleteTransaction(transaction.id);
                      },
                      child: _buildTransactionTile(transaction),
                    ),
                  );
                },
              ),
            ),
        ],
      ),
    );
  }

  Widget _buildEmptyList(String query, TransactionType type) {
    return Container(
      margin: const EdgeInsets.all(24),
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        color: LifeFlowScreenTheme.money(context).card,
        borderRadius: BorderRadius.circular(LifeFlowTheme.radius),
        border: Border.all(color: Theme.of(context).dividerColor, width: 1),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(
            query.isNotEmpty
                ? Icons.search_off
                : (type == TransactionType.expense
                      ? Icons.remove_circle_outline
                      : Icons.add_circle_outline),
            size: 52,
            color: Theme.of(context).textTheme.bodySmall?.color,
          ),
          const SizedBox(height: 12),
          Text(
            query.isNotEmpty
                ? 'No results for "$query"'
                : (type == TransactionType.expense
                      ? 'No expenses this month'
                      : 'No income this month'),
            style: Theme.of(context).textTheme.bodyMedium,
            textAlign: TextAlign.center,
          ),
        ],
      ),
    );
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

  Widget _buildPendingBanner(List<Transaction> pending) {
    return Container(
      margin: const EdgeInsets.fromLTRB(8, 8, 8, 0),
      decoration: BoxDecoration(
        color: Colors.amber.withValues(alpha: 0.10),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: Colors.amber.withValues(alpha: 0.5)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(14, 10, 14, 4),
            child: Row(
              children: [
                const Icon(
                  Icons.pending_actions,
                  size: 16,
                  color: Colors.amber,
                ),
                const SizedBox(width: 6),
                Text(
                  'Awaiting Confirmation (${pending.length})',
                  style: Theme.of(context).textTheme.labelMedium?.copyWith(
                    color: Colors.amber[800],
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ],
            ),
          ),
          ...pending.map((t) => _buildPendingTile(t)),
          const SizedBox(height: 6),
        ],
      ),
    );
  }

  Widget _buildPendingTile(Transaction t) {
    final isIncome = t.type == TransactionType.income;
    final accentColor = isIncome ? Colors.green : Colors.red;

    return ListTile(
      dense: true,
      leading: Icon(Icons.hourglass_empty, color: Colors.amber[700], size: 20),
      title: Text(
        t.note ?? (isIncome ? 'Pending Income' : 'Pending Expense'),
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
        style: Theme.of(context).textTheme.bodyMedium,
      ),
      subtitle: Text(
        'Expected: ${t.date.day}/${t.date.month}/${t.date.year}',
        style: Theme.of(context).textTheme.bodySmall,
      ),
      trailing: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            '${isIncome ? '+' : '−'} ${t.amount.toStringAsFixed(2)}',
            style: TextStyle(
              fontWeight: FontWeight.bold,
              color: accentColor,
              fontSize: 13,
            ),
          ),
          const SizedBox(width: 8),
          FilledButton(
            onPressed: () async {
              final result = await showModalBottomSheet<bool>(
                context: context,
                isScrollControlled: true,
                backgroundColor: Colors.transparent,
                builder: (_) => Container(
                  decoration: BoxDecoration(
                    color: Theme.of(context).scaffoldBackgroundColor,
                    borderRadius: const BorderRadius.vertical(
                      top: Radius.circular(20),
                    ),
                  ),
                  child: ConfirmTransactionSheet(pendingTransaction: t),
                ),
              );
              if (result == true) _loadData();
            },
            style: FilledButton.styleFrom(
              backgroundColor: accentColor,
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
              minimumSize: const Size(0, 32),
              textStyle: const TextStyle(fontSize: 12),
            ),
            child: const Text('Confirm'),
          ),
        ],
      ),
    );
  }

  Widget _buildTransactionTile(Transaction transaction) {
    final state = ref.watch(moneyProvider);
    final category = state.categories.firstWhere(
      (c) => c.id == transaction.categoryId,
      orElse: () => state.categories.first,
    );

    final currency = Currencies.fromCode(transaction.currency);
    final isIncome = transaction.type == TransactionType.income;
    final accentColor = isIncome
        ? (Theme.of(context).brightness == Brightness.dark
              ? LifeFlowPalette.darkSuccess
              : LifeFlowPalette.lightSuccess)
        : (Theme.of(context).brightness == Brightness.dark
              ? LifeFlowPalette.darkDanger
              : LifeFlowPalette.lightDanger);

    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(
        color: LifeFlowScreenTheme.money(context).card,
        borderRadius: BorderRadius.circular(LifeFlowTheme.radius),
        border: Border.all(color: Theme.of(context).dividerColor, width: 1),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(
              alpha: Theme.of(context).brightness == Brightness.dark
                  ? 0.10
                  : 0.03,
            ),
            blurRadius: 14,
            offset: const Offset(0, 6),
          ),
        ],
      ),
      child: Material(
        color: Colors.transparent,
        borderRadius: BorderRadius.circular(LifeFlowTheme.radius),
        clipBehavior: Clip.antiAlias,
        child: ListTile(
          contentPadding: const EdgeInsets.symmetric(
            horizontal: 12, // ← was 16
            vertical: 4, // ← was 8
          ),
          leading: Container(
            width: 40, // ← was 44
            height: 40, // ← was 44
            decoration: BoxDecoration(
              color: accentColor.withValues(alpha: 0.14),
              borderRadius: BorderRadius.circular(12), // ← was 14
            ),
            child: Icon(
              _getCategoryIcon(category.iconKey),
              color: accentColor,
              size: 20, // ← ADD size
            ),
          ),
          title: Text(
            (transaction.categorySplits?.length ?? 0) > 1
                ? '${category.name} +${transaction.categorySplits!.length - 1}'
                : category.name,
            style: Theme.of(context).textTheme.labelLarge,
          ),
          subtitle: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const SizedBox(height: 2),
              Text(
                '${transaction.date.day}/${transaction.date.month}/${transaction.date.year}',
                style: Theme.of(context).textTheme.bodySmall,
              ),
              if (transaction.note != null) ...[
                const SizedBox(height: 1),
                Text(
                  transaction.note!,
                  style: Theme.of(context).textTheme.bodySmall,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ],
              if (transaction.accountId != null &&
                  _accountCache[transaction.accountId] != null) ...[
                const SizedBox(height: 2),
                Row(
                  children: [
                    Icon(
                      IconPicker.getIcon(
                        _accountCache[transaction.accountId]!.iconKey,
                      ),
                      size: 10,
                      color: Color(
                        _accountCache[transaction.accountId]!.color,
                      ).withValues(alpha: 0.85),
                    ),
                    const SizedBox(width: 3),
                    Text(
                      _accountCache[transaction.accountId]!.name,
                      style: Theme.of(context).textTheme.bodySmall?.copyWith(
                        fontSize: 10,
                        color: Color(
                          _accountCache[transaction.accountId]!.color,
                        ).withValues(alpha: 0.85),
                      ),
                    ),
                  ],
                ),
              ],
            ],
          ),
          trailing: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            crossAxisAlignment: CrossAxisAlignment.end,
            mainAxisSize: MainAxisSize.min, // ← ADD THIS
            children: [
              Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  if (currency.pngAsset != null)
                    Image.asset(
                      currency.pngAsset!,
                      width: 13, // ← was 14
                      height: 13, // ← was 14
                      color: accentColor,
                      colorBlendMode: BlendMode.srcIn,
                    )
                  else
                    Text(
                      currency.symbol,
                      style: TextStyle(
                        fontSize: 13, // ← was 14
                        fontWeight: FontWeight.bold,
                        color: accentColor,
                      ),
                    ),
                  const SizedBox(width: 3), // ← was 4
                  Text(
                    currency.format(transaction.amount, showSymbol: false),
                    style: Theme.of(context).textTheme.labelLarge?.copyWith(
                      color: accentColor,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ],
              ),
              if (transaction.currency != CurrencyService.instance.code ||
                  currency.pngAsset != null) ...[
                const SizedBox(height: 1), // ← was 2
                Text(
                  currency.code,
                  style: Theme.of(context).textTheme.bodySmall?.copyWith(
                    fontSize: 10,
                    color: accentColor.withValues(alpha: 0.7),
                  ),
                ),
              ],
            ],
          ),
          onTap: () => _showTransactionDetails(transaction),
          onLongPress: () => _showDeleteDialog(transaction),
        ),
      ),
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

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      builder: (context) => DraggableScrollableSheet(
        initialChildSize: 0.5,
        minChildSize: 0.3,
        maxChildSize: 0.8,
        expand: false,
        builder: (context, scrollController) => SingleChildScrollView(
          controller: scrollController,
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Container(
                      width: 52,
                      height: 52,
                      decoration: BoxDecoration(
                        color:
                            (isIncome
                                    ? (Theme.of(context).brightness ==
                                              Brightness.dark
                                          ? LifeFlowPalette.darkSuccess
                                          : LifeFlowPalette.lightSuccess)
                                    : (Theme.of(context).brightness ==
                                              Brightness.dark
                                          ? LifeFlowPalette.darkDanger
                                          : LifeFlowPalette.lightDanger))
                                .withValues(alpha: 0.14),
                        borderRadius: BorderRadius.circular(16),
                      ),
                      child: Icon(
                        category != null
                            ? IconPicker.getIcon(category.iconKey)
                            : (isIncome ? Icons.add : Icons.remove),
                        color: isIncome
                            ? (Theme.of(context).brightness == Brightness.dark
                                  ? LifeFlowPalette.darkSuccess
                                  : LifeFlowPalette.lightSuccess)
                            : (Theme.of(context).brightness == Brightness.dark
                                  ? LifeFlowPalette.darkDanger
                                  : LifeFlowPalette.lightDanger),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Text(
                        category?.name ?? 'Unknown',
                        style: Theme.of(context).textTheme.headlineSmall
                            ?.copyWith(fontWeight: FontWeight.w700),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 24),

                _DetailRow(
                  icon: Icons.attach_money,
                  label: 'Amount',
                  value: currency.format(transaction.amount),
                ),
                if ((transaction.categorySplits?.length ?? 0) > 1) ...[
                  Padding(
                    padding: const EdgeInsets.only(left: 32, bottom: 8),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        for (final split in transaction.categorySplits!)
                          Padding(
                            padding: const EdgeInsets.only(top: 4),
                            child: Text(
                              '• ${_categoryCache[split.categoryId]?.name ?? 'Unknown'}: '
                              '${currency.format(split.amount)}',
                              style: Theme.of(context).textTheme.bodySmall,
                            ),
                          ),
                      ],
                    ),
                  ),
                ],
                _DetailRow(
                  icon: Icons.calendar_today,
                  label: 'Date',
                  value: _formatDate(transaction.date),
                ),
                _DetailRow(
                  icon: isIncome ? Icons.add_circle : Icons.remove_circle,
                  label: 'Type',
                  value: isIncome ? 'Income' : 'Expense',
                ),
                _DetailRow(
                  icon: Icons.business_center,
                  label: 'Scope',
                  value: transaction.scope == TransactionScope.personal
                      ? 'Personal'
                      : 'Business',
                ),
                if (transaction.currency != CurrencyService.instance.code)
                  _DetailRow(
                    icon: Icons.currency_exchange,
                    label: 'Currency',
                    value: '${currency.code} - ${currency.name}',
                  ),
                if (transaction.note != null && transaction.note!.isNotEmpty)
                  _DetailRow(
                    icon: Icons.note,
                    label: 'Note',
                    value: transaction.note!,
                  ),
                const SizedBox(height: 24),

                Row(
                  children: [
                    Expanded(
                      child: OutlinedButton.icon(
                        onPressed: () {
                          HapticFeedback.mediumImpact();
                          Navigator.pop(context);
                          _showDeleteDialog(transaction);
                        },
                        icon: const Icon(Icons.delete),
                        label: const Text('Delete'),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: OutlinedButton.icon(
                        onPressed: () {
                          HapticFeedback.mediumImpact();
                          Navigator.pop(context);
                          _copyTransaction(transaction);
                        },
                        icon: const Icon(Icons.copy),
                        label: const Text('Copy'),
                        style: OutlinedButton.styleFrom(
                          foregroundColor: Colors.blue,
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: FilledButton.icon(
                        onPressed: () async {
                          HapticFeedback.mediumImpact();
                          Navigator.pop(context);
                          final result = await Navigator.push(
                            context,
                            MaterialPageRoute(
                              builder: (context) => AddTransactionScreen(
                                transaction: transaction,
                              ),
                            ),
                          );
                          if (result == true) {
                            _loadData();
                          }
                        },
                        icon: const Icon(Icons.edit),
                        label: const Text('Edit'),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 16),
              ],
            ),
          ),
        ),
      ),
    );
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

  IconData _getCategoryIcon(String iconKey) {
    return IconPicker.getIcon(iconKey);
  }

  String _formatDate(DateTime date) {
    return '${date.day}/${date.month}/${date.year}';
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
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
