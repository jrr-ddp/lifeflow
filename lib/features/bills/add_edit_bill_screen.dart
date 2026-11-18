import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import 'package:lifeflow/data/models/currency_model.dart';
import 'package:lifeflow/services/currency_service.dart';
import 'package:lifeflow/widgets/currency_selector_dialog.dart';
import '../../core/text_suggestions/suggestion_providers.dart';
import '../../core/widgets/form_section.dart';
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
import '../../app/theme/lifeflow_theme.dart';
import '../../core/utils/category_colors.dart';
import '../../core/widgets/motion.dart';
import 'bill_schedule.dart';
import 'widgets/bill_parts.dart';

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
    _nameController.addListener(_refreshPreview);
    _amountController.addListener(_refreshPreview);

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

  void _refreshPreview() {
    if (mounted) setState(() {});
  }

  @override
  void dispose() {
    _nameController.removeListener(_refreshPreview);
    _amountController.removeListener(_refreshPreview);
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
    final colors = LifeFlowScreenTheme.bills(context);

    return Scaffold(
      backgroundColor: colors.body,
      appBar: AppBar(
        backgroundColor: colors.header,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        scrolledUnderElevation: 0,
        title: Text(isEdit ? 'Edit Bill' : 'Add Bill'),
      ),
      bottomNavigationBar: _categories.isEmpty
          ? null
          : FormSaveBar(
              colors: colors,
              loading: _loading,
              onPressed: _saveBill,
              label: isEdit ? 'Update Bill' : 'Save Bill',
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
                      child: BillPreviewCard(
                        name: _nameController.text.trim(),
                        amount:
                            double.tryParse(
                              _amountController.text.replaceAll(',', ''),
                            ) ??
                            0,
                        currency: _selectedCurrency,
                        recurrence: _recurrence,
                        dueDate: _dueDate,
                        categoryName: _selectedCategory?.name,
                        categoryIcon: _selectedCategory == null
                            ? Icons.receipt_long_rounded
                            : IconPicker.getIcon(_selectedCategory!.iconKey),
                        categoryColor: _selectedCategory == null
                            ? billToneColor(context, BillTone.soon)
                            : categoryColorFor(
                                id: _selectedCategory!.id,
                                colorValue: _selectedCategory!.colorValue,
                              ),
                        colors: colors,
                      ),
                    ),
                    const SizedBox(height: 14),
                    // Name + amount
                    FormSection(
                      colors: colors,
                      title: 'Bill',
                      icon: Icons.receipt_long_rounded,
                      children: [
                        SmartTextField(
                          controller: _nameController,
                          suggestionField: SuggestionField.billName,
                          decoration: const InputDecoration(
                            labelText: 'Bill Name',
                            hintText: 'e.g., Rent, Electricity, Netflix',
                          ),
                          validator: Validators.billName,
                          autofocus: widget.bill == null,
                        ),
                        if (!isEdit) ...[
                          const SizedBox(height: 8),
                          // One-tap common bill names.
                          Wrap(
                            spacing: 6,
                            runSpacing: 6,
                            children: [
                              for (final s in kBillNameSuggestions)
                                ActionChip(
                                  label: Text(s),
                                  visualDensity: VisualDensity.compact,
                                  onPressed: () {
                                    HapticFeedback.selectionClick();
                                    _nameController.text = s;
                                  },
                                ),
                            ],
                          ),
                        ],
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

                    // Due date, repeat, last paid
                    FormSection(
                      colors: colors,
                      title: 'Schedule',
                      icon: Icons.event_repeat_rounded,
                      children: [
                        const FormFieldLabel('Due date'),
                        FormPickerTile(
                          colors: colors,
                          value: _formatDate(_dueDate),
                          errorText: _dueDateError
                              ? 'Due date is required'
                              : null,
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
                                _dueDateError = false;
                              });
                            }
                          },
                        ),
                        const SizedBox(height: 16),
                        const FormFieldLabel('Repeats'),
                        _buildRecurrenceDropdown(),
                        if (isEdit) ...[
                          const SizedBox(height: 16),
                          const FormFieldLabel('Last paid'),
                          FormPickerTile(
                            colors: colors,
                            icon: Icons.check_circle_outline_rounded,
                            value: _lastPaidAt != null
                                ? _formatDate(_lastPaidAt!)
                                : 'Not set',
                            isPlaceholder: _lastPaidAt == null,
                            onClear: _lastPaidAt == null
                                ? null
                                : () => setState(() => _lastPaidAt = null),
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
                          ),
                        ],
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

  /// Repeat options as chips (all visible at once, one tap to choose).
  Widget _buildRecurrenceDropdown() {
    final tone = billToneColor(context, BillTone.soon);
    return Wrap(
      spacing: 8,
      runSpacing: 8,
      children: [
        for (final r in BillRecurrence.values)
          ChoiceChip(
            // "Every 3 months" + "4 times a year", so 4 cheques a year
            // isn't set as every 4 months.
            label: billTimesPerYear(r) == null
                ? Text(billRecurrenceName(r))
                : Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(billRecurrenceName(r)),
                      Text(
                        billTimesPerYear(r)!,
                        style: Theme.of(context).textTheme.labelSmall?.copyWith(
                          color: _recurrence == r
                              ? tone
                              : Theme.of(context).textTheme.bodySmall?.color,
                        ),
                      ),
                    ],
                  ),
            selected: _recurrence == r,
            showCheckmark: false,
            selectedColor: tone.withValues(alpha: 0.18),
            labelStyle: TextStyle(
              fontWeight: _recurrence == r ? FontWeight.w800 : FontWeight.w500,
              color: _recurrence == r ? tone : null,
            ),
            side: BorderSide(
              color: _recurrence == r
                  ? tone.withValues(alpha: 0.5)
                  : Theme.of(context).dividerColor,
            ),
            onSelected: (_) {
              HapticFeedback.selectionClick();
              setState(() => _recurrence = r);
            },
          ),
      ],
    );
  }

  String _formatDate(DateTime date) {
    return DateFormat('EEE, d MMM yyyy').format(date);
  }

  Widget _buildAccountDropdown() {
    return InputDecorator(
      decoration: const InputDecoration(
        labelText: 'Pay From Account (Optional)',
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
