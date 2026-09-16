import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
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
import '../../core/widgets/icon_picker.dart';
import '../../core/utils/error_handler.dart';
import '../../core/utils/validators.dart';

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
      final categories = await CategoryRepository().getByType(CategoryType.money);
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

    return Scaffold(
      appBar: AppBar(title: Text(isEdit ? 'Edit Recurring' : 'Add Recurring')),
      body: _categories.isEmpty
          ? const Center(child: CircularProgressIndicator())
          : SingleChildScrollView(
              padding: const EdgeInsets.all(16),
              child: Form(
                key: _formKey,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    // Type selector
                    SegmentedButton<TransactionType>(
                      segments: const [
                        ButtonSegment(
                          value: TransactionType.expense,
                          label: Text('Expense'),
                          icon: Icon(Icons.remove_circle_outline),
                        ),
                        ButtonSegment(
                          value: TransactionType.income,
                          label: Text('Income'),
                          icon: Icon(Icons.add_circle_outline),
                        ),
                      ],
                      selected: {_type},
                      onSelectionChanged: (Set<TransactionType> selection) {
                        setState(() => _type = selection.first);
                      },
                    ),
                    const SizedBox(height: 24),

                    // Title
                    TextFormField(
                      controller: _titleController,
                      decoration: const InputDecoration(
                        labelText: 'Title',
                        hintText: 'e.g., Monthly Salary, Weekly Groceries',
                        border: OutlineInputBorder(),
                        prefixIcon: Icon(Icons.title),
                      ),
                      validator: (value) => Validators.length(
                        value,
                        min: 2,
                        max: 50,
                        fieldName: 'Title',
                      ),
                    ),
                    const SizedBox(height: 16),

                    // Amount
                    _buildAmountFieldWithCurrency(),
                    // TextFormField(
                    //   controller: _amountController,
                    //   decoration: InputDecoration(
                    //     labelText: 'Amount',
                    //     prefixText: CurrencyService.instance.code + ' ',
                    //     border: OutlineInputBorder(),
                    //   ),
                    //   keyboardType: TextInputType.number,
                    //   validator: Validators.amount,
                    // ),
                    const SizedBox(height: 16),

                    // Category
                    InputDecorator(
                      decoration: const InputDecoration(
                        labelText: 'Category',
                        border: OutlineInputBorder(),
                        contentPadding: EdgeInsets.symmetric(
                          horizontal: 12,
                          vertical: 8,
                        ),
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
                                    color: Theme.of(
                                      context,
                                    ).colorScheme.primary,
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
                    ),
                    const SizedBox(height: 16),

                    // Frequency
                    const Text(
                      'Frequency',
                      style: TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                    const SizedBox(height: 8),
                    DropdownButtonFormField<RecurringFrequency>(
                      initialValue: _frequency,
                      decoration: const InputDecoration(
                        border: OutlineInputBorder(),
                        prefixIcon: Icon(Icons.repeat),
                        contentPadding: EdgeInsets.symmetric(
                          horizontal: 12,
                          vertical: 16,
                        ),
                      ),
                      isExpanded: true,
                      items: RecurringFrequency.values.map((freq) {
                        return DropdownMenuItem(
                          value: freq,
                          child: Text(
                            _getFrequencyName(freq),
                            overflow: TextOverflow.ellipsis,
                            maxLines: 1,
                          ),
                        );
                      }).toList(),
                      onChanged: (value) {
                        if (value != null) {
                          setState(() => _frequency = value);
                        }
                      },
                    ),
                    const SizedBox(height: 16),

                    // Start Date
                    ListTile(
                      title: const Text('Start Date'),
                      subtitle:
                          Text(_formatDate(_startDate)),
                      trailing: const Icon(Icons.calendar_today),
                      onTap: () async {
                        final date = await showDatePicker(
                          context: context,
                          initialDate: _startDate,
                          // firstDate: DateTime.now(),
                          firstDate: DateTime(2020),
                          lastDate: DateTime.now().add(
                            const Duration(days: 3650),
                          ),
                        );
                        if (date != null) {
                          setState(() => _startDate = date);
                        }
                      },
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(8),
                        side: BorderSide(
                          color: Theme.of(context).colorScheme.outline,
                        ),
                      ),
                    ),
                    const SizedBox(height: 16),

                    // End Date (Optional)
                    CheckboxListTile(
                      title: const Text('Set End Date'),
                      value: _hasEndDate,
                      onChanged: (value) {
                        setState(() {
                          _hasEndDate = value ?? false;
                          if (!_hasEndDate) {
                            _endDate = null;
                          }
                        });
                      },
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(8),
                        side: BorderSide(
                          color: Theme.of(context).colorScheme.outline,
                        ),
                      ),
                    ),
                    if (_hasEndDate) ...[
                      const SizedBox(height: 8),
                      ListTile(
                        title: const Text('End Date'),
                        subtitle: Text(
                          _endDate != null ? _formatDate(_endDate!) : 'Not set',
                        ),
                        trailing: const Icon(Icons.event),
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
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(8),
                          side: BorderSide(
                            color: Theme.of(context).colorScheme.outline,
                          ),
                        ),
                      ),
                    ],
                    const SizedBox(height: 16),

                    // Scope
                    SegmentedButton<TransactionScope>(
                      segments: const [
                        ButtonSegment(
                          value: TransactionScope.personal,
                          label: Text('Personal'),
                        ),
                        ButtonSegment(
                          value: TransactionScope.business,
                          label: Text('Business'),
                        ),
                      ],
                      selected: {_scope},
                      onSelectionChanged: (Set<TransactionScope> selection) {
                        setState(() => _scope = selection.first);
                      },
                    ),
                    const SizedBox(height: 16),

                    // Note
                    TextFormField(
                      controller: _noteController,
                      decoration: const InputDecoration(
                        labelText: 'Note (Optional)',
                        border: OutlineInputBorder(),
                      ),
                      maxLines: 3,
                      maxLength: 500,
                      validator: Validators.note,
                    ),
                    const SizedBox(height: 16),

                    // Linked account (optional)
                    if (_accounts.isNotEmpty) ...[
                      _buildAccountDropdown(),
                      const SizedBox(height: 16),
                    ],

                    // Requires Confirmation toggle
                    SwitchListTile(
                      title: const Text('Requires Confirmation'),
                      subtitle: const Text(
                        'Each occurrence will wait for your approval '
                        'before being counted — useful when date or amount varies (e.g. salary).',
                      ),
                      value: _requiresConfirmation,
                      onChanged: (v) =>
                          setState(() => _requiresConfirmation = v),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(8),
                        side: BorderSide(
                          color: Theme.of(context).colorScheme.outline,
                        ),
                      ),
                    ),
                    const SizedBox(height: 16),

                    // Info Box
                    Container(
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: Colors.blue.withValues(alpha: 0.1),
                        borderRadius: BorderRadius.circular(8),
                        border: Border.all(color: Colors.blue),
                      ),
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Icon(
                            Icons.info_outline,
                            color: Colors.blue,
                            size: 20,
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: Text(
                              _requiresConfirmation
                                  ? 'Each occurrence will appear as "Pending" until you confirm it with the actual date and amount.'
                                  : 'Auto-generated on due date. Tap refresh to generate manually.',
                              style: TextStyle(
                                fontSize: 12,
                                color: Colors.blue[900],
                                height: 1.3,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 24),

                    // Save button
                    FilledButton(
                      onPressed: _loading ? null : _save,
                      style: FilledButton.styleFrom(
                        padding: const EdgeInsets.symmetric(vertical: 16),
                      ),
                      child: _loading
                          ? const SizedBox(
                              height: 20,
                              width: 20,
                              child: CircularProgressIndicator(strokeWidth: 2),
                            )
                          : Text(
                              isEdit ? 'Update Recurring' : 'Create Recurring',
                            ),
                    ),
                  ],
                ),
              ),
            ),
    );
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
    return '${date.day}/${date.month}/${date.year}';
  }

  Widget _buildAccountDropdown() {
    return InputDecorator(
      decoration: const InputDecoration(
        labelText: 'Account (Optional)',
        border: OutlineInputBorder(),
        contentPadding: EdgeInsets.symmetric(horizontal: 12, vertical: 8),
        prefixIcon: Icon(Icons.account_balance_wallet_outlined),
      ),
      child: DropdownButtonHideUnderline(
        child: DropdownButton<Account?>(
          value: _selectedAccount,
          isExpanded: true,
          hint: const Text('No Account'),
          items: [
            const DropdownMenuItem<Account?>(value: null, child: Text('No Account')),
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
        Text(
          'Amount',
          style: Theme.of(
            context,
          ).textTheme.titleSmall?.copyWith(fontWeight: FontWeight.w600),
        ),
        const SizedBox(height: 8),

        TextFormField(
          controller: _amountController,
          decoration: InputDecoration(
            border: const OutlineInputBorder(),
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
          style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w600),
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
                color: Theme.of(context).colorScheme.primary.withValues(alpha: 0.7),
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
