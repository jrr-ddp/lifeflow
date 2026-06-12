import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lifeflow/data/models/currency_model.dart';
import 'package:lifeflow/services/currency_service.dart';
import 'package:lifeflow/widgets/currency_selector_dialog.dart';
import '../../core/widgets/icon_picker.dart';
import '../../data/models/account.dart';
import '../../data/models/service_record.dart';
import '../../data/models/asset.dart';
import 'package:lifeflow/services/default_account_service.dart';
import '../../data/repositories/account_repository.dart';
import '../../data/repositories/service_repository.dart';
import '../../core/utils/error_handler.dart';
import '../../core/utils/validators.dart';
import 'package:lifeflow/app/theme/lifeflow_theme.dart';

class AddEditServiceScreen extends ConsumerStatefulWidget {
  final ServiceRecord? service;
  final int? assetId;

  const AddEditServiceScreen({super.key, this.service, this.assetId});

  @override
  ConsumerState<AddEditServiceScreen> createState() =>
      _AddEditServiceScreenState();
}

class _AddEditServiceScreenState extends ConsumerState<AddEditServiceScreen> {
  final _formKey = GlobalKey<FormState>();
  final _serviceTypeController = TextEditingController();
  final _costController = TextEditingController();
  final _notesController = TextEditingController();

  DateTime? _lastServiceDate;
  int _intervalDays = 90; // Default 90 days (3 months)
  bool _isRecurring = true; //NEW: Default to recurring
  Asset? _selectedAsset;
  List<Asset> _assets = [];
  List<Account> _linkedAccounts = [];
  Account? _linkedAccount;
  bool _loading = false;
  bool _lastServiceDateError = false;
  late String _selectedCurrency;

  @override
  void initState() {
    super.initState();
    _loadAssets();
    _loadLinkedAccounts();

    if (widget.service != null) {
      _serviceTypeController.text = widget.service!.serviceType;
      _costController.text = widget.service!.cost?.toString() ?? '';
      _notesController.text = widget.service!.notes ?? '';
      _intervalDays = widget.service!.intervalDays > 0
          ? widget.service!.intervalDays
          : 90;
      _lastServiceDate = widget.service!.lastServiceDate;
      _isRecurring = widget.service!.intervalDays > 0;
      _selectedCurrency =
          widget.service!.currency ?? CurrencyService.instance.code;
    } else {
      _selectedCurrency = CurrencyService.instance.code;
    }
  }

  Future<void> _loadAssets() async {
    final assets = await AssetRepository().getAll();
    setState(() {
      _assets = assets;
      if (_assets.isNotEmpty) {
        if (widget.service != null) {
          _selectedAsset = _assets.firstWhere(
            (a) => a.id == widget.service!.assetId,
            orElse: () => _assets.first,
          );
        } else if (widget.assetId != null) {
          _selectedAsset = _assets.firstWhere(
            (a) => a.id == widget.assetId,
            orElse: () => _assets.first,
          );
        } else {
          _selectedAsset = _assets.first;
        }
      }
    });
  }

  Future<void> _loadLinkedAccounts() async {
    try {
      final accounts = await AccountRepository().getAll();
      Account? preselected;
      if (widget.service?.accountId != null) {
        try {
          preselected = accounts.firstWhere(
            (a) => a.id == widget.service!.accountId,
          );
        } catch (_) {}
      } else {
        preselected = await DefaultAccountService.getEffectiveDefault(accounts);
      }
      if (!mounted) return;
      setState(() {
        _linkedAccounts = accounts;
        if (preselected != null) _linkedAccount = preselected;
      });
    } catch (_) {}
  }

  @override
  void dispose() {
    _serviceTypeController.dispose();
    _costController.dispose();
    _notesController.dispose();
    super.dispose();
  }

  Future<void> _saveService() async {
    if (!_formKey.currentState!.validate()) return;

    if (_selectedAsset == null) {
      context.showWarning('Please select an asset');
      return;
    }

    if (_lastServiceDate == null) {
      setState(() => _lastServiceDateError = true);
      context.showWarning('Please select last service date');
      return;
    }

    setState(() => _loading = true);

    try {
      //Calculate next due date only if recurring
      final nextDueDate = _isRecurring
          ? _lastServiceDate!.add(Duration(days: _intervalDays))
          : null;

      final service = widget.service ?? ServiceRecord();
      service
        ..assetId = _selectedAsset!.id
        ..serviceType = _serviceTypeController.text.trim()
        ..lastServiceDate = _lastServiceDate!
        ..intervalDays = _isRecurring
            ? _intervalDays
            : 0 //0 = one-time
        ..nextDueDate = nextDueDate
        ..cost = _costController.text.isEmpty
            ? null
            : double.parse(_costController.text)
        ..currency = _costController.text.isEmpty ? null : _selectedCurrency
        ..accountId = _linkedAccount?.id
        ..notes = _notesController.text.trim().isEmpty
            ? null
            : _notesController.text.trim();

      final repo = ServiceRepository();
      if (widget.service == null) {
        await repo.create(service);
        if (!mounted) return;
        context.showSuccess('Service added successfully');
      } else {
        await repo.update(service);
        if (!mounted) return;
        context.showSuccess('Service updated successfully');
      }

      Navigator.pop(context, true);
    } catch (e) {
      ErrorHandler.logError('AddEditService._save', e);
      if (!mounted) return;
      context.showError(e);
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final isEdit = widget.service != null;
    final colors = LifeFlowScreenTheme.services(context);
    final isDark = Theme.of(context).brightness == Brightness.dark;

    if (_assets.isEmpty) {
      return Scaffold(
        backgroundColor: colors.body,
        appBar: AppBar(
          backgroundColor: colors.header,
          surfaceTintColor: Colors.transparent,
          elevation: 0,
          scrolledUnderElevation: 0,
          title: const Text('Add Service'),
        ),
        body: Center(
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Container(
              padding: const EdgeInsets.all(24),
              decoration: BoxDecoration(
                color: colors.card,
                borderRadius: BorderRadius.circular(LifeFlowTheme.radius),
                border: Border.all(
                  color: Theme.of(context).dividerColor,
                  width: 1,
                ),
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(
                    Icons.inventory_2_outlined,
                    size: 56,
                    color: Theme.of(context).textTheme.bodySmall?.color,
                  ),
                  const SizedBox(height: 16),
                  Text(
                    'No assets available',
                    style: Theme.of(context).textTheme.titleMedium,
                  ),
                  const SizedBox(height: 8),
                  Text(
                    'Please create an asset first before adding a service.',
                    style: Theme.of(context).textTheme.bodyMedium,
                    textAlign: TextAlign.center,
                  ),
                  const SizedBox(height: 20),
                  FilledButton.icon(
                    onPressed: () {
                      Navigator.pop(context);
                    },
                    icon: const Icon(Icons.arrow_back),
                    label: const Text('Go Back'),
                  ),
                ],
              ),
            ),
          ),
        ),
      );
    }

    return Scaffold(
      backgroundColor: colors.body,
      appBar: AppBar(
        backgroundColor: colors.header,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        scrolledUnderElevation: 0,
        title: Text(isEdit ? 'Edit Service' : 'Add Service'),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Container(
          decoration: BoxDecoration(
            color: colors.card,
            borderRadius: BorderRadius.circular(LifeFlowTheme.radius),
            border: Border.all(color: Theme.of(context).dividerColor, width: 1),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withValues(alpha: isDark ? 0.10 : 0.03),
                blurRadius: 14,
                offset: const Offset(0, 6),
              ),
            ],
          ),
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Form(
              key: _formKey,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  // Asset selector
                  DropdownButtonFormField<Asset>(
                    initialValue: _selectedAsset,
                    decoration: const InputDecoration(
                      labelText: 'Asset',
                      border: OutlineInputBorder(),
                    ),
                    items: _assets.map((asset) {
                      return DropdownMenuItem(
                        value: asset,
                        child: Text(asset.name),
                      );
                    }).toList(),
                    onChanged: (asset) {
                      setState(() => _selectedAsset = asset);
                    },
                    validator: (value) {
                      if (value == null) return 'Please select an asset';
                      return null;
                    },
                  ),
                  const SizedBox(height: 16),

                  // Service type
                  TextFormField(
                    controller: _serviceTypeController,
                    decoration: const InputDecoration(
                      labelText: 'Service Type',
                      hintText:
                          'e.g., Oil Change, AC Cleaning, Battery Replacement',
                      border: OutlineInputBorder(),
                    ),
                    validator: (value) =>
                        Validators.required(value, fieldName: 'Service type'),
                  ),
                  const SizedBox(height: 16),

                  // Last service date
                  Text(
                    'Last Service Date',
                    style: Theme.of(context).textTheme.titleMedium,
                  ),
                  const SizedBox(height: 8),
                  InkWell(
                    borderRadius: BorderRadius.circular(20),
                    onTap: () async {
                      final date = await showDatePicker(
                        context: context,
                        initialDate: _lastServiceDate ?? DateTime.now(),
                        firstDate: DateTime(2000),
                        lastDate: DateTime.now(),
                      );
                      if (date != null) {
                        setState(() {
                          _lastServiceDate = date;
                          _lastServiceDateError = false;
                        });
                      }
                    },
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 16,
                        vertical: 16,
                      ),
                      decoration: BoxDecoration(
                        color: colors.elevatedCard,
                        borderRadius: BorderRadius.circular(20),
                        border: Border.all(
                          color: _lastServiceDateError
                              ? Theme.of(context).colorScheme.error
                              : Theme.of(context).dividerColor,
                          width: 1,
                        ),
                      ),
                      child: Row(
                        children: [
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  _lastServiceDate == null
                                      ? 'Select last service date'
                                      : _formatDate(_lastServiceDate!),
                                  style: Theme.of(context).textTheme.bodyLarge
                                      ?.copyWith(
                                        color: _lastServiceDate == null
                                            ? Theme.of(
                                                context,
                                              ).textTheme.bodySmall?.color
                                            : null,
                                      ),
                                ),
                                if (_lastServiceDateError) ...[
                                  const SizedBox(height: 4),
                                  Text(
                                    'Last service date is required',
                                    style: Theme.of(context).textTheme.bodySmall
                                        ?.copyWith(
                                          color: Theme.of(
                                            context,
                                          ).colorScheme.error,
                                        ),
                                  ),
                                ],
                              ],
                            ),
                          ),
                          Icon(
                            Icons.calendar_today,
                            color: Theme.of(context).textTheme.bodySmall?.color,
                          ),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(height: 16),

                  //NEW: Recurring Service Checkbox
                  Container(
                    padding: const EdgeInsets.all(16),
                    decoration: BoxDecoration(
                      color: colors.elevatedCard,
                      borderRadius: BorderRadius.circular(20),
                      border: Border.all(
                        color: Theme.of(context).dividerColor,
                        width: 1,
                      ),
                    ),
                    child: Row(
                      children: [
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                'Recurring Service',
                                style: Theme.of(context).textTheme.titleMedium,
                              ),
                              const SizedBox(height: 4),
                              Text(
                                'Does this service repeat regularly?',
                                style: Theme.of(context).textTheme.bodySmall,
                              ),
                            ],
                          ),
                        ),
                        Switch(
                          value: _isRecurring,
                          onChanged: (value) {
                            setState(() => _isRecurring = value);
                          },
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 16),

                  //Only show interval if recurring
                  if (_isRecurring) ...[
                    Text(
                      'Service Interval',
                      style: Theme.of(context).textTheme.titleMedium,
                    ),
                    const SizedBox(height: 8),
                    DropdownButtonFormField<int>(
                      initialValue: _intervalDays,
                      isExpanded: true,
                      decoration: const InputDecoration(
                        border: OutlineInputBorder(),
                        prefixIcon: Icon(Icons.repeat),
                      ),
                      items: const [
                        DropdownMenuItem(
                          value: 30,
                          child: Text('Every Month (30 days)'),
                        ),
                        DropdownMenuItem(
                          value: 60,
                          child: Text('Every 2 Months (60 days)'),
                        ),
                        DropdownMenuItem(
                          value: 90,
                          child: Text('Every 3 Months (90 days)'),
                        ),
                        DropdownMenuItem(
                          value: 180,
                          child: Text('Every 6 Months (180 days)'),
                        ),
                        DropdownMenuItem(
                          value: 365,
                          child: Text('Every Year (365 days)'),
                        ),
                        DropdownMenuItem(
                          value: 730,
                          child: Text('Every 2 Years (730 days)'),
                        ),
                      ],
                      onChanged: (value) {
                        if (value != null) {
                          setState(() => _intervalDays = value);
                        }
                      },
                    ),
                    const SizedBox(height: 16),
                  ],

                  // Cost
                  _buildCostFieldWithCurrency(),
                  const SizedBox(height: 16),

                  // Linked account (optional)
                  if (_linkedAccounts.isNotEmpty) ...[
                    _buildLinkedAccountDropdown(),
                    const SizedBox(height: 16),
                  ],

                  // Notes
                  TextFormField(
                    controller: _notesController,
                    decoration: const InputDecoration(
                      labelText: 'Notes (Optional)',
                      hintText: 'Additional details...',
                      border: OutlineInputBorder(),
                    ),
                    maxLines: 3,
                    maxLength: 500,
                    validator: (value) =>
                        Validators.note(value, maxLength: 500),
                  ),
                  const SizedBox(height: 16),

                  //Next due date preview - Only show if recurring
                  if (_lastServiceDate != null && _isRecurring)
                    Container(
                      padding: const EdgeInsets.all(16),
                      decoration: BoxDecoration(
                        color:
                            (isDark
                                    ? LifeFlowPalette.darkPrimary
                                    : LifeFlowPalette.lightPrimary)
                                .withValues(alpha: 0.08),
                        borderRadius: BorderRadius.circular(20),
                        border: Border.all(
                          color:
                              (isDark
                                      ? LifeFlowPalette.darkPrimary
                                      : LifeFlowPalette.lightPrimary)
                                  .withValues(alpha: 0.18),
                          width: 1,
                        ),
                      ),
                      child: Row(
                        children: [
                          Icon(
                            Icons.event,
                            color: isDark
                                ? LifeFlowPalette.darkPrimary
                                : LifeFlowPalette.lightPrimary,
                          ),
                          const SizedBox(width: 12),
                          Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                'Next Service Due',
                                style: Theme.of(context).textTheme.bodySmall,
                              ),
                              const SizedBox(height: 4),
                              Text(
                                _formatDate(
                                  _lastServiceDate!.add(
                                    Duration(days: _intervalDays),
                                  ),
                                ),
                                style: Theme.of(context).textTheme.titleMedium
                                    ?.copyWith(
                                      fontWeight: FontWeight.w700,
                                      color: isDark
                                          ? LifeFlowPalette.darkPrimary
                                          : LifeFlowPalette.lightPrimary,
                                    ),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),

                  //One-time service message
                  if (_lastServiceDate != null && !_isRecurring)
                    Container(
                      padding: const EdgeInsets.all(16),
                      decoration: BoxDecoration(
                        color: colors.elevatedCard,
                        borderRadius: BorderRadius.circular(20),
                        border: Border.all(
                          color: Theme.of(context).dividerColor,
                          width: 1,
                        ),
                      ),
                      child: Row(
                        children: [
                          Icon(
                            Icons.check_circle_outline,
                            color: Theme.of(context).textTheme.bodySmall?.color,
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Text(
                              'One-time service — no next service scheduled',
                              style: Theme.of(context).textTheme.bodyMedium,
                            ),
                          ),
                        ],
                      ),
                    ),

                  const SizedBox(height: 24),
                  Divider(color: Theme.of(context).dividerColor),
                  const SizedBox(height: 16),
                  // Save button
                  FilledButton(
                    onPressed: _loading ? null : _saveService,
                    child: _loading
                        ? const SizedBox(
                            height: 20,
                            width: 20,
                            child: CircularProgressIndicator(
                              strokeWidth: 2,
                              valueColor: AlwaysStoppedAnimation<Color>(
                                Colors.white,
                              ),
                            ),
                          )
                        : Text(isEdit ? 'Update Service' : 'Save Service'),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  String _formatDate(DateTime date) {
    return '${date.day}/${date.month}/${date.year}';
  }

  Widget _buildLinkedAccountDropdown() {
    return InputDecorator(
      decoration: const InputDecoration(
        labelText: 'Pay From Account (Optional)',
        border: OutlineInputBorder(),
        contentPadding: EdgeInsets.symmetric(horizontal: 12, vertical: 8),
        prefixIcon: Icon(Icons.account_balance_wallet_outlined),
      ),
      child: DropdownButtonHideUnderline(
        child: DropdownButton<Account?>(
          value: _linkedAccount,
          isExpanded: true,
          hint: const Text('No Account'),
          items: [
            const DropdownMenuItem<Account?>(value: null, child: Text('No Account')),
            ..._linkedAccounts.map((account) {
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
          onChanged: (account) => setState(() => _linkedAccount = account),
        ),
      ),
    );
  }

  Widget _buildCostFieldWithCurrency() {
    final currency = Currencies.fromCode(_selectedCurrency);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Cost (Optional)',
          style: Theme.of(
            context,
          ).textTheme.titleSmall?.copyWith(fontWeight: FontWeight.w600),
        ),
        const SizedBox(height: 8),

        TextFormField(
          controller: _costController,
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
          validator: (value) {
            if (value == null || value.trim().isEmpty) return null;
            return Validators.positiveNumber(value, fieldName: 'Cost');
          },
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
