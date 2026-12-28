import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lifeflow/data/models/currency_model.dart';
import 'package:lifeflow/services/currency_service.dart';
import 'package:lifeflow/widgets/currency_selector_dialog.dart';
import '../../core/widgets/form_section.dart';
import '../../core/widgets/icon_picker.dart';
import '../../app/theme/lifeflow_theme.dart';
import '../../core/utils/error_handler.dart';
import '../../core/utils/validators.dart';
import '../../data/models/account.dart';
import '../../data/repositories/account_repository.dart';
import 'widgets/account_card.dart';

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
  final _digitsController = TextEditingController();

  AccountType _type = AccountType.bankAccount;
  late String _currency;
  int _color = 0xFF4A6FA5;
  String _iconKey = 'account_balance';
  bool _loading = false;

  /// Credit cards: statement and due-date payment reminders.
  bool _cardReminders = true;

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
      _cardReminders = !account.cardRemindersOff;
      // Opening balance, or for a card: the amount already owed.
      if (account.initialBalance != 0) {
        _initialBalanceController.text = account.initialBalance.toStringAsFixed(
          2,
        );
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
      _digitsController.text = account.lastDigits ?? '';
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
    _digitsController.dispose();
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
        ..lastDigits =
            _type == AccountType.cash || _digitsController.text.trim().isEmpty
            ? null
            : _digitsController.text.trim()
        ..updatedAt = DateTime.now();

      account.initialBalance =
          double.tryParse(_initialBalanceController.text) ?? 0;
      if (_type != AccountType.creditCard) {
        account.creditLimit = null;
        account.statementClosingDay = null;
        account.paymentDueDay = null;
      } else {
        account.creditLimit = _creditLimitController.text.trim().isEmpty
            ? null
            : double.tryParse(_creditLimitController.text);
        account.statementClosingDay = _closingDayController.text.trim().isEmpty
            ? null
            : int.tryParse(_closingDayController.text);
        account.paymentDueDay = _dueDayController.text.trim().isEmpty
            ? null
            : int.tryParse(_dueDayController.text);
        account.cardRemindersOff = !_cardReminders;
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
    final colors = LifeFlowScreenTheme.accounts(context);
    final theme = Theme.of(context);

    return Scaffold(
      backgroundColor: colors.body,
      appBar: AppBar(
        backgroundColor: colors.header,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        scrolledUnderElevation: 0,
        title: Text(isEdit ? 'Edit Account' : 'Add Account'),
      ),
      bottomNavigationBar: FormSaveBar(
        colors: colors,
        loading: _loading,
        onPressed: _save,
        label: isEdit ? 'Update Account' : 'Create Account',
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(16, 16, 16, 24),
        child: Form(
          key: _formKey,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              // ── Live card preview ────────────────────────────────────────
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 4, 16, 20),
                child: AnimatedBuilder(
                  animation: Listenable.merge([
                    _nameController,
                    _digitsController,
                  ]),
                  builder: (context, _) => AccountCardFace(
                    name: _nameController.text.trim(),
                    type: _type,
                    iconKey: _iconKey,
                    color: _color,
                    currency: _currency,
                    lastDigits: _type == AccountType.cash
                        ? null
                        : _digitsController.text,
                  ),
                ),
              ),

              // ── Account ──────────────────────────────────────────────────
              FormSection(
                colors: colors,
                title: 'Account',
                icon: Icons.account_balance_outlined,
                children: [
                  TextFormField(
                    controller: _nameController,
                    decoration: const InputDecoration(
                      labelText: 'Account Name',
                      hintText: 'e.g., Main Bank, HDFC Savings, Visa Card',
                    ),
                    validator: Validators.billName,
                    autofocus: widget.account == null,
                    textCapitalization: TextCapitalization.words,
                  ),
                  const SizedBox(height: 16),
                  const FormFieldLabel('Account type'),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: AccountType.values.map((type) {
                      final isSelected = _type == type;
                      return ChoiceChip(
                        selected: isSelected,
                        avatar: Icon(
                          _typeIcon(type),
                          size: 16,
                          color: isSelected
                              ? theme.colorScheme.onPrimary
                              : theme.colorScheme.primary,
                        ),
                        label: Text(_typeLabel(type)),
                        onSelected: (_) => _onTypeChanged(type),
                        selectedColor: theme.colorScheme.primary,
                        showCheckmark: false,
                        labelStyle: TextStyle(
                          color: isSelected
                              ? theme.colorScheme.onPrimary
                              : null,
                          fontWeight: isSelected
                              ? FontWeight.w600
                              : FontWeight.normal,
                        ),
                      );
                    }).toList(),
                  ),
                  const SizedBox(height: 16),
                  _buildCurrencyField(context),
                  if (_type != AccountType.cash) ...[
                    const SizedBox(height: 16),
                    TextFormField(
                      controller: _digitsController,
                      decoration: InputDecoration(
                        labelText: 'Last 4 digits (optional)',
                        hintText: '4821',
                        helperText: isCreditCard
                            ? 'Shown as •••• 4821 on the card. Never enter the full card number.'
                            : 'Shown as •••• 4821 on the card. Never enter the full account number.',
                        helperMaxLines: 2,
                        prefixIcon: const Icon(Icons.pin_outlined),
                        counterText: '',
                      ),
                      keyboardType: TextInputType.number,
                      maxLength: 4,
                      inputFormatters: [
                        FilteringTextInputFormatter.digitsOnly,
                        LengthLimitingTextInputFormatter(4),
                      ],
                      validator: (v) {
                        final d = v?.trim() ?? '';
                        if (d.isEmpty || d.length == 4) return null;
                        return 'Enter exactly 4 digits';
                      },
                    ),
                  ],
                ],
              ),

              // ── Balance / card details ───────────────────────────────────
              FormSection(
                colors: colors,
                title: isCreditCard ? 'Card details' : 'Balance',
                icon: isCreditCard
                    ? Icons.credit_card_outlined
                    : Icons.account_balance_wallet_outlined,
                children: [
                  TextFormField(
                    controller: _initialBalanceController,
                    decoration: InputDecoration(
                      labelText: isCreditCard
                          ? 'Amount already owed'
                          : 'Opening Balance',
                      hintText: '0.00',
                      helperText: isCreditCard
                          ? 'What the card owes today (0 if fully paid)'
                          : 'Current balance when you add this account',
                      prefixIcon: Icon(
                        isCreditCard
                            ? Icons.receipt_long_outlined
                            : Icons.account_balance_outlined,
                      ),
                    ),
                    keyboardType: const TextInputType.numberWithOptions(
                      decimal: true,
                    ),
                    inputFormatters: [
                      FilteringTextInputFormatter.allow(RegExp(r'^\d*\.?\d*')),
                    ],
                    validator: (v) {
                      if (v == null || v.trim().isEmpty) return null;
                      final d = double.tryParse(v);
                      if (d == null) return 'Enter a valid number';
                      if (d < 0) {
                        return isCreditCard
                            ? 'Amount cannot be negative'
                            : 'Balance cannot be negative';
                      }
                      return null;
                    },
                  ),
                  if (isCreditCard) ...[
                    const SizedBox(height: 16),
                    TextFormField(
                      controller: _creditLimitController,
                      decoration: const InputDecoration(
                        labelText: 'Credit Limit (Optional)',
                        hintText: '0.00',
                        prefixIcon: Icon(Icons.credit_card_outlined),
                      ),
                      keyboardType: const TextInputType.numberWithOptions(
                        decimal: true,
                      ),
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
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Expanded(
                          child: TextFormField(
                            controller: _closingDayController,
                            decoration: const InputDecoration(
                              labelText: 'Stmt. Closing Day',
                              hintText: '1–28',
                              helperText: 'Day of month',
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
                    const SizedBox(height: 8),
                    Material(
                      type: MaterialType.transparency,
                      child: SwitchListTile(
                        contentPadding: EdgeInsets.zero,
                        value: _cardReminders,
                        onChanged: (v) => setState(() => _cardReminders = v),
                        secondary: const Icon(
                          Icons.notifications_active_outlined,
                        ),
                        title: const Text('Payment reminders'),
                        subtitle: const Text(
                          'On statement day, 3 days before the due day and on '
                          'the due day. Needs the payment due day.',
                        ),
                      ),
                    ),
                  ],
                ],
              ),

              // ── Colour + icon ────────────────────────────────────────────
              FormSection(
                colors: colors,
                title: 'Look',
                icon: Icons.palette_outlined,
                accent: accentColor,
                children: [
                  const FormFieldLabel('Colour'),
                  Wrap(
                    spacing: 10,
                    runSpacing: 10,
                    children: _presetColors.map((colorValue) {
                      final isSelected = _color == colorValue;
                      return GestureDetector(
                        onTap: () => setState(() => _color = colorValue),
                        child: AnimatedContainer(
                          duration: const Duration(milliseconds: 150),
                          width: 34,
                          height: 34,
                          decoration: BoxDecoration(
                            color: Color(colorValue),
                            shape: BoxShape.circle,
                            border: isSelected
                                ? Border.all(
                                    color: theme.colorScheme.onSurface,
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
                          child: isSelected
                              ? const Icon(
                                  Icons.check_rounded,
                                  size: 18,
                                  color: Colors.white,
                                )
                              : null,
                        ),
                      );
                    }).toList(),
                  ),
                  const SizedBox(height: 16),
                  const FormFieldLabel('Icon'),
                  FormPickerTile(
                    colors: colors,
                    icon: IconPicker.getIcon(_iconKey),
                    value: 'Change icon',
                    onTap: _pickIcon,
                  ),
                ],
              ),

              // ── Notes ────────────────────────────────────────────────────
              FormSection(
                colors: colors,
                title: 'Notes',
                icon: Icons.notes_rounded,
                children: [
                  TextFormField(
                    controller: _notesController,
                    decoration: const InputDecoration(
                      hintText: 'Add a note about this account (optional)',
                    ),
                    maxLines: 2,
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
