import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lifeflow/data/models/currency_model.dart';
import 'package:lifeflow/services/currency_service.dart';
import 'package:lifeflow/widgets/currency_selector_dialog.dart';
import '../../core/text_suggestions/suggestion_providers.dart';
import '../../core/widgets/icon_picker.dart';
import '../../core/widgets/smart_text_field.dart';
import '../../data/models/account.dart';
import '../../data/models/bill.dart';
import '../../data/models/category.dart';
import 'package:lifeflow/services/default_account_service.dart';
import '../../data/repositories/account_repository.dart';
import '../../data/repositories/bill_repository.dart';
import '../../data/repositories/category_repository.dart';
import '../../core/utils/error_handler.dart';
import '../../core/utils/validators.dart';

class AddEditBillScreen extends ConsumerStatefulWidget {
  final Bill? bill;

  const AddEditBillScreen({super.key, this.bill});

  @override
  ConsumerState<AddEditBillScreen> createState() => _AddEditBillScreenState();
}

class _AddEditBillScreenState extends ConsumerState<AddEditBillScreen> {
  final _formKey = GlobalKey<FormState>();
  final _nameController = TextEditingController();
  final _amountController = TextEditingController();

  BillRecurrence _recurrence = BillRecurrence.monthly;
  DateTime _dueDate = DateTime.now();
  DateTime? _lastPaidAt;
  Category? _selectedCategory;
  List<Category> _categories = [];
  List<Account> _accounts = [];
  Account? _selectedAccount;
  bool _loading = false;
  bool _dueDateError = false;
  late String _selectedCurrency;

  @override
  void initState() {
    super.initState();
    _loadCategories();
    _loadAccounts();

    if (widget.bill != null) {
      _nameController.text = widget.bill!.name;
      _amountController.text = widget.bill!.amount.toString();
      _recurrence = widget.bill!.recurrence;
      _dueDate = widget.bill!.nextDueDate;
      _lastPaidAt = widget.bill!.lastPaidAt;
      _selectedCurrency = widget.bill!.currency;
    } else {
      _selectedCurrency = CurrencyService.instance.code;
    }
  }

  Future<void> _loadAccounts() async {
    try {
      final accounts = await AccountRepository().getAll();
      Account? preselected;
      if (widget.bill?.accountId != null) {
        try {
          preselected = accounts.firstWhere(
            (a) => a.id == widget.bill!.accountId,
          );
        } catch (_) {}
      } else {
        preselected = await DefaultAccountService.getEffectiveDefault(accounts);
      }
      if (!mounted) return;
      setState(() {
        _accounts = accounts;
        if (preselected != null) _selectedAccount = preselected;
      });
    } catch (_) {}
  }

  Future<void> _loadCategories() async {
    final categories = await CategoryRepository().getByType(CategoryType.money);
    setState(() {
      _categories = categories;
      if (_categories.isNotEmpty) {
        _selectedCategory = widget.bill != null
            ? _categories.firstWhere(
                (c) => c.id == widget.bill!.categoryId,
                orElse: () => _categories.first,
              )
            : _categories.first;
      }
    });
  }

  @override
  void dispose() {
    _nameController.dispose();
    _amountController.dispose();
    super.dispose();
  }

  Future<void> _saveBill() async {
    if (!_formKey.currentState!.validate()) return;
    if (_selectedCategory == null) {
      context.showWarning('Please select a category');
      return;
    }
    setState(() => _loading = true);

    try {
      final bill = widget.bill ?? Bill();
      bill
        ..name = _nameController.text
        ..amount = double.parse(_amountController.text)
        ..currency = _selectedCurrency
        ..categoryId = _selectedCategory!.id
        ..accountId = _selectedAccount?.id
        ..dueDate = _dueDate
        ..recurrence = _recurrence
        ..status = widget.bill?.status ?? BillStatus.pending
        ..nextDueDate = _dueDate
        ..lastPaidAt = _lastPaidAt
        ..createdAt = widget.bill?.createdAt ?? DateTime.now()
        ..updatedAt = DateTime.now();

      final repo = BillRepository();
      if (widget.bill == null) {
        await repo.create(bill);
        if (!mounted) return;
        context.showSuccess('Bill added successfully');
      } else {
        await repo.update(bill);
        if (!mounted) return;
        context.showSuccess('Bill updated successfully');
      }

      Navigator.pop(context, true);
    } catch (e) {
      ErrorHandler.logError('AddEditBill._save', e);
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
    final isEdit = widget.bill != null;

    return Scaffold(
      appBar: AppBar(title: Text(isEdit ? 'Edit Bill' : 'Add Bill')),
      body: _categories.isEmpty
          ? const Center(child: CircularProgressIndicator())
          : SingleChildScrollView(
              padding: const EdgeInsets.all(16),
              child: Form(
                key: _formKey,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    // Bill name
                    SmartTextField(
                      controller: _nameController,
                      suggestionField: SuggestionField.billName,
                      decoration: const InputDecoration(
                        labelText: 'Bill Name',
                        hintText: 'e.g., Rent, Electricity, Netflix',
                        border: OutlineInputBorder(),
                      ),
                      validator: Validators.billName,
                      autofocus: widget.bill == null,
                    ),
                    const SizedBox(height: 16),

                    // Amount
                    _buildAmountFieldWithCurrency(),

                    const SizedBox(height: 16),

                    // Category dropdown - FIXED VERSION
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

                    // Account selector (optional)
                    if (_accounts.isNotEmpty) ...[
                      _buildAccountDropdown(),
                      const SizedBox(height: 16),
                    ],

                    // Due date
                    const Text(
                      'Due Date',
                      style: TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                    const SizedBox(height: 8),
                    ListTile(
                      title: Text(_formatDate(_dueDate)),
                      subtitle:
                          _dueDateError // ✅ Show error
                          ? const Text(
                              'Due date is required',
                              style: TextStyle(color: Colors.red, fontSize: 12),
                            )
                          : null,
                      trailing: const Icon(Icons.calendar_today),
                      onTap: () async {
                        final date = await showDatePicker(
                          context: context,
                          initialDate: _dueDate,
                          firstDate: widget.bill != null
                              ? DateTime(2020)
                              : DateTime.now(),
                          lastDate: DateTime.now().add(
                            const Duration(days: 3650),
                          ),
                        );
                        if (date != null) {
                          setState(() {
                            _dueDate = date;
                            _dueDateError = false; // Clear error
                          });
                        }
                      },
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(8),
                        side: BorderSide(
                          color: _dueDateError
                              ? Colors.red
                              : Theme.of(
                                  context,
                                ).colorScheme.outline, //Red border if error
                        ),
                      ),
                    ),

                    const SizedBox(height: 16),

                    // Last paid date (edit mode only)
                    if (isEdit) ...[
                      const Text(
                        'Last Paid Date',
                        style: TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                      const SizedBox(height: 8),
                      ListTile(
                        title: Text(
                          _lastPaidAt != null
                              ? _formatDate(_lastPaidAt!)
                              : 'Not set',
                        ),
                        trailing: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            if (_lastPaidAt != null)
                              IconButton(
                                icon: const Icon(Icons.clear, size: 18),
                                tooltip: 'Clear last paid date',
                                onPressed: () =>
                                    setState(() => _lastPaidAt = null),
                              ),
                            const Icon(Icons.calendar_today),
                          ],
                        ),
                        onTap: () async {
                          final date = await showDatePicker(
                            context: context,
                            initialDate: _lastPaidAt ?? DateTime.now(),
                            firstDate: DateTime(2020),
                            lastDate: DateTime.now(),
                          );
                          if (date != null) {
                            setState(() => _lastPaidAt = date);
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
                    ],

                    // Recurrence dropdown
                    InputDecorator(
                      decoration: const InputDecoration(
                        labelText: 'Recurrence',
                        border: OutlineInputBorder(),
                        contentPadding: EdgeInsets.symmetric(
                          horizontal: 12,
                          vertical: 8,
                        ),
                      ),
                      child: DropdownButtonHideUnderline(
                        child: DropdownButton<BillRecurrence>(
                          value: _recurrence,
                          isExpanded: true,
                          icon: const Icon(Icons.arrow_drop_down),
                          items: const [
                            DropdownMenuItem(
                              value: BillRecurrence.oneTime,
                              child: Text('One-time'),
                            ),
                            DropdownMenuItem(
                              value: BillRecurrence.monthly,
                              child: Text('Monthly'),
                            ),
                            DropdownMenuItem(
                              value: BillRecurrence.everyTwoMonths,
                              child: Text('Every 2 Months'),
                            ),
                            DropdownMenuItem(
                              value: BillRecurrence.everyThreeMonths,
                              child: Text('Every 3 Months (Quarterly)'),
                            ),
                            DropdownMenuItem(
                              value: BillRecurrence.everyFourMonths,
                              child: Text('Every 4 Months'),
                            ),
                            DropdownMenuItem(
                              value: BillRecurrence.everySixMonths,
                              child: Text('Every 6 Months (Semi-annually)'),
                            ),
                            DropdownMenuItem(
                              value: BillRecurrence.yearly,
                              child: Text('Yearly'),
                            ),
                          ],
                          onChanged: (BillRecurrence? value) {
                            if (value != null) {
                              setState(() => _recurrence = value);
                            }
                          },
                        ),
                      ),
                    ),
                    const SizedBox(height: 24),

                    // Save button
                    FilledButton(
                      onPressed: _loading ? null : _saveBill,
                      child: _loading
                          ? const SizedBox(
                              height: 20,
                              width: 20,
                              child: CircularProgressIndicator(strokeWidth: 2),
                            )
                          : Text(isEdit ? 'Update Bill' : 'Save Bill'),
                    ),
                  ],
                ),
              ),
            ),
    );
  }

  String _formatDate(DateTime date) {
    return '${date.day}/${date.month}/${date.year}';
  }

  Widget _buildAccountDropdown() {
    return InputDecorator(
      decoration: const InputDecoration(
        labelText: 'Pay From Account (Optional)',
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
          onChanged: (account) => setState(() => _selectedAccount = account),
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
