import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import 'package:lifeflow/data/models/currency_model.dart';
import 'package:lifeflow/services/currency_service.dart';
import 'package:lifeflow/widgets/currency_selector_dialog.dart';
import '../../core/text_suggestions/suggestion_providers.dart';
import '../../core/utils/error_handler.dart';
import '../../core/utils/validators.dart';
import '../../core/widgets/currency_symbol.dart';
import '../../core/widgets/form_section.dart';
import '../../core/widgets/life_dialog.dart';
import 'widgets/account_card.dart';
import '../../core/widgets/icon_picker.dart';
import '../../app/theme/lifeflow_theme.dart';
import '../../core/widgets/smart_text_field.dart';
import '../../data/models/account.dart';
import '../../data/models/transfer.dart';
import '../../data/repositories/account_repository.dart';
import '../../data/repositories/transfer_repository.dart';
import '../../services/default_account_service.dart';
import 'account_balance.dart';

class AddTransferScreen extends ConsumerStatefulWidget {
  /// Pre-select this as the "from" account when opening the screen.
  final Account? fromAccount;

  /// Pass an existing transfer to edit it.
  final Transfer? transfer;

  /// Pre-select this account as the "to" account — used by a card payment
  /// reminder to open a payment into that card. "From" then defaults to the
  /// default account (or another non-card account) in the same currency.
  final int? toAccountId;

  /// Amount to fill in when creating (e.g. the card statement amount).
  final double? initialAmount;

  const AddTransferScreen({
    super.key,
    this.fromAccount,
    this.transfer,
    this.toAccountId,
    this.initialAmount,
  });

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

  /// Current balance (amount owed, for cards) per account id — for the
  /// quick-amount buttons and the "after this transfer" preview.
  Map<int, double> _balances = {};

  bool get _isEdit => widget.transfer != null;

  @override
  void initState() {
    super.initState();
    _amountController.addListener(() => setState(() {}));
    _currency = CurrencyService.instance.code;
    if (widget.transfer != null) {
      _amountController.text = widget.transfer!.amount.toStringAsFixed(2);
      _noteController.text = widget.transfer!.note ?? '';
      _date = widget.transfer!.date;
      _currency = widget.transfer!.currency;
    } else if (widget.initialAmount != null && widget.initialAmount! > 0) {
      _amountController.text = widget.initialAmount!.toStringAsFixed(2);
    }
    _loadAccounts();
  }

  Future<void> _loadAccounts() async {
    try {
      final repo = AccountRepository();
      final accounts = await repo.getAll();
      // Editing an old transfer: keep its accounts selectable even if one
      // of them has since been archived.
      final t = widget.transfer;
      if (t != null) {
        for (final id in {t.fromAccountId, t.toAccountId}) {
          if (accounts.any((a) => a.id == id)) continue;
          final archived = await repo.getById(id);
          if (archived != null) accounts.add(archived);
        }
      }
      final balances = <int, double>{
        for (final a in accounts) a.id: await repo.getBalance(a.id),
      };
      // Paying a card from a reminder: the card is "to"; "from" is the
      // default account when it fits, else the first non-card account in
      // the same currency.
      Account? payTo;
      Account? payFrom;
      if (t == null && widget.toAccountId != null) {
        for (final a in accounts) {
          if (a.id == widget.toAccountId) payTo = a;
        }
        if (payTo != null) {
          final card = payTo;
          bool fits(Account a) =>
              a.id != card.id &&
              a.currency == card.currency &&
              a.type != AccountType.creditCard;
          final def = await DefaultAccountService.getEffectiveDefault(accounts);
          payFrom = def != null && fits(def)
              ? def
              : accounts.where(fits).firstOrNull;
        }
      }
      if (!mounted) return;
      _balances = balances;
      if (payTo != null) _currency = payTo.currency;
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
        } else if (payTo != null) {
          _toAccount = payTo;
          _fromAccount =
              payFrom ??
              accounts.firstWhere(
                (a) => a.id != payTo!.id,
                orElse: () => payTo!,
              );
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
      context.showWarning('Source and destination accounts must be different');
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
    final colors = LifeFlowScreenTheme.accounts(context);
    final canSave = !_loadingAccounts && _accounts.length >= 2;

    return Scaffold(
      backgroundColor: colors.body,
      appBar: AppBar(
        backgroundColor: colors.header,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        scrolledUnderElevation: 0,
        title: Text(isEdit ? 'Edit Transfer' : 'New Transfer'),
      ),
      bottomNavigationBar: canSave
          ? FormSaveBar(
              colors: colors,
              loading: _loading,
              onPressed: _save,
              icon: Icons.swap_horiz_rounded,
              label: isEdit ? 'Update Transfer' : 'Record Transfer',
            )
          : null,
      body: _loadingAccounts
          ? const Center(child: CircularProgressIndicator())
          : _accounts.length < 2
          ? _buildInsufficientAccountsState(context)
          : SingleChildScrollView(
              padding: const EdgeInsets.fromLTRB(16, 16, 16, 24),
              child: Form(
                key: _formKey,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    // ── From → to ──────────────────────────────────────
                    FormSection(
                      colors: colors,
                      title: 'Accounts',
                      icon: Icons.swap_horiz_rounded,
                      children: [_buildAccountsFlow(context)],
                    ),

                    // ── Amount + date ──────────────────────────────────
                    FormSection(
                      colors: colors,
                      title: 'Amount',
                      icon: Icons.payments_outlined,
                      children: [
                        _buildAmountField(context),
                        ..._buildQuickAmounts(context),
                        ..._buildPreview(context, colors),
                        const SizedBox(height: 16),
                        const FormFieldLabel('Date'),
                        FormPickerTile(
                          colors: colors,
                          value: DateFormat('EEE, d MMM yyyy').format(_date),
                          onTap: () async {
                            final date = await showDatePicker(
                              context: context,
                              initialDate: _date,
                              firstDate: DateTime(2000),
                              lastDate: DateTime.now().add(
                                const Duration(days: 1),
                              ),
                            );
                            if (date != null) setState(() => _date = date);
                          },
                        ),
                      ],
                    ),

                    // ── Note ───────────────────────────────────────────
                    FormSection(
                      colors: colors,
                      title: 'Note',
                      icon: Icons.notes_rounded,
                      children: [
                        SmartTextField(
                          controller: _noteController,
                          suggestionField: SuggestionField.transferNote,
                          decoration: const InputDecoration(
                            hintText:
                                'e.g., Credit card payment, savings top-up',
                          ),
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

  // ─── From → To ──────────────────────────────────────────────────────────

  Widget _buildAccountsFlow(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    final currencyMismatch =
        _fromAccount != null &&
        _toAccount != null &&
        _fromAccount!.currency != _toAccount!.currency;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Stack(
          alignment: Alignment.centerRight,
          children: [
            Column(
              children: [
                _AccountTile(
                  label: 'From',
                  account: _fromAccount,
                  balance: _balances[_fromAccount?.id],
                  onTap: () => _pickAccount(from: true),
                ),
                const SizedBox(height: 10),
                _AccountTile(
                  label: 'To',
                  account: _toAccount,
                  balance: _balances[_toAccount?.id],
                  onTap: () => _pickAccount(from: false),
                ),
              ],
            ),
            Padding(
              padding: const EdgeInsets.only(right: 40),
              child: Material(
                color: colorScheme.surface,
                shape: CircleBorder(
                  side: BorderSide(color: Theme.of(context).dividerColor),
                ),
                elevation: 2,
                child: IconButton(
                  tooltip: 'Swap accounts',
                  icon: Icon(
                    Icons.swap_vert_rounded,
                    color: colorScheme.primary,
                  ),
                  onPressed: () {
                    HapticFeedback.selectionClick();
                    setState(() {
                      final tmp = _fromAccount;
                      _fromAccount = _toAccount;
                      _toAccount = tmp;
                    });
                  },
                ),
              ),
            ),
          ],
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
                Icon(
                  Icons.warning_amber_rounded,
                  size: 16,
                  color: colorScheme.error,
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    'Currency mismatch: ${_fromAccount!.currency} → ${_toAccount!.currency}. '
                    'Same-currency accounts only for now.',
                    style: TextStyle(fontSize: 12, color: colorScheme.error),
                  ),
                ),
              ],
            ),
          ),
        ],
      ],
    );
  }

  Future<void> _pickAccount({required bool from}) async {
    HapticFeedback.selectionClick();
    final other = from ? _toAccount : _fromAccount;
    final current = from ? _fromAccount : _toAccount;
    final picked = await showLifeChoiceSheet<int>(
      context,
      title: from ? 'Transfer from' : 'Transfer to',
      selected: current?.id,
      choices: [
        for (final a in _accounts)
          if (a.id != other?.id)
            LifeChoice(
              value: a.id,
              title: a.name,
              subtitle: a.type == AccountType.creditCard
                  ? '${accountTypeLabel(a.type)} · '
                        '${cardBalanceLabel(_balances[a.id] ?? 0).$1.toLowerCase()} '
                        '${Currencies.fromCode(a.currency).format(cardBalanceLabel(_balances[a.id] ?? 0).$2)}'
                  : '${accountTypeLabel(a.type)} · '
                        '${Currencies.fromCode(a.currency).format(_balances[a.id] ?? 0)}',
              icon: IconPicker.getIcon(a.iconKey),
              color: Color(a.color),
            ),
      ],
    );
    final id = picked?.$1;
    if (id == null || !mounted) return;
    final account = _accounts.firstWhere((a) => a.id == id);
    setState(() => from ? _fromAccount = account : _toAccount = account);
  }

  // ─── Quick amounts + preview ────────────────────────────────────────────

  List<Widget> _buildQuickAmounts(BuildContext context) {
    if (_isEdit || _fromAccount == null || _toAccount == null) return [];
    final chips = <(String, double)>[];
    final to = _toAccount!;
    final from = _fromAccount!;
    final owed = _balances[to.id] ?? 0;
    if (to.type == AccountType.creditCard && owed > 0) {
      chips.add(('Pay full card', owed));
    }
    final available = _balances[from.id] ?? 0;
    if (from.type != AccountType.creditCard && available > 0) {
      chips.add(('Whole balance', available));
    }
    if (chips.isEmpty) return [];

    final cur = Currencies.fromCode(from.currency);
    return [
      const SizedBox(height: 10),
      Wrap(
        spacing: 8,
        runSpacing: 8,
        children: [
          for (final (label, value) in chips)
            ActionChip(
              avatar: const Icon(Icons.bolt_rounded, size: 16),
              label: Text('$label · ${cur.format(value)}'),
              onPressed: () {
                HapticFeedback.selectionClick();
                _amountController.text = value.toStringAsFixed(2);
              },
            ),
        ],
      ),
    ];
  }

  /// "After this transfer" — new balances of both accounts. Uses the same
  /// rules as the balance itself: money into a card lowers what is owed,
  /// money out of a card (cash) raises it.
  List<Widget> _buildPreview(
    BuildContext context,
    LifeFlowScreenColors colors,
  ) {
    final amount = double.tryParse(_amountController.text) ?? 0;
    final from = _fromAccount;
    final to = _toAccount;
    if (_isEdit || amount <= 0 || from == null || to == null) return [];
    if (from.currency != to.currency) return [];

    (String, double) after(Account a, {required bool incoming}) {
      final bal = _balances[a.id] ?? 0;
      if (a.type == AccountType.creditCard) {
        final (label, shown) = cardBalanceLabel(
          incoming ? bal - amount : bal + amount,
        );
        return (label.toLowerCase(), shown);
      }
      return ('balance', incoming ? bal + amount : bal - amount);
    }

    final theme = Theme.of(context);
    final f = after(from, incoming: false);
    final t = after(to, incoming: true);
    final overdraw =
        from.type != AccountType.creditCard && f.$2 < 0 && f.$2 < -0.004;

    Widget line(Account a, (String, double) v) => Padding(
      padding: const EdgeInsets.only(top: 6),
      child: Row(
        children: [
          Container(
            width: 8,
            height: 8,
            decoration: BoxDecoration(
              color: Color(a.color),
              shape: BoxShape.circle,
            ),
          ),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              a.name,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: theme.textTheme.bodySmall,
            ),
          ),
          Text('${v.$1} ', style: theme.textTheme.bodySmall),
          MoneyText(
            a.currency,
            v.$2,
            signed: v.$1 == 'balance',
            style: theme.textTheme.bodySmall?.copyWith(
              fontWeight: FontWeight.w800,
              color: theme.textTheme.bodyMedium?.color,
            ),
          ),
        ],
      ),
    );

    return [
      const SizedBox(height: 12),
      Container(
        padding: const EdgeInsets.fromLTRB(12, 10, 12, 12),
        decoration: BoxDecoration(
          color: theme.colorScheme.primary.withValues(alpha: 0.06),
          borderRadius: BorderRadius.circular(14),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              'After this transfer',
              style: theme.textTheme.labelMedium?.copyWith(
                fontWeight: FontWeight.w700,
              ),
            ),
            line(from, f),
            line(to, t),
            if (overdraw) ...[
              const SizedBox(height: 8),
              Text(
                '${from.name} will go below zero.',
                style: theme.textTheme.bodySmall?.copyWith(
                  color: theme.colorScheme.error,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ],
          ],
        ),
      ),
    ];
  }

  Widget _buildAmountField(BuildContext context) {
    final currency = Currencies.fromCode(_currency);
    return TextFormField(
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
      style: const TextStyle(fontSize: 26, fontWeight: FontWeight.w700),
      autofocus: true,
      validator: Validators.amount,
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
              color: Theme.of(
                context,
              ).colorScheme.primary.withValues(alpha: 0.35),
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

/// One side of the transfer, drawn as a small card in the account's own
/// colour (like My Accounts). Tap to choose a different account.
class _AccountTile extends StatelessWidget {
  final String label;
  final Account? account;
  final double? balance;
  final VoidCallback onTap;

  const _AccountTile({
    required this.label,
    required this.account,
    required this.balance,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final a = account;
    final theme = Theme.of(context);

    if (a == null) {
      return Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(18),
          child: Container(
            height: 78,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(18),
              border: Border.all(color: theme.dividerColor, width: 1.5),
            ),
            child: Text(
              '$label · Choose account',
              style: theme.textTheme.bodyMedium?.copyWith(
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
        ),
      );
    }

    final base = Color(a.color);
    final isCard = a.type == AccountType.creditCard;
    const white70 = Color(0xB3FFFFFF);

    return Semantics(
      button: true,
      label: '$label ${a.name}. Tap to change',
      child: Material(
        color: Colors.transparent,
        child: Ink(
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(18),
            gradient: LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: [base, Color.lerp(base, Colors.black, 0.35)!],
            ),
          ),
          child: InkWell(
            onTap: onTap,
            borderRadius: BorderRadius.circular(18),
            child: Padding(
              padding: const EdgeInsets.fromLTRB(14, 12, 12, 12),
              child: Row(
                children: [
                  Container(
                    width: 40,
                    height: 40,
                    decoration: BoxDecoration(
                      color: Colors.white.withValues(alpha: 0.18),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Icon(
                      IconPicker.getIcon(a.iconKey),
                      color: Colors.white,
                      size: 21,
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          label.toUpperCase(),
                          style: const TextStyle(
                            color: white70,
                            fontSize: 10.5,
                            letterSpacing: 1,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        Text(
                          a.name,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 15.5,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        if (balance != null)
                          Row(
                            children: [
                              Text(
                                isCard
                                    ? '${cardBalanceLabel(balance!).$1} '
                                    : 'Balance ',
                                style: const TextStyle(
                                  color: white70,
                                  fontSize: 12,
                                ),
                              ),
                              Flexible(
                                child: FittedBox(
                                  fit: BoxFit.scaleDown,
                                  alignment: Alignment.centerLeft,
                                  child: MoneyText(
                                    a.currency,
                                    isCard
                                        ? cardBalanceLabel(balance!).$2
                                        : balance!,
                                    signed: !isCard,
                                    style: const TextStyle(
                                      color: Colors.white,
                                      fontSize: 12,
                                      fontWeight: FontWeight.w700,
                                    ),
                                  ),
                                ),
                              ),
                            ],
                          ),
                      ],
                    ),
                  ),
                  // Room for the swap button that sits over the gap.
                  const SizedBox(width: 56),
                  const Icon(Icons.expand_more_rounded, color: white70),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
