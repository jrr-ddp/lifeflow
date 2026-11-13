import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lifeflow/core/text_suggestions/suggestion_providers.dart';
import 'package:lifeflow/core/widgets/smart_text_field.dart';
import 'package:lifeflow/services/currency_service.dart';
import 'package:lifeflow/data/models/currency_model.dart';
import 'package:lifeflow/widgets/currency_selector_dialog.dart';
import '../../core/widgets/form_section.dart';
import '../../core/widgets/icon_picker.dart';
import '../../data/models/account.dart';
import '../../data/models/transaction.dart';
import '../../data/models/category.dart';
import '../../data/repositories/account_repository.dart';
import '../../data/repositories/transaction_repository.dart';
import 'package:lifeflow/services/default_account_service.dart';
import '../../data/repositories/category_repository.dart';
import '../../core/utils/error_handler.dart';
import '../../core/utils/validators.dart';
import 'package:lifeflow/app/theme/lifeflow_theme.dart';

class AddTransactionScreen extends ConsumerStatefulWidget {
  final Transaction? transaction;
  final TransactionType? initialType;
  final Map<String, dynamic>? prefilledData;

  const AddTransactionScreen({
    super.key,
    this.transaction,
    this.initialType,
    this.prefilledData,
  });

  @override
  ConsumerState<AddTransactionScreen> createState() =>
      _AddTransactionScreenState();
}

class _SplitEntry {
  Category? category;
  final TextEditingController amountController;

  _SplitEntry({this.category, String amount = ''})
    : amountController = TextEditingController(text: amount);
}

class _AddTransactionScreenState extends ConsumerState<AddTransactionScreen> {
  final _formKey = GlobalKey<FormState>();
  final _amountController = TextEditingController();
  final _noteController = TextEditingController();

  TransactionType _type = TransactionType.expense;
  TransactionScope _scope = TransactionScope.personal;
  DateTime _selectedDate = DateTime.now();
  Category? _selectedCategory;
  List<Category> _categories = [];
  List<Account> _accounts = [];
  Account? _selectedAccount;
  bool _loading = false;

  bool _isSplit = false;
  final List<_SplitEntry> _splitEntries = [];

  late String _selectedCurrency;

  @override
  void initState() {
    super.initState();
    _loadCategories();
    _loadAccounts();

    if (widget.transaction != null) {
      _amountController.text = widget.transaction!.amount.toString();
      _noteController.text = widget.transaction!.note ?? '';
      _type = widget.transaction!.type;
      _scope = widget.transaction!.scope;
      _selectedDate = widget.transaction!.date;
      _selectedCurrency = widget.transaction!.currency;
      _isSplit = widget.transaction!.categorySplits?.isNotEmpty ?? false;
    } else if (widget.prefilledData != null) {
      _amountController.text = widget.prefilledData!['amount'] ?? '';
      _noteController.text = widget.prefilledData!['note'] ?? '';
      _scope = widget.prefilledData!['scope'] ?? TransactionScope.personal;
      _selectedCurrency =
          widget.prefilledData!['currency'] ?? CurrencyService.instance.code;
      _selectedDate = widget.prefilledData!['date'] ?? DateTime.now();
      final prefilledSplits =
          widget.prefilledData!['categorySplits'] as List<CategorySplit>?;
      _isSplit = prefilledSplits?.isNotEmpty ?? false;

      if (widget.initialType != null) {
        _type = widget.initialType!;
      }
    } else {
      if (widget.initialType != null) {
        _type = widget.initialType!;
      }
      _selectedCurrency = CurrencyService.instance.code;
    }
  }

  Future<void> _loadAccounts() async {
    try {
      final accounts = await AccountRepository().getAll();
      Account? preselected;
      if (widget.transaction?.accountId != null) {
        try {
          preselected = accounts.firstWhere(
            (a) => a.id == widget.transaction!.accountId,
          );
        } catch (_) {}
      } else {
        preselected = await DefaultAccountService.getEffectiveDefault(accounts);
      }
      if (!mounted) return;
      setState(() {
        _accounts = accounts;
        if (preselected != null) {
          _selectedAccount = preselected;
          _selectedCurrency = preselected.currency;
        }
      });
    } catch (_) {}
  }

  Future<void> _loadCategories() async {
    final categories = await CategoryRepository().getByType(CategoryType.money);

    categories.sort((a, b) {
      if (a.isFavorite && !b.isFavorite) return -1;
      if (!a.isFavorite && b.isFavorite) return 1;
      return a.name.compareTo(b.name);
    });

    setState(() {
      _categories = categories;
      if (_categories.isNotEmpty) {
        if (widget.transaction != null) {
          _selectedCategory = _categories.firstWhere(
            (c) => c.id == widget.transaction!.categoryId,
            orElse: () => _categories.first,
          );
          _populateSplitEntries(widget.transaction!.categorySplits);
        } else if (widget.prefilledData != null &&
            widget.prefilledData!['categoryId'] != null) {
          _selectedCategory = _categories.firstWhere(
            (c) => c.id == widget.prefilledData!['categoryId'],
            orElse: () => _categories.first,
          );
          _populateSplitEntries(
            widget.prefilledData!['categorySplits'] as List<CategorySplit>?,
          );
        } else {
          _selectedCategory = _categories.first;
        }
      }
    });
  }

  void _populateSplitEntries(List<CategorySplit>? splits) {
    if (splits == null || splits.isEmpty) return;
    _splitEntries.clear();
    for (final split in splits) {
      final splitCategory = _categories.firstWhere(
        (c) => c.id == split.categoryId,
        orElse: () => _categories.first,
      );
      _splitEntries.add(
        _SplitEntry(category: splitCategory, amount: split.amount.toString()),
      );
    }
  }

  @override
  void dispose() {
    _amountController.dispose();
    _noteController.dispose();
    for (final entry in _splitEntries) {
      entry.amountController.dispose();
    }
    super.dispose();
  }

  double get _splitTotal => _splitEntries.fold<double>(
    0,
    (sum, entry) => sum + (double.tryParse(entry.amountController.text) ?? 0),
  );

  void _addSplitRow() {
    setState(() {
      _splitEntries.add(_SplitEntry());
    });
  }

  void _removeSplitRow(int index) {
    setState(() {
      _splitEntries[index].amountController.dispose();
      _splitEntries.removeAt(index);
    });
  }

  void _toggleSplit(bool value) {
    setState(() {
      _isSplit = value;
      if (value && _splitEntries.isEmpty) {
        _splitEntries.add(
          _SplitEntry(
            category: _selectedCategory,
            amount: _amountController.text,
          ),
        );
        _splitEntries.add(_SplitEntry());
      }
    });
  }

  Future<void> _saveTransaction() async {
    if (!_formKey.currentState!.validate()) return;

    final totalAmount = double.parse(_amountController.text);
    List<CategorySplit>? splits;

    if (_isSplit) {
      if (_splitEntries.any((e) => e.category == null)) {
        context.showWarning('Please select a category for every split');
        return;
      }
      final splitError = Validators.categorySplitTotal(
        totalAmount: totalAmount,
        splitTotal: _splitTotal,
      );
      if (splitError != null) {
        context.showWarning(splitError);
        return;
      }
      splits = _splitEntries
          .map(
            (e) => CategorySplit()
              ..categoryId = e.category!.id
              ..amount = double.tryParse(e.amountController.text) ?? 0,
          )
          .toList();
    } else if (_selectedCategory == null) {
      context.showWarning('Please select a category');
      return;
    }

    setState(() => _loading = true);

    try {
      final transaction = widget.transaction ?? Transaction();
      transaction
        ..amount = totalAmount
        ..categoryId = splits != null
            ? splits.first.categoryId
            : _selectedCategory!.id
        ..categorySplits = splits
        ..type = _type
        ..scope = _scope
        ..isPersonal = _scope == TransactionScope.personal
        ..date = _selectedDate
        ..note = _noteController.text.trim().isEmpty
            ? null
            : _noteController.text.trim()
        ..currency = _selectedCurrency
        ..accountId = _selectedAccount?.id
        ..createdAt = widget.transaction?.createdAt ?? DateTime.now()
        ..updatedAt = DateTime.now();

      final repo = TransactionRepository();
      if (widget.transaction == null) {
        await repo.create(transaction);
        if (!mounted) return;
        context.showSuccess('Transaction added successfully');
      } else {
        await repo.update(transaction);
        if (!mounted) return;
        context.showSuccess('Transaction updated successfully');
      }

      Navigator.pop(context, true);
    } catch (e) {
      ErrorHandler.logError('AddTransaction._save', e);
      if (!mounted) return;
      context.showError(e);
    } finally {
      if (mounted) {
        setState(() => _loading = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final isEdit = widget.transaction != null;
    final colors = LifeFlowScreenTheme.money(context);
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final expenseColor = isDark
        ? LifeFlowPalette.darkDanger
        : LifeFlowPalette.lightDanger;
    final incomeColor = isDark
        ? LifeFlowPalette.darkSuccess
        : LifeFlowPalette.lightSuccess;
    final typeColor = _type == TransactionType.expense
        ? expenseColor
        : incomeColor;

    return Scaffold(
      backgroundColor: colors.body,
      appBar: AppBar(
        backgroundColor: colors.header,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        scrolledUnderElevation: 0,
        title: Text(isEdit ? 'Edit Transaction' : 'Add Transaction'),
      ),
      bottomNavigationBar: _categories.isEmpty
          ? null
          : FormSaveBar(
              colors: colors,
              loading: _loading,
              onPressed: _saveTransaction,
              label: isEdit
                  ? 'Update Transaction'
                  : (_type == TransactionType.expense
                        ? 'Save Expense'
                        : 'Save Income'),
            ),
      body: _categories.isEmpty
          ? const Center(child: CircularProgressIndicator())
          : SingleChildScrollView(
              padding: const EdgeInsets.fromLTRB(16, 16, 16, 24),
              child: Form(
                key: _formKey,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    // Type + amount
                    FormSection(
                      colors: colors,
                      title: 'Amount',
                      icon: _type == TransactionType.expense
                          ? Icons.trending_down_rounded
                          : Icons.trending_up_rounded,
                      accent: typeColor,
                      children: [
                        FormToggle<TransactionType>(
                          colors: colors,
                          selected: _type,
                          onChanged: (t) => setState(() => _type = t),
                          options: [
                            FormToggleOption(
                              value: TransactionType.expense,
                              label: 'Expense',
                              icon: Icons.remove_circle_outline,
                              color: expenseColor,
                            ),
                            FormToggleOption(
                              value: TransactionType.income,
                              label: 'Income',
                              icon: Icons.add_circle_outline,
                              color: incomeColor,
                            ),
                          ],
                        ),
                        const SizedBox(height: 14),
                        _buildAmountFieldWithCurrency(),
                      ],
                    ),

                    // Category (single or split across multiple)
                    FormSection(
                      colors: colors,
                      title: 'Category',
                      icon: Icons.category_outlined,
                      children: [_buildCategorySection()],
                    ),

                    // Account, date and scope
                    FormSection(
                      colors: colors,
                      title: 'Details',
                      icon: Icons.tune_rounded,
                      children: [
                        if (_accounts.isNotEmpty) ...[
                          _buildAccountDropdown(),
                          const SizedBox(height: 16),
                        ],
                        _buildDatePicker(),
                        const SizedBox(height: 16),
                        const FormFieldLabel('Personal or business'),
                        FormToggle<TransactionScope>(
                          colors: colors,
                          selected: _scope,
                          onChanged: (s) => setState(() => _scope = s),
                          options: const [
                            FormToggleOption(
                              value: TransactionScope.personal,
                              label: 'Personal',
                              icon: Icons.person_outline,
                            ),
                            FormToggleOption(
                              value: TransactionScope.business,
                              label: 'Business',
                              icon: Icons.work_outline,
                            ),
                          ],
                        ),
                      ],
                    ),

                    // Note field
                    FormSection(
                      colors: colors,
                      title: 'Note',
                      icon: Icons.notes_rounded,
                      children: [
                        SmartTextField(
                          controller: _noteController,
                          suggestionField: SuggestionField.transactionNote,
                          decoration: const InputDecoration(
                            hintText: 'Add a note (optional)…',
                          ),
                          maxLines: 3,
                          maxLength: 500,
                          validator: Validators.note,
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
    );
  }

  Widget _buildCategorySection() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        FormToggle<bool>(
          colors: LifeFlowScreenTheme.money(context),
          selected: _isSplit,
          onChanged: _toggleSplit,
          options: const [
            FormToggleOption(
              value: false,
              label: 'Single',
              icon: Icons.label_outline,
            ),
            FormToggleOption(
              value: true,
              label: 'Split',
              icon: Icons.call_split,
            ),
          ],
        ),
        const SizedBox(height: 12),
        if (_isSplit) _buildSplitRows() else _buildCategoryDropdown(),
      ],
    );
  }

  Widget _buildCategoryDropdown() {
    return InputDecorator(
      decoration: const InputDecoration(
        contentPadding: EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      ),
      child: DropdownButtonHideUnderline(
        child: DropdownButton<Category>(
          value: _selectedCategory,
          isExpanded: true,
          icon: const Icon(Icons.arrow_drop_down),
          items: _categories.map((category) {
            return DropdownMenuItem<Category>(
              value: category,
              child: Row(
                children: [
                  if (category.isFavorite)
                    const Icon(Icons.star, size: 16, color: Colors.orange),
                  if (category.isFavorite) const SizedBox(width: 4),
                  Icon(
                    IconPicker.getIcon(category.iconKey),
                    size: 20,
                    color: Theme.of(context).colorScheme.primary,
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Text(
                      category.name,
                      style: const TextStyle(fontSize: 16),
                    ),
                  ),
                ],
              ),
            );
          }).toList(),
          onChanged: (Category? value) {
            setState(() {
              _selectedCategory = value;
            });
          },
        ),
      ),
    );
  }

  Widget _buildSplitRows() {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final totalAmount = double.tryParse(_amountController.text) ?? 0;
    final remaining = totalAmount - _splitTotal;
    final isBalanced =
        Validators.categorySplitTotal(
          totalAmount: totalAmount,
          splitTotal: _splitTotal,
        ) ==
        null;
    final currency = Currencies.fromCode(_selectedCurrency);
    final successColor = isDark
        ? LifeFlowPalette.darkSuccess
        : LifeFlowPalette.lightSuccess;
    final errorColor = Theme.of(context).colorScheme.error;
    final dividerColor = Theme.of(context).dividerColor;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(
          'Divide this amount across categories — the split amounts must add up to the total.',
          style: Theme.of(context).textTheme.bodySmall?.copyWith(
            color: Theme.of(
              context,
            ).textTheme.bodySmall?.color?.withValues(alpha: 0.7),
          ),
        ),
        const SizedBox(height: 10),
        Container(
          decoration: BoxDecoration(
            border: Border.all(color: dividerColor),
            borderRadius: BorderRadius.circular(14),
          ),
          child: Column(
            children: [
              for (int i = 0; i < _splitEntries.length; i++) ...[
                if (i > 0) Divider(height: 1, color: dividerColor),
                Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 6,
                  ),
                  child: Row(
                    children: [
                      Expanded(
                        flex: 3,
                        child: DropdownButtonHideUnderline(
                          child: DropdownButton<Category>(
                            value: _splitEntries[i].category,
                            isExpanded: true,
                            icon: const Icon(Icons.arrow_drop_down, size: 20),
                            hint: Text(
                              'Choose category',
                              style: Theme.of(context).textTheme.bodyMedium,
                            ),
                            items: _categories.map((category) {
                              return DropdownMenuItem<Category>(
                                value: category,
                                child: Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    Icon(
                                      IconPicker.getIcon(category.iconKey),
                                      size: 16,
                                      color: Theme.of(
                                        context,
                                      ).colorScheme.primary,
                                    ),
                                    const SizedBox(width: 8),
                                    Flexible(
                                      child: Text(
                                        category.name,
                                        overflow: TextOverflow.ellipsis,
                                        style: const TextStyle(fontSize: 14),
                                      ),
                                    ),
                                  ],
                                ),
                              );
                            }).toList(),
                            onChanged: (value) {
                              setState(() => _splitEntries[i].category = value);
                            },
                          ),
                        ),
                      ),
                      Container(
                        width: 1,
                        height: 28,
                        margin: const EdgeInsets.symmetric(horizontal: 8),
                        color: dividerColor,
                      ),
                      Expanded(
                        flex: 2,
                        child: TextFormField(
                          controller: _splitEntries[i].amountController,
                          keyboardType: const TextInputType.numberWithOptions(
                            decimal: true,
                          ),
                          textAlign: TextAlign.right,
                          style: const TextStyle(
                            fontSize: 15,
                            fontWeight: FontWeight.w600,
                          ),
                          decoration: InputDecoration(
                            isDense: true,
                            border: InputBorder.none,
                            prefixText: '${currency.symbol} ',
                            prefixStyle: Theme.of(context).textTheme.bodySmall,
                            hintText: '0.00',
                          ),
                          onChanged: (_) => setState(() {}),
                        ),
                      ),
                      SizedBox(
                        width: 36,
                        child: _splitEntries.length > 1
                            ? IconButton(
                                padding: EdgeInsets.zero,
                                iconSize: 20,
                                visualDensity: VisualDensity.compact,
                                icon: Icon(Icons.close, color: errorColor),
                                tooltip: 'Remove split',
                                onPressed: () => _removeSplitRow(i),
                              )
                            : null,
                      ),
                    ],
                  ),
                ),
              ],
            ],
          ),
        ),
        const SizedBox(height: 8),
        OutlinedButton.icon(
          onPressed: _addSplitRow,
          icon: const Icon(Icons.add, size: 18),
          label: const Text('Add another category'),
        ),
        const SizedBox(height: 10),
        Container(
          width: double.infinity,
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
          decoration: BoxDecoration(
            color: (isBalanced ? successColor : errorColor).withValues(
              alpha: isDark ? 0.18 : 0.1,
            ),
            borderRadius: BorderRadius.circular(10),
          ),
          child: Row(
            children: [
              Icon(
                isBalanced ? Icons.check_circle : Icons.error_outline,
                size: 18,
                color: isBalanced ? successColor : errorColor,
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  isBalanced
                      ? 'Fully allocated'
                      : remaining > 0
                      ? '${currency.format(remaining, showSymbol: false)} left to allocate'
                      : '${currency.format(remaining.abs(), showSymbol: false)} over the total',
                  style: TextStyle(
                    fontWeight: FontWeight.w600,
                    fontSize: 13,
                    color: isBalanced ? successColor : errorColor,
                  ),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildAccountDropdown() {
    return InputDecorator(
      decoration: const InputDecoration(
        labelText: 'Account (Optional)',
        contentPadding: EdgeInsets.symmetric(horizontal: 12, vertical: 8),
        prefixIcon: Icon(Icons.account_balance_wallet_outlined),
      ),
      child: DropdownButtonHideUnderline(
        child: DropdownButton<Account?>(
          value: _selectedAccount,
          isExpanded: true,
          hint: const Text('No Account'),
          items: [
            const DropdownMenuItem<Account?>(
              value: null,
              child: Text('No Account'),
            ),
            ..._accounts.map((account) {
              final accentColor = Color(account.color);
              return DropdownMenuItem<Account?>(
                value: account,
                child: Row(
                  children: [
                    Container(
                      width: 26,
                      height: 26,
                      decoration: BoxDecoration(
                        color: accentColor.withValues(alpha: 0.12),
                        borderRadius: BorderRadius.circular(7),
                      ),
                      child: Icon(
                        IconPicker.getIcon(account.iconKey),
                        color: accentColor,
                        size: 15,
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Text(
                        account.name,
                        style: const TextStyle(fontSize: 15),
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                  ],
                ),
              );
            }),
          ],
          onChanged: (account) => setState(() {
            _selectedAccount = account;
            if (account != null) _selectedCurrency = account.currency;
          }),
        ),
      ),
    );
  }

  // ✅ FIXED: Amount field - resolved overflow
  Widget _buildAmountFieldWithCurrency() {
    final currency = Currencies.fromCode(_selectedCurrency);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        TextFormField(
          controller: _amountController,
          decoration: InputDecoration(
            // ✅ FIXED: Reduced width to prevent overflow
            prefixIcon: InkWell(
              onTap: () async {
                HapticFeedback.lightImpact();
                final selected = await showDialog<Currency>(
                  context: context,
                  builder: (context) => const CurrencySelector(),
                );
                if (selected != null) {
                  setState(() {
                    _selectedCurrency = selected.code;
                  });
                }
              },
              child: Padding(
                padding: const EdgeInsets.only(left: 12, right: 8),
                child: Row(
                  mainAxisSize: MainAxisSize.min, // ✅ KEY FIX: min size
                  children: [
                    // Currency symbol/icon
                    if (currency.pngAsset != null)
                      Image.asset(
                        currency.pngAsset!,
                        width: 18,
                        height: 18,
                        color: Theme.of(context).colorScheme.primary,
                        colorBlendMode: BlendMode.srcIn,
                      )
                    else
                      Text(
                        currency.symbol,
                        style: TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.bold,
                          color: Theme.of(context).colorScheme.primary,
                        ),
                      ),
                    const SizedBox(width: 4),
                    // Currency code
                    Text(
                      currency.code,
                      style: TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w600,
                        color: Theme.of(context).colorScheme.primary,
                      ),
                    ),
                    const SizedBox(width: 2),
                    Icon(
                      Icons.arrow_drop_down,
                      size: 18,
                      color: Theme.of(context).colorScheme.primary,
                    ),
                  ],
                ),
              ),
            ),
            hintText: '0.00',
            // ✅ Add content padding to align properly
            contentPadding: const EdgeInsets.symmetric(
              horizontal: 16,
              vertical: 16,
            ),
          ),
          keyboardType: const TextInputType.numberWithOptions(decimal: true),
          style: const TextStyle(fontSize: 26, fontWeight: FontWeight.w700),
          validator: Validators.amount,
          onChanged: _isSplit ? (_) => setState(() {}) : null,
        ),

        const SizedBox(height: 6),

        Padding(
          padding: const EdgeInsets.only(left: 12),
          child: Row(
            children: [
              Icon(
                Icons.info_outline,
                size: 12,
                color: Theme.of(
                  context,
                ).colorScheme.primary.withValues(alpha: 0.7),
              ),
              const SizedBox(width: 4),
              Expanded(
                child: Text(
                  'Tap currency to change',
                  style: Theme.of(context).textTheme.bodySmall?.copyWith(
                    color: Theme.of(
                      context,
                    ).colorScheme.primary.withValues(alpha: 0.7),
                    fontSize: 11,
                  ),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  // ✅ FIXED: Date picker with visible icons
  Widget _buildDatePicker() {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const FormFieldLabel('Date'),
        Row(
          children: [
            // Today button
            Expanded(
              flex: 2,
              child: _buildDateButton(
                label: 'Today',
                icon: Icons.today,
                isSelected: _isToday(_selectedDate),
                onTap: () {
                  HapticFeedback.lightImpact();
                  setState(() => _selectedDate = DateTime.now());
                },
              ),
            ),
            const SizedBox(width: 8),

            // Yesterday button
            Expanded(
              flex: 2,
              child: _buildDateButton(
                label: 'Yesterday',
                icon: Icons.history,
                isSelected: _isYesterday(_selectedDate),
                onTap: () {
                  HapticFeedback.lightImpact();
                  setState(() {
                    _selectedDate = DateTime.now().subtract(
                      const Duration(days: 1),
                    );
                  });
                },
              ),
            ),
            const SizedBox(width: 8),

            // Pick date button
            Expanded(
              flex: 2,
              child: _buildDateButton(
                label: 'Other',
                icon: Icons.calendar_month,
                isSelected:
                    !_isToday(_selectedDate) && !_isYesterday(_selectedDate),
                onTap: () async {
                  HapticFeedback.lightImpact();
                  final date = await showDatePicker(
                    context: context,
                    initialDate: _selectedDate,
                    firstDate: DateTime(2020),
                    lastDate: DateTime.now().add(const Duration(days: 365)),
                  );
                  if (date != null) {
                    setState(() => _selectedDate = date);
                  }
                },
              ),
            ),
          ],
        ),

        const SizedBox(height: 10),

        // ✅ FIXED: Selected date display with visible icon
        Container(
          width: double.infinity,
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
          decoration: BoxDecoration(
            color: LifeFlowScreenTheme.money(context).elevatedCard,
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: Theme.of(context).dividerColor, width: 1),
          ),
          child: Row(
            children: [
              // ✅ FIXED: Icon with proper color (not hidden)
              Icon(
                Icons.event,
                size: 18,
                color: isDark
                    ? Colors
                          .white70 // Visible in dark mode
                    : Theme.of(context).colorScheme.primary,
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  _formatDate(_selectedDate),
                  style: Theme.of(
                    context,
                  ).textTheme.bodyMedium?.copyWith(fontWeight: FontWeight.w600),
                ),
              ),
              if (_isToday(_selectedDate))
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 8,
                    vertical: 2,
                  ),
                  decoration: BoxDecoration(
                    color: Theme.of(context).colorScheme.primaryContainer,
                    borderRadius: BorderRadius.circular(4),
                  ),
                  child: Text(
                    'Today',
                    style: TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.w600,
                      color: Theme.of(context).colorScheme.primary,
                    ),
                  ),
                )
              else if (_isYesterday(_selectedDate))
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 8,
                    vertical: 2,
                  ),
                  decoration: BoxDecoration(
                    color: Theme.of(context).colorScheme.secondaryContainer,
                    borderRadius: BorderRadius.circular(4),
                  ),
                  child: Text(
                    'Yesterday',
                    style: TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.w600,
                      color: Theme.of(context).colorScheme.secondary,
                    ),
                  ),
                ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildDateButton({
    required String label,
    required IconData icon,
    required bool isSelected,
    required VoidCallback onTap,
  }) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return OutlinedButton(
      onPressed: onTap,
      style: OutlinedButton.styleFrom(
        backgroundColor: isSelected
            ? Theme.of(context).colorScheme.primary.withValues(alpha: 0.10)
            : Colors.transparent,
        foregroundColor: isSelected
            ? Theme.of(context).colorScheme.primary
            : (isDark ? Colors.white70 : null),
        side: BorderSide(
          color: isSelected
              ? Theme.of(context).colorScheme.primary
              : Theme.of(context).dividerColor,
          width: isSelected ? 1.5 : 1,
        ),
        padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 8),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 20),
          const SizedBox(height: 4),
          Text(
            label,
            style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w600),
          ),
        ],
      ),
    );
  }

  bool _isToday(DateTime date) {
    final now = DateTime.now();
    return date.year == now.year &&
        date.month == now.month &&
        date.day == now.day;
  }

  bool _isYesterday(DateTime date) {
    final yesterday = DateTime.now().subtract(const Duration(days: 1));
    return date.year == yesterday.year &&
        date.month == yesterday.month &&
        date.day == yesterday.day;
  }

  String _formatDate(DateTime date) {
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final yesterday = today.subtract(const Duration(days: 1));
    final checkDate = DateTime(date.year, date.month, date.day);

    if (checkDate == today) {
      return 'Today, ${date.day}/${date.month}/${date.year}';
    } else if (checkDate == yesterday) {
      return 'Yesterday, ${date.day}/${date.month}/${date.year}';
    } else {
      const days = ['Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat', 'Sun'];
      final dayName = days[date.weekday - 1];
      return '$dayName, ${date.day}/${date.month}/${date.year}';
    }
  }
}
