import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lifeflow/data/models/currency_model.dart';
import 'package:lifeflow/services/currency_service.dart';
import 'package:lifeflow/widgets/currency_selector_dialog.dart';
import '../../core/widgets/icon_picker.dart';
import '../../core/utils/error_handler.dart';
import '../../core/utils/validators.dart';
import '../../data/models/account.dart';
import '../../data/repositories/account_repository.dart';

class AddEditAccountScreen extends ConsumerStatefulWidget {
  final Account? account;

  const AddEditAccountScreen({super.key, this.account});

  @override
  ConsumerState<AddEditAccountScreen> createState() =>
      _AddEditAccountScreenState();
}

class _AddEditAccountScreenState extends ConsumerState<AddEditAccountScreen> {
  final _formKey = GlobalKey<FormState>();
  final _nameController = TextEditingController();
  final _initialBalanceController = TextEditingController();
  final _creditLimitController = TextEditingController();
  final _closingDayController = TextEditingController();
  final _dueDayController = TextEditingController();
  final _notesController = TextEditingController();

  AccountType _type = AccountType.bankAccount;
  late String _currency;
  int _color = 0xFF4A6FA5;
  String _iconKey = 'account_balance';
  bool _loading = false;

  static const List<int> _presetColors = [
    0xFF4A6FA5, // Blue
    0xFF5E8F78, // Green
    0xFFB59A6A, // Amber
    0xFF8C82B8, // Purple
    0xFF5B8FA3, // Teal
    0xFFB86C6C, // Red
    0xFF7A7A7A, // Gray
    0xFFE07B5A, // Orange
  ];

  static const Map<AccountType, String> _defaultIcons = {
    AccountType.bankAccount: 'account_balance',
    AccountType.savings: 'savings',
    AccountType.creditCard: 'credit_card',
    AccountType.cash: 'local_atm',
    AccountType.wallet: 'payment',
  };

  static const Map<AccountType, int> _defaultColors = {
    AccountType.bankAccount: 0xFF4A6FA5,
    AccountType.savings: 0xFF5E8F78,
    AccountType.creditCard: 0xFFB59A6A,
    AccountType.cash: 0xFF5B8FA3,
    AccountType.wallet: 0xFF8C82B8,
  };

  @override
  void initState() {
    super.initState();
    final account = widget.account;
    if (account != null) {
      _nameController.text = account.name;
      _type = account.type;
      _currency = account.currency;
      _color = account.color;
      _iconKey = account.iconKey;
      if (account.type != AccountType.creditCard &&
          account.initialBalance != 0) {
        _initialBalanceController.text =
            account.initialBalance.toStringAsFixed(2);
      }
      if (account.creditLimit != null) {
        _creditLimitController.text = account.creditLimit!.toStringAsFixed(2);
      }
      if (account.statementClosingDay != null) {
        _closingDayController.text = account.statementClosingDay.toString();
      }
      if (account.paymentDueDay != null) {
        _dueDayController.text = account.paymentDueDay.toString();
      }
      _notesController.text = account.notes ?? '';
    } else {
      _currency = CurrencyService.instance.code;
    }
  }

  @override
  void dispose() {
    _nameController.dispose();
    _initialBalanceController.dispose();
    _creditLimitController.dispose();
    _closingDayController.dispose();
    _dueDayController.dispose();
    _notesController.dispose();
    super.dispose();
  }

  void _onTypeChanged(AccountType type) {
    setState(() {
      _type = type;
      // Auto-apply defaults only when creating a new account
      if (widget.account == null) {
        _iconKey = _defaultIcons[type]!;
        _color = _defaultColors[type]!;
      }
    });
  }

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() => _loading = true);

    try {
      final account = widget.account ?? Account();
      account
        ..name = _nameController.text.trim()
        ..type = _type
        ..currency = _currency
        ..color = _color
        ..iconKey = _iconKey
        ..notes = _notesController.text.trim().isEmpty
            ? null
            : _notesController.text.trim()
        ..updatedAt = DateTime.now();

      if (_type != AccountType.creditCard) {
        account.initialBalance =
            double.tryParse(_initialBalanceController.text) ?? 0;
        account.creditLimit = null;
        account.statementClosingDay = null;
        account.paymentDueDay = null;
      } else {
        account.initialBalance = 0;
        account.creditLimit =
            _creditLimitController.text.trim().isEmpty
                ? null
                : double.tryParse(_creditLimitController.text);
        account.statementClosingDay =
            _closingDayController.text.trim().isEmpty
                ? null
                : int.tryParse(_closingDayController.text);
        account.paymentDueDay =
            _dueDayController.text.trim().isEmpty
                ? null
                : int.tryParse(_dueDayController.text);
      }

      final repo = AccountRepository();
      if (widget.account == null) {
        account.createdAt = DateTime.now();
        await repo.create(account);
        if (!mounted) return;
        context.showSuccess('Account created successfully');
      } else {
        await repo.update(account);
        if (!mounted) return;
        context.showSuccess('Account updated successfully');
      }

      Navigator.pop(context, true);
    } catch (e) {
      ErrorHandler.logError('AddEditAccount._save', e);
      if (!mounted) return;
      context.showError(e);
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final isEdit = widget.account != null;
    final isCreditCard = _type == AccountType.creditCard;
    final accentColor = Color(_color);

    return Scaffold(
      appBar: AppBar(title: Text(isEdit ? 'Edit Account' : 'Add Account')),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Form(
          key: _formKey,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              // ── Icon preview ─────────────────────────────────────────────
              Center(
                child: Container(
                  width: 72,
                  height: 72,
                  decoration: BoxDecoration(
                    color: accentColor.withValues(alpha: 0.15),
                    borderRadius: BorderRadius.circular(20),
                    border: Border.all(
                      color: accentColor.withValues(alpha: 0.4),
                      width: 1.5,
                    ),
                  ),
                  child: Icon(
                    IconPicker.getIcon(_iconKey),
                    color: accentColor,
                    size: 32,
                  ),
                ),
              ),
              const SizedBox(height: 20),

              // ── Account Name ─────────────────────────────────────────────
              TextFormField(
                controller: _nameController,
                decoration: const InputDecoration(
                  labelText: 'Account Name',
                  hintText: 'e.g., Main Bank, HDFC Savings, Visa Card',
                  border: OutlineInputBorder(),
                ),
                validator: Validators.billName,
                autofocus: widget.account == null,
                textCapitalization: TextCapitalization.words,
              ),
              const SizedBox(height: 16),

              // ── Account Type ─────────────────────────────────────────────
              const Text(
                'Account Type',
                style: TextStyle(fontSize: 13, fontWeight: FontWeight.w500),
              ),
              const SizedBox(height: 8),
              SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                child: Row(
                  children: AccountType.values.map((type) {
                    final isSelected = _type == type;
                    return Padding(
                      padding: const EdgeInsets.only(right: 8),
                      child: ChoiceChip(
                        selected: isSelected,
                        avatar: Icon(
                          _typeIcon(type),
                          size: 16,
                          color: isSelected
                              ? Theme.of(context).colorScheme.onPrimary
                              : Theme.of(context).colorScheme.primary,
                        ),
                        label: Text(_typeLabel(type)),
                        onSelected: (_) => _onTypeChanged(type),
                        selectedColor: Theme.of(context).colorScheme.primary,
                        labelStyle: TextStyle(
                          color: isSelected
                              ? Theme.of(context).colorScheme.onPrimary
                              : null,
                          fontWeight:
                              isSelected ? FontWeight.w600 : FontWeight.normal,
                        ),
                      ),
                    );
                  }).toList(),
                ),
              ),
              const SizedBox(height: 16),

              // ── Currency ─────────────────────────────────────────────────
              _buildCurrencyField(context),
              const SizedBox(height: 16),

              // ── Opening Balance (non-credit-card only) ───────────────────
              if (!isCreditCard) ...[
                TextFormField(
                  controller: _initialBalanceController,
                  decoration: const InputDecoration(
                    labelText: 'Opening Balance',
                    hintText: '0.00',
                    helperText:
                        'Current balance when you add this account',
                    border: OutlineInputBorder(),
                    prefixIcon: Icon(Icons.account_balance_outlined),
                  ),
                  keyboardType:
                      const TextInputType.numberWithOptions(decimal: true),
                  inputFormatters: [
                    FilteringTextInputFormatter.allow(
                      RegExp(r'^\d*\.?\d*'),
                    ),
                  ],
                  validator: (v) {
                    if (v == null || v.trim().isEmpty) return null;
                    final d = double.tryParse(v);
                    if (d == null) return 'Enter a valid number';
                    if (d < 0) return 'Balance cannot be negative';
                    return null;
                  },
                ),
                const SizedBox(height: 16),
              ],

              // ── Credit Card fields ───────────────────────────────────────
              if (isCreditCard) ...[
                TextFormField(
                  controller: _creditLimitController,
                  decoration: const InputDecoration(
                    labelText: 'Credit Limit (Optional)',
                    hintText: '0.00',
                    border: OutlineInputBorder(),
                    prefixIcon: Icon(Icons.credit_card_outlined),
                  ),
                  keyboardType:
                      const TextInputType.numberWithOptions(decimal: true),
                  inputFormatters: [
                    FilteringTextInputFormatter.allow(
                      RegExp(r'^\d*\.?\d*'),
                    ),
                  ],
                  validator: (v) {
                    if (v == null || v.trim().isEmpty) return null;
                    final d = double.tryParse(v);
                    if (d == null) return 'Enter a valid number';
                    if (d <= 0) return 'Limit must be greater than 0';
                    return null;
                  },
                ),
                const SizedBox(height: 16),
                Row(
                  children: [
                    Expanded(
                      child: TextFormField(
                        controller: _closingDayController,
                        decoration: const InputDecoration(
                          labelText: 'Stmt. Closing Day',
                          hintText: '1–28',
                          helperText: 'Day of month',
                          border: OutlineInputBorder(),
                        ),
                        keyboardType: TextInputType.number,
                        inputFormatters: [
                          FilteringTextInputFormatter.digitsOnly,
                          LengthLimitingTextInputFormatter(2),
                        ],
                        validator: _validateDay,
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: TextFormField(
                        controller: _dueDayController,
                        decoration: const InputDecoration(
                          labelText: 'Payment Due Day',
                          hintText: '1–28',
                          helperText: 'Day of month',
                          border: OutlineInputBorder(),
                        ),
                        keyboardType: TextInputType.number,
                        inputFormatters: [
                          FilteringTextInputFormatter.digitsOnly,
                          LengthLimitingTextInputFormatter(2),
                        ],
                        validator: _validateDay,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 16),
              ],

              // ── Color Picker ─────────────────────────────────────────────
              const Text(
                'Color',
                style: TextStyle(fontSize: 13, fontWeight: FontWeight.w500),
              ),
              const SizedBox(height: 8),
              Row(
                children: _presetColors.map((colorValue) {
                  final isSelected = _color == colorValue;
                  return Padding(
                    padding: const EdgeInsets.only(right: 10),
                    child: GestureDetector(
                      onTap: () => setState(() => _color = colorValue),
                      child: AnimatedContainer(
                        duration: const Duration(milliseconds: 150),
                        width: 32,
                        height: 32,
                        decoration: BoxDecoration(
                          color: Color(colorValue),
                          shape: BoxShape.circle,
                          border: isSelected
                              ? Border.all(
                                  color:
                                      Theme.of(context).colorScheme.onSurface,
                                  width: 2.5,
                                )
                              : null,
                          boxShadow: isSelected
                              ? [
                                  BoxShadow(
                                    color: Color(
                                      colorValue,
                                    ).withValues(alpha: 0.5),
                                    blurRadius: 6,
                                    spreadRadius: 1,
                                  ),
                                ]
                              : null,
                        ),
                      ),
                    ),
                  );
                }).toList(),
              ),
              const SizedBox(height: 16),

              // ── Icon Picker ──────────────────────────────────────────────
              const Text(
                'Icon',
                style: TextStyle(fontSize: 13, fontWeight: FontWeight.w500),
              ),
              const SizedBox(height: 8),
              OutlinedButton.icon(
                onPressed: _pickIcon,
                icon: Icon(IconPicker.getIcon(_iconKey), color: accentColor),
                label: const Text('Change Icon'),
                style: OutlinedButton.styleFrom(
                  alignment: Alignment.centerLeft,
                  padding: const EdgeInsets.symmetric(
                    horizontal: 16,
                    vertical: 14,
                  ),
                ),
              ),
              const SizedBox(height: 16),

              // ── Notes ────────────────────────────────────────────────────
              TextFormField(
                controller: _notesController,
                decoration: const InputDecoration(
                  labelText: 'Notes (Optional)',
                  hintText: 'Add a note about this account',
                  border: OutlineInputBorder(),
                  prefixIcon: Icon(Icons.notes_outlined),
                ),
                maxLines: 2,
                validator: Validators.note,
              ),
              const SizedBox(height: 28),

              // ── Save Button ──────────────────────────────────────────────
              FilledButton(
                onPressed: _loading ? null : _save,
                child: _loading
                    ? const SizedBox(
                        height: 20,
                        width: 20,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      )
                    : Text(isEdit ? 'Update Account' : 'Create Account'),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildCurrencyField(BuildContext context) {
    final currency = Currencies.fromCode(_currency);
    return InkWell(
      onTap: () async {
        HapticFeedback.lightImpact();
        final selected = await showDialog<Currency>(
          context: context,
          builder: (context) => const CurrencySelector(),
        );
        if (selected != null) {
          setState(() => _currency = selected.code);
        }
      },
      borderRadius: BorderRadius.circular(20),
      child: InputDecorator(
        decoration: const InputDecoration(
          labelText: 'Currency',
          border: OutlineInputBorder(),
          contentPadding: EdgeInsets.symmetric(horizontal: 16, vertical: 14),
        ),
        child: Row(
          children: [
            if (currency.pngAsset != null)
              Image.asset(
                currency.pngAsset!,
                width: 20,
                height: 20,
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
            const SizedBox(width: 8),
            Expanded(
              child: Text(
                '${currency.code} — ${currency.name}',
                style: const TextStyle(fontSize: 15),
                overflow: TextOverflow.ellipsis,
              ),
            ),
            Icon(
              Icons.arrow_drop_down,
              color: Theme.of(context).colorScheme.primary,
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _pickIcon() async {
    await showDialog<void>(
      context: context,
      builder: (context) => IconPicker(
        selectedIcon: _iconKey,
        onIconSelected: (key) => setState(() => _iconKey = key),
      ),
    );
  }

  String? _validateDay(String? value) {
    if (value == null || value.trim().isEmpty) return null;
    final day = int.tryParse(value);
    if (day == null || day < 1 || day > 28) {
      return 'Enter a day between 1 and 28';
    }
    return null;
  }

  String _typeLabel(AccountType type) {
    switch (type) {
      case AccountType.bankAccount:
        return 'Bank Account';
      case AccountType.savings:
        return 'Savings';
      case AccountType.creditCard:
        return 'Credit Card';
      case AccountType.cash:
        return 'Cash';
      case AccountType.wallet:
        return 'Wallet';
    }
  }

  IconData _typeIcon(AccountType type) {
    switch (type) {
      case AccountType.bankAccount:
        return Icons.account_balance;
      case AccountType.savings:
        return Icons.savings;
      case AccountType.creditCard:
        return Icons.credit_card;
      case AccountType.cash:
        return Icons.payments;
      case AccountType.wallet:
        return Icons.account_balance_wallet;
    }
  }
}
