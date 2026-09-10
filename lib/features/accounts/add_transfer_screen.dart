import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lifeflow/data/models/currency_model.dart';
import 'package:lifeflow/services/currency_service.dart';
import 'package:lifeflow/widgets/currency_selector_dialog.dart';
import '../../core/text_suggestions/suggestion_providers.dart';
import '../../core/utils/error_handler.dart';
import '../../core/utils/validators.dart';
import '../../core/widgets/icon_picker.dart';
import '../../core/widgets/smart_text_field.dart';
import '../../data/models/account.dart';
import '../../data/models/transfer.dart';
import '../../data/repositories/account_repository.dart';
import '../../data/repositories/transfer_repository.dart';

class AddTransferScreen extends ConsumerStatefulWidget {
  /// Pre-select this as the "from" account when opening the screen.
  final Account? fromAccount;

  /// Pass an existing transfer to edit it.
  final Transfer? transfer;

  const AddTransferScreen({super.key, this.fromAccount, this.transfer});

  @override
  ConsumerState<AddTransferScreen> createState() => _AddTransferScreenState();
}

class _AddTransferScreenState extends ConsumerState<AddTransferScreen> {
  final _formKey = GlobalKey<FormState>();
  final _amountController = TextEditingController();
  final _noteController = TextEditingController();

  List<Account> _accounts = [];
  Account? _fromAccount;
  Account? _toAccount;
  DateTime _date = DateTime.now();
  late String _currency;
  bool _loading = false;
  bool _loadingAccounts = true;

  @override
  void initState() {
    super.initState();
    _currency = CurrencyService.instance.code;
    if (widget.transfer != null) {
      _amountController.text =
          widget.transfer!.amount.toStringAsFixed(2);
      _noteController.text = widget.transfer!.note ?? '';
      _date = widget.transfer!.date;
      _currency = widget.transfer!.currency;
    }
    _loadAccounts();
  }

  Future<void> _loadAccounts() async {
    try {
      final accounts = await AccountRepository().getAll();
      setState(() {
        _accounts = accounts;
        _loadingAccounts = false;

        if (widget.transfer != null) {
          // Edit mode: restore the accounts from stored IDs
          try {
            _fromAccount = accounts.firstWhere(
              (a) => a.id == widget.transfer!.fromAccountId,
            );
          } catch (_) {}
          try {
            _toAccount = accounts.firstWhere(
              (a) => a.id == widget.transfer!.toAccountId,
            );
          } catch (_) {}
        } else {
          // Create mode: resolve fromAccount by ID from the freshly loaded list.
          // widget.fromAccount is a different object instance (from accountsProvider),
          // so reference equality fails in DropdownButton — match by id instead.
          if (widget.fromAccount != null) {
            try {
              _fromAccount = accounts.firstWhere(
                (a) => a.id == widget.fromAccount!.id,
              );
            } catch (_) {
              _fromAccount = accounts.isNotEmpty ? accounts.first : null;
            }
          } else {
            _fromAccount = accounts.isNotEmpty ? accounts.first : null;
          }

          // Default "to" to a different account from "from"
          if (accounts.length > 1 && _fromAccount != null) {
            _toAccount = accounts.firstWhere(
              (a) => a.id != _fromAccount!.id,
              orElse: () => accounts.first,
            );
          }
        }
      });
    } catch (e) {
      setState(() => _loadingAccounts = false);
      if (mounted) context.showError(e);
    }
  }

  @override
  void dispose() {
    _amountController.dispose();
    _noteController.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) return;
    if (_fromAccount == null) {
      context.showWarning('Please select the source account');
      return;
    }
    if (_toAccount == null) {
      context.showWarning('Please select the destination account');
      return;
    }
    if (_fromAccount!.id == _toAccount!.id) {
      context.showWarning(
        'Source and destination accounts must be different',
      );
      return;
    }
    if (_fromAccount!.currency != _toAccount!.currency) {
      context.showWarning(
        'Both accounts must use the same currency. '
        'Multi-currency transfers will be supported in a future update.',
      );
      return;
    }

    setState(() => _loading = true);
    try {
      final transfer = widget.transfer ?? Transfer();
      transfer
        ..fromAccountId = _fromAccount!.id
        ..toAccountId = _toAccount!.id
        ..amount = double.parse(_amountController.text)
        ..currency = _currency
        ..date = _date
        ..note = _noteController.text.trim().isEmpty
            ? null
            : _noteController.text.trim();

      final repo = TransferRepository();
      if (widget.transfer == null) {
        await repo.create(transfer);
        if (!mounted) return;
        context.showSuccess('Transfer recorded successfully');
      } else {
        await repo.update(transfer);
        if (!mounted) return;
        context.showSuccess('Transfer updated successfully');
      }

      Navigator.pop(context, true);
    } catch (e) {
      ErrorHandler.logError('AddTransfer._save', e);
      if (!mounted) return;
      context.showError(e);
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final isEdit = widget.transfer != null;

    return Scaffold(
      appBar: AppBar(
        title: Text(isEdit ? 'Edit Transfer' : 'New Transfer'),
      ),
      body: _loadingAccounts
          ? const Center(child: CircularProgressIndicator())
          : _accounts.length < 2
              ? _buildInsufficientAccountsState(context)
              : SingleChildScrollView(
                  padding: const EdgeInsets.all(16),
                  child: Form(
                    key: _formKey,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        // ── Visual from → to summary ───────────────────────
                        _buildTransferFlowHeader(context),
                        const SizedBox(height: 24),

                        // ── From Account ───────────────────────────────────
                        _buildAccountDropdown(
                          label: 'From Account',
                          value: _fromAccount,
                          onChanged: (a) {
                            setState(() {
                              _fromAccount = a;
                              if (_toAccount?.id == a?.id) _toAccount = null;
                            });
                          },
                          excludeId: _toAccount?.id,
                        ),
                        const SizedBox(height: 12),

                        // ── Swap button ────────────────────────────────────
                        Center(
                          child: IconButton.filledTonal(
                            onPressed: () {
                              setState(() {
                                final tmp = _fromAccount;
                                _fromAccount = _toAccount;
                                _toAccount = tmp;
                              });
                            },
                            icon: const Icon(Icons.swap_vert),
                            tooltip: 'Swap accounts',
                          ),
                        ),
                        const SizedBox(height: 12),

                        // ── To Account ─────────────────────────────────────
                        _buildAccountDropdown(
                          label: 'To Account',
                          value: _toAccount,
                          onChanged: (a) {
                            setState(() {
                              _toAccount = a;
                              if (_fromAccount?.id == a?.id) {
                                _fromAccount = null;
                              }
                            });
                          },
                          excludeId: _fromAccount?.id,
                        ),
                        const SizedBox(height: 20),

                        // ── Amount ─────────────────────────────────────────
                        _buildAmountField(context),
                        const SizedBox(height: 16),

                        // ── Date ───────────────────────────────────────────
                        _buildDateField(context),
                        const SizedBox(height: 16),

                        // ── Note ───────────────────────────────────────────
                        SmartTextField(
                          controller: _noteController,
                          suggestionField: SuggestionField.transferNote,
                          decoration: const InputDecoration(
                            labelText: 'Note (Optional)',
                            hintText:
                                'e.g., Credit card payment, savings top-up',
                            border: OutlineInputBorder(),
                            prefixIcon: Icon(Icons.notes_outlined),
                          ),
                          validator: Validators.note,
                        ),
                        const SizedBox(height: 28),

                        // ── Save ───────────────────────────────────────────
                        FilledButton(
                          onPressed: _loading ? null : _save,
                          child: _loading
                              ? const SizedBox(
                                  height: 20,
                                  width: 20,
                                  child: CircularProgressIndicator(
                                    strokeWidth: 2,
                                  ),
                                )
                              : Text(
                                  isEdit
                                      ? 'Update Transfer'
                                      : 'Record Transfer',
                                ),
                        ),
                      ],
                    ),
                  ),
                ),
    );
  }

  Widget _buildTransferFlowHeader(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    final currencyMismatch = _fromAccount != null &&
        _toAccount != null &&
        _fromAccount!.currency != _toAccount!.currency;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: colorScheme.primary.withValues(alpha: 0.06),
            borderRadius: BorderRadius.circular(16),
            border: Border.all(
              color: currencyMismatch
                  ? colorScheme.error.withValues(alpha: 0.5)
                  : colorScheme.primary.withValues(alpha: 0.15),
            ),
          ),
          child: Row(
            children: [
              Expanded(child: _buildAccountChip(context, _fromAccount, 'From')),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 8),
                child: Icon(Icons.arrow_forward, color: colorScheme.primary),
              ),
              Expanded(child: _buildAccountChip(context, _toAccount, 'To')),
            ],
          ),
        ),
        if (currencyMismatch) ...[
          const SizedBox(height: 8),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
            decoration: BoxDecoration(
              color: colorScheme.errorContainer.withValues(alpha: 0.4),
              borderRadius: BorderRadius.circular(10),
            ),
            child: Row(
              children: [
                Icon(Icons.warning_amber_rounded,
                    size: 16, color: colorScheme.error),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    'Currency mismatch: ${_fromAccount!.currency} → ${_toAccount!.currency}. '
                    'Same-currency accounts only for now.',
                    style: TextStyle(
                      fontSize: 12,
                      color: colorScheme.error,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ],
    );
  }

  Widget _buildAccountChip(
    BuildContext context,
    Account? account,
    String placeholder,
  ) {
    if (account == null) {
      return Container(
        padding: const EdgeInsets.symmetric(vertical: 12),
        decoration: BoxDecoration(
          border: Border.all(color: Theme.of(context).dividerColor),
          borderRadius: BorderRadius.circular(12),
        ),
        child: Text(
          placeholder,
          textAlign: TextAlign.center,
          style: Theme.of(context).textTheme.bodySmall,
        ),
      );
    }
    final accentColor = Color(account.color);
    return Container(
      padding: const EdgeInsets.all(10),
      decoration: BoxDecoration(
        color: accentColor.withValues(alpha: 0.10),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: accentColor.withValues(alpha: 0.25)),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(
            IconPicker.getIcon(account.iconKey),
            color: accentColor,
            size: 20,
          ),
          const SizedBox(height: 4),
          Text(
            account.name,
            style: TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w600,
              color: accentColor,
            ),
            textAlign: TextAlign.center,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
        ],
      ),
    );
  }

  Widget _buildAccountDropdown({
    required String label,
    required Account? value,
    required void Function(Account?) onChanged,
    int? excludeId,
  }) {
    final available = _accounts.where((a) => a.id != excludeId).toList();

    return InputDecorator(
      decoration: InputDecoration(
        labelText: label,
        border: const OutlineInputBorder(),
        contentPadding: const EdgeInsets.symmetric(
          horizontal: 12,
          vertical: 8,
        ),
      ),
      child: DropdownButtonHideUnderline(
        child: DropdownButton<Account>(
          value: value,
          isExpanded: true,
          hint: const Text('Select account'),
          items: available.map((account) {
            final accentColor = Color(account.color);
            return DropdownMenuItem<Account>(
              value: account,
              child: Row(
                children: [
                  Container(
                    width: 28,
                    height: 28,
                    decoration: BoxDecoration(
                      color: accentColor.withValues(alpha: 0.12),
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: Icon(
                      IconPicker.getIcon(account.iconKey),
                      color: accentColor,
                      size: 16,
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
          }).toList(),
          onChanged: onChanged,
        ),
      ),
    );
  }

  Widget _buildAmountField(BuildContext context) {
    final currency = Currencies.fromCode(_currency);
    return TextFormField(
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
              setState(() => _currency = selected.code);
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
      inputFormatters: [
        FilteringTextInputFormatter.allow(RegExp(r'^\d*\.?\d*')),
      ],
      style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w600),
      autofocus: true,
      validator: Validators.amount,
    );
  }

  Widget _buildDateField(BuildContext context) {
    return InkWell(
      onTap: () async {
        final date = await showDatePicker(
          context: context,
          initialDate: _date,
          firstDate: DateTime(2000),
          lastDate: DateTime.now().add(const Duration(days: 1)),
        );
        if (date != null) setState(() => _date = date);
      },
      borderRadius: BorderRadius.circular(20),
      child: InputDecorator(
        decoration: const InputDecoration(
          labelText: 'Date',
          border: OutlineInputBorder(),
          prefixIcon: Icon(Icons.calendar_today_outlined),
          contentPadding: EdgeInsets.symmetric(horizontal: 16, vertical: 14),
        ),
        child: Text(
          '${_date.day}/${_date.month}/${_date.year}',
          style: const TextStyle(fontSize: 15),
        ),
      ),
    );
  }

  Widget _buildInsufficientAccountsState(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              Icons.swap_horiz,
              size: 72,
              color: Theme.of(context)
                  .colorScheme
                  .primary
                  .withValues(alpha: 0.35),
            ),
            const SizedBox(height: 16),
            Text(
              'Need at Least 2 Accounts',
              style: Theme.of(context).textTheme.titleLarge,
            ),
            const SizedBox(height: 8),
            Text(
              'A transfer moves money between two accounts. Please add at least 2 accounts first.',
              textAlign: TextAlign.center,
              style: Theme.of(context).textTheme.bodyMedium,
            ),
          ],
        ),
      ),
    );
  }
}
