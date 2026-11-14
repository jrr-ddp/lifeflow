import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import 'package:lifeflow/data/models/currency_model.dart';
import 'package:lifeflow/data/models/transaction.dart';
import 'package:lifeflow/services/currency_service.dart';
import 'package:lifeflow/widgets/currency_selector_dialog.dart';
import '../../data/models/account.dart';
import '../../data/models/recurring_transaction.dart';
import '../../data/models/category.dart';
import 'package:lifeflow/services/default_account_service.dart';
import '../../data/repositories/account_repository.dart';
import '../../data/repositories/recurring_transaction_repository.dart';
import '../../data/repositories/category_repository.dart';
import '../../core/widgets/form_section.dart';
import '../../core/widgets/icon_picker.dart';
import '../../app/theme/lifeflow_theme.dart';
import '../../core/utils/error_handler.dart';
import '../../core/utils/validators.dart';
import '../../core/utils/category_colors.dart';
import '../../core/widgets/motion.dart';
import 'widgets/recurring_preview.dart';

class AddRecurringScreen extends ConsumerStatefulWidget {
  final RecurringTransaction? recurring;

  const AddRecurringScreen({super.key, this.recurring});

  @override
  ConsumerState<AddRecurringScreen> createState() => _AddRecurringScreenState();
}

class _AddRecurringScreenState extends ConsumerState<AddRecurringScreen> {
  final _formKey = GlobalKey<FormState>();
  final _titleController = TextEditingController();
  final _amountController = TextEditingController();
  final _noteController = TextEditingController();

  TransactionType _type = TransactionType.expense;
  TransactionScope _scope = TransactionScope.personal;
  RecurringFrequency _frequency = RecurringFrequency.monthly;
  DateTime _startDate = DateTime.now();
  DateTime? _endDate;
  Category? _selectedCategory;
  List<Category> _categories = [];
  List<Account> _accounts = [];
  Account? _selectedAccount;
  bool _loading = false;
  bool _hasEndDate = false;
  late String _selectedCurrency;
  bool _requiresConfirmation = false;

  @override
  void initState() {
    super.initState();
    _loadCategories();
    _loadAccounts();
    // Keep the preview card in step with what is typed.
    _titleController.addListener(_refreshPreview);
    _amountController.addListener(_refreshPreview);

    if (widget.recurring != null) {
      _titleController.text = widget.recurring!.title;
      _amountController.text = widget.recurring!.amount.toString();
      _noteController.text = widget.recurring!.note ?? '';
      _type = widget.recurring!.type;
      _scope = widget.recurring!.scope;
      _frequency = widget.recurring!.frequency;
      _startDate = widget.recurring!.startDate;
      _endDate = widget.recurring!.endDate;
      _hasEndDate = _endDate != null;
      _selectedCurrency = widget.recurring!.currency;
      _requiresConfirmation = widget.recurring!.requiresConfirmation;
    } else {
      _selectedCurrency = CurrencyService.instance.code;
    }
  }

  Future<void> _loadAccounts() async {
    try {
      final accounts = await AccountRepository().getAll();
      Account? preselected;
      if (widget.recurring?.accountId != null) {
        try {
          preselected = accounts.firstWhere(
            (a) => a.id == widget.recurring!.accountId,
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
    try {
      final categories = await CategoryRepository().getByType(
        CategoryType.money,
      );
      if (!mounted) return;
      setState(() {
        _categories = categories;
        if (_categories.isNotEmpty) {
          if (widget.recurring != null) {
            _selectedCategory = _categories.firstWhere(
              (c) => c.id == widget.recurring!.categoryId,
              orElse: () => _categories.first,
            );
          } else {
            _selectedCategory = _categories.first;
          }
        }
      });
    } catch (_) {
      // DB not yet available (e.g., test environment) — continue without categories
    }
  }

  @override
  void dispose() {
    _titleController.removeListener(_refreshPreview);
    _amountController.removeListener(_refreshPreview);
    _titleController.dispose();
    _amountController.dispose();
    _noteController.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) return;
    if (_selectedCategory == null) {
      context.showWarning('Please select a category');
      return;
    }

    // Validate end date if enabled
    if (_hasEndDate && _endDate != null) {
      if (_endDate!.isBefore(_startDate)) {
        context.showWarning('End date must be after start date');
        return;
      }
    }

    setState(() => _loading = true);

    try {
      final recurring = widget.recurring ?? RecurringTransaction();
      recurring
        ..title = _titleController.text.trim()
        ..amount = double.parse(_amountController.text)
        ..currency = _selectedCurrency
        ..categoryId = _selectedCategory!.id
        ..type = _type
        ..scope = _scope
        ..frequency = _frequency
        ..startDate = _startDate
        ..endDate = _hasEndDate ? _endDate : null
        ..requiresConfirmation = _requiresConfirmation
        ..accountId = _selectedAccount?.id
        ..note = _noteController.text.trim().isEmpty
            ? null
            : _noteController.text.trim();

      final repo = RecurringTransactionRepository();
      if (widget.recurring == null) {
        await repo.create(recurring);
        if (!mounted) return;
        context.showSuccess('Recurring transaction created');
      } else {
        await repo.update(recurring);
        if (!mounted) return;
        context.showSuccess('Recurring transaction updated');
      }

      Navigator.pop(context, true);
    } catch (e) {
      ErrorHandler.logError('AddRecurring._save', e);
      if (!mounted) return;
      context.showError('Error: $e');
    } finally {
      if (mounted) {
        setState(() => _loading = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final isEdit = widget.recurring != null;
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
        title: Text(isEdit ? 'Edit Recurring' : 'Add Recurring'),
      ),
      bottomNavigationBar: _categories.isEmpty
          ? null
          : FormSaveBar(
              colors: colors,
              loading: _loading,
              onPressed: _save,
              label: isEdit ? 'Update Recurring' : 'Create Recurring',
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
                    EntranceMotion(
                      style: EntranceStyle.flip,
                      child: RecurringPreviewCard(
                        title: _titleController.text.trim(),
                        amount:
                            double.tryParse(
                              _amountController.text.replaceAll(',', ''),
                            ) ??
                            0,
                        currency: _selectedCurrency,
                        type: _type,
                        frequency: _frequency,
                        startDate: _startDate,
                        categoryName: _selectedCategory?.name,
                        categoryIcon: _selectedCategory == null
                            ? Icons.repeat_rounded
                            : IconPicker.getIcon(_selectedCategory!.iconKey),
                        categoryColor: _selectedCategory == null
                            ? typeColor
                            : categoryColorFor(
                                id: _selectedCategory!.id,
                                colorValue: _selectedCategory!.colorValue,
                              ),
                        colors: colors,
                      ),
                    ),
                    const SizedBox(height: 14),
                    // Type, title, amount
                    FormSection(
                      colors: colors,
                      title: 'Recurring',
                      icon: Icons.autorenew_rounded,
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
                        const SizedBox(height: 16),
                        TextFormField(
                          controller: _titleController,
                          decoration: const InputDecoration(
                            labelText: 'Title',
                            hintText: 'e.g., Monthly Salary, Weekly Groceries',
                            prefixIcon: Icon(Icons.title),
                          ),
                          validator: (value) => Validators.length(
                            value,
                            min: 2,
                            max: 50,
                            fieldName: 'Title',
                          ),
                        ),
                        const SizedBox(height: 8),
                        // One-tap common titles.
                        Wrap(
                          spacing: 6,
                          runSpacing: 6,
                          children: [
                            for (final s in recurringTitleSuggestions(_type))
                              ActionChip(
                                label: Text(s),
                                visualDensity: VisualDensity.compact,
                                onPressed: () {
                                  HapticFeedback.selectionClick();
                                  _titleController.text = s;
                                },
                              ),
                          ],
                        ),
                        const SizedBox(height: 16),
                        _buildAmountFieldWithCurrency(),
                      ],
                    ),

                    // Category + account
                    FormSection(
                      colors: colors,
                      title: 'Category & account',
                      icon: Icons.category_outlined,
                      children: [
                        _buildCategoryDropdown(),
                        if (_accounts.isNotEmpty) ...[
                          const SizedBox(height: 16),
                          _buildAccountDropdown(),
                        ],
                      ],
                    ),

                    // Frequency, start / end date
                    FormSection(
                      colors: colors,
                      title: 'Schedule',
                      icon: Icons.event_repeat_rounded,
                      children: [
                        const FormFieldLabel('Repeats'),
                        Wrap(
                          spacing: 8,
                          runSpacing: 8,
                          children: [
                            for (final freq in RecurringFrequency.values)
                              ChoiceChip(
                                label: Text(_getFrequencyName(freq)),
                                selected: _frequency == freq,
                                showCheckmark: false,
                                selectedColor: typeColor.withValues(
                                  alpha: 0.18,
                                ),
                                labelStyle: TextStyle(
                                  fontWeight: _frequency == freq
                                      ? FontWeight.w800
                                      : FontWeight.w500,
                                  color: _frequency == freq ? typeColor : null,
                                ),
                                side: BorderSide(
                                  color: _frequency == freq
                                      ? typeColor.withValues(alpha: 0.5)
                                      : Theme.of(context).dividerColor,
                                ),
                                onSelected: (_) {
                                  HapticFeedback.selectionClick();
                                  setState(() => _frequency = freq);
                                },
                              ),
                          ],
                        ),
                        const SizedBox(height: 16),
                        const FormFieldLabel('Start date'),
                        FormPickerTile(
                          colors: colors,
                          value: _formatDate(_startDate),
                          onTap: () async {
                            final date = await showDatePicker(
                              context: context,
                              initialDate: _startDate,
                              firstDate: DateTime(2020),
                              lastDate: DateTime.now().add(
                                const Duration(days: 3650),
                              ),
                            );
                            if (date != null) {
                              setState(() => _startDate = date);
                            }
                          },
                        ),
                        const SizedBox(height: 8),
                        SwitchListTile(
                          contentPadding: const EdgeInsets.only(left: 2),
                          title: const Text('Set an end date'),
                          value: _hasEndDate,
                          onChanged: (value) => setState(() {
                            _hasEndDate = value;
                            if (!_hasEndDate) _endDate = null;
                          }),
                        ),
                        if (_hasEndDate)
                          FormPickerTile(
                            colors: colors,
                            icon: Icons.event_busy_rounded,
                            value: _endDate != null
                                ? _formatDate(_endDate!)
                                : 'Pick an end date',
                            isPlaceholder: _endDate == null,
                            onTap: () async {
                              final date = await showDatePicker(
                                context: context,
                                initialDate:
                                    _endDate ??
                                    _startDate.add(const Duration(days: 365)),
                                firstDate: _startDate,
                                lastDate: DateTime.now().add(
                                  const Duration(days: 3650),
                                ),
                              );
                              if (date != null) {
                                setState(() => _endDate = date);
                              }
                            },
                          ),
                      ],
                    ),

                    // Scope, confirmation, note
                    FormSection(
                      colors: colors,
                      title: 'Options',
                      icon: Icons.tune_rounded,
                      children: [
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
                        const SizedBox(height: 8),
                        SwitchListTile(
                          contentPadding: const EdgeInsets.only(left: 2),
                          title: const Text('Requires confirmation'),
                          subtitle: Text(
                            _requiresConfirmation
                                ? 'Each occurrence shows as "Pending" until '
                                      'you confirm the actual date and amount.'
                                : 'Added automatically on the due date. Turn '
                                      'on when the date or amount varies '
                                      '(e.g. salary).',
                            style: Theme.of(context).textTheme.bodySmall,
                          ),
                          value: _requiresConfirmation,
                          onChanged: (v) =>
                              setState(() => _requiresConfirmation = v),
                        ),
                        const SizedBox(height: 8),
                        TextFormField(
                          controller: _noteController,
                          decoration: const InputDecoration(
                            labelText: 'Note (Optional)',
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

  Widget _buildCategoryDropdown() {
    return InputDecorator(
      decoration: const InputDecoration(
        labelText: 'Category',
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
            setState(() => _selectedCategory = value);
          },
        ),
      ),
    );
  }

  void _refreshPreview() {
    if (mounted) setState(() {});
  }

  String _getFrequencyName(RecurringFrequency frequency) {
    switch (frequency) {
      case RecurringFrequency.daily:
        return 'Daily';
      case RecurringFrequency.weekly:
        return 'Weekly';
      case RecurringFrequency.biWeekly:
        return 'Bi-weekly (Every 2 weeks)';
      case RecurringFrequency.monthly:
        return 'Monthly';
      case RecurringFrequency.quarterly:
        return 'Quarterly (Every 3 months)';
      case RecurringFrequency.semiAnnually:
        return 'Semi-annually (Every 6 months)';
      case RecurringFrequency.yearly:
        return 'Yearly';
    }
  }

  String _formatDate(DateTime date) {
    return DateFormat('EEE, d MMM yyyy').format(date);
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
                    Text(
                      account.currency,
                      style: TextStyle(
                        fontSize: 11,
                        color: Theme.of(context).colorScheme.onSurfaceVariant,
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

  Widget _buildAmountFieldWithCurrency() {
    final currency = Currencies.fromCode(_selectedCurrency);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        TextFormField(
          controller: _amountController,
          decoration: InputDecoration(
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
                  mainAxisSize: MainAxisSize.min,
                  children: [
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
            contentPadding: const EdgeInsets.symmetric(
              horizontal: 16,
              vertical: 16,
            ),
          ),
          keyboardType: const TextInputType.numberWithOptions(decimal: true),
          style: const TextStyle(fontSize: 26, fontWeight: FontWeight.w700),
          validator: Validators.amount,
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
}
