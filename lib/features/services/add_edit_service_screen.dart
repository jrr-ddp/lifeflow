import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import 'package:lifeflow/app/theme/lifeflow_theme.dart';
import 'package:lifeflow/data/models/currency_model.dart';
import 'package:lifeflow/services/currency_service.dart';
import 'package:lifeflow/services/default_account_service.dart';
import 'package:lifeflow/widgets/currency_selector_dialog.dart';

import '../../core/utils/error_handler.dart';
import '../../core/utils/validators.dart';
import '../../core/widgets/form_section.dart';
import '../../core/widgets/icon_picker.dart';
import '../../data/models/account.dart';
import '../../data/models/asset.dart';
import '../../data/models/service_record.dart';
import '../../data/repositories/account_repository.dart';
import '../../data/repositories/service_repository.dart';
import 'add_edit_asset_screen.dart';

/// Repeat choices offered as chips (days).
const _intervalChoices = <int, String>{
  30: 'Monthly',
  60: '2 months',
  90: '3 months',
  180: '6 months',
  365: 'Yearly',
  730: '2 years',
};

/// Common services per asset type — tap to fill in the name.
const _suggestions = <AssetGroup, List<String>>{
  AssetGroup.vehicle: [
    'Oil change',
    'Tyre change',
    'Battery',
    'General service',
    'Car wash',
  ],
  AssetGroup.home: [
    'AC cleaning',
    'Pest control',
    'Water filter',
    'Plumbing',
    'Deep cleaning',
  ],
  AssetGroup.office: ['Printer service', 'AC cleaning', 'IT maintenance'],
  AssetGroup.other: ['General service', 'Inspection', 'Repair'],
};

class AddEditServiceScreen extends ConsumerStatefulWidget {
  final ServiceRecord? service;
  final int? assetId;

  /// Replaces the database read of assets — for tests only.
  @visibleForTesting
  final Future<List<Asset>> Function()? loadAssets;

  const AddEditServiceScreen({
    super.key,
    this.service,
    this.assetId,
    this.loadAssets,
  });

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
  bool _isRecurring = true;
  Asset? _selectedAsset;
  List<Asset> _assets = [];
  bool _assetsLoaded = false;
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

    final s = widget.service;
    if (s != null) {
      _serviceTypeController.text = s.serviceType;
      _costController.text = s.cost?.toString() ?? '';
      _notesController.text = s.notes ?? '';
      _intervalDays = s.intervalDays > 0 ? s.intervalDays : 90;
      _lastServiceDate = s.lastServiceDate;
      _isRecurring = s.intervalDays > 0;
      _selectedCurrency = s.currency ?? CurrencyService.instance.code;
    } else {
      _selectedCurrency = CurrencyService.instance.code;
    }
  }

  Future<void> _loadAssets({int? selectId}) async {
    try {
      final assets = widget.loadAssets != null
          ? await widget.loadAssets!()
          : await AssetRepository().getAll();
      if (!mounted) return;
      setState(() {
        _assets = assets;
        _assetsLoaded = true;
        if (_assets.isEmpty) return;
        final wanted = selectId ?? widget.service?.assetId ?? widget.assetId;
        _selectedAsset = _assets.firstWhere(
          (a) => a.id == wanted,
          orElse: () => _selectedAsset ?? _assets.first,
        );
      });
    } catch (e) {
      ErrorHandler.logError('AddEditService._loadAssets', e);
      if (mounted) setState(() => _assetsLoaded = true);
    }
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

  Future<void> _addAsset() async {
    final created = await Navigator.push<bool>(
      context,
      MaterialPageRoute(builder: (_) => const AddEditAssetScreen()),
    );
    if (created != true) return;
    // Select the newly added asset (the highest id).
    final assets = await AssetRepository().getAll();
    if (assets.isEmpty) return;
    final newest = assets.reduce((a, b) => a.id > b.id ? a : b);
    await _loadAssets(selectId: newest.id);
  }

  Future<void> _pickDate() async {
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
            : 0 // 0 = one-time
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

  static String _formatDate(DateTime date) =>
      DateFormat('d MMM yyyy').format(date);

  @override
  Widget build(BuildContext context) {
    final isEdit = widget.service != null;
    final colors = LifeFlowScreenTheme.services(context);

    final appBar = AppBar(
      backgroundColor: colors.header,
      surfaceTintColor: Colors.transparent,
      elevation: 0,
      scrolledUnderElevation: 0,
      title: Text(isEdit ? 'Edit Service' : 'Add Service'),
    );

    if (!_assetsLoaded) {
      return Scaffold(
        backgroundColor: colors.body,
        appBar: appBar,
        body: const Center(child: CircularProgressIndicator()),
      );
    }
    if (_assets.isEmpty) {
      return Scaffold(
        backgroundColor: colors.body,
        appBar: appBar,
        body: _buildNoAssets(context, colors),
      );
    }

    final group = _selectedAsset?.group ?? AssetGroup.other;
    final accent = AssetGroupStyle.of(group).color;

    return Scaffold(
      backgroundColor: colors.body,
      appBar: appBar,
      bottomNavigationBar: FormSaveBar(
        colors: colors,
        loading: _loading,
        onPressed: _saveService,
        label: isEdit ? 'Update Service' : 'Save Service',
      ),
      body: Form(
        key: _formKey,
        child: ListView(
          padding: const EdgeInsets.fromLTRB(16, 16, 16, 24),
          children: [
            _buildPreview(context, group),
            const SizedBox(height: 16),

            // ── What ──
            FormSection(
              colors: colors,
              title: 'Service',
              icon: Icons.build_outlined,
              accent: accent,
              children: [
                const FormFieldLabel('Asset'),
                _buildAssetChips(context),
                const SizedBox(height: 16),
                TextFormField(
                  controller: _serviceTypeController,
                  decoration: const InputDecoration(
                    labelText: 'Service Type',
                    hintText: 'e.g., Oil Change, AC Cleaning',
                    prefixIcon: Icon(Icons.handyman_outlined),
                  ),
                  textCapitalization: TextCapitalization.sentences,
                  validator: (value) =>
                      Validators.required(value, fieldName: 'Service type'),
                ),
                const SizedBox(height: 10),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    for (final s in _suggestions[group] ?? const <String>[])
                      ActionChip(
                        label: Text(s),
                        visualDensity: VisualDensity.compact,
                        onPressed: () {
                          HapticFeedback.selectionClick();
                          _serviceTypeController.text = s;
                          _serviceTypeController.selection =
                              TextSelection.collapsed(offset: s.length);
                        },
                      ),
                  ],
                ),
              ],
            ),

            // ── When ──
            FormSection(
              colors: colors,
              title: 'Schedule',
              icon: Icons.event_repeat_rounded,
              accent: accent,
              children: [
                const FormFieldLabel('Last service date'),
                FormPickerTile(
                  colors: colors,
                  value: _lastServiceDate == null
                      ? 'Select last service date'
                      : _formatDate(_lastServiceDate!),
                  isPlaceholder: _lastServiceDate == null,
                  errorText: _lastServiceDateError
                      ? 'Last service date is required'
                      : null,
                  onTap: _pickDate,
                ),
                const SizedBox(height: 16),
                FormToggle<bool>(
                  colors: colors,
                  selected: _isRecurring,
                  onChanged: (v) => setState(() => _isRecurring = v),
                  options: const [
                    FormToggleOption(
                      value: true,
                      label: 'Repeats',
                      icon: Icons.repeat_rounded,
                    ),
                    FormToggleOption(
                      value: false,
                      label: 'One-time',
                      icon: Icons.looks_one_outlined,
                    ),
                  ],
                ),
                if (_isRecurring) ...[
                  const SizedBox(height: 16),
                  const FormFieldLabel('Every'),
                  _buildIntervalChips(context, accent),
                ],
                const SizedBox(height: 14),
                _buildNextDue(context, accent),
              ],
            ),

            // ── Cost ──
            FormSection(
              colors: colors,
              title: 'Cost',
              icon: Icons.payments_outlined,
              accent: accent,
              children: [
                _buildCostField(context),
                if (_linkedAccounts.isNotEmpty) ...[
                  const SizedBox(height: 16),
                  _buildLinkedAccountDropdown(),
                ],
              ],
            ),

            // ── Notes ──
            FormSection(
              colors: colors,
              title: 'Notes',
              icon: Icons.notes_rounded,
              accent: accent,
              children: [
                TextFormField(
                  controller: _notesController,
                  decoration: const InputDecoration(
                    hintText: 'Garage name, parts used, mileage… (optional)',
                  ),
                  maxLines: 3,
                  maxLength: 500,
                  validator: (value) => Validators.note(value, maxLength: 500),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  // ─── Pieces ───────────────────────────────────────────────────────────────

  Widget _buildPreview(BuildContext context, AssetGroup group) {
    final theme = Theme.of(context);
    return Center(
      child: Column(
        children: [
          AssetBadge(group: group, size: 76),
          const SizedBox(height: 10),
          ValueListenableBuilder<TextEditingValue>(
            valueListenable: _serviceTypeController,
            builder: (context, value, _) {
              final name = value.text.trim();
              return Text(
                name.isEmpty ? 'Service' : name,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: theme.textTheme.titleMedium?.copyWith(
                  fontWeight: FontWeight.w700,
                  color: name.isEmpty ? theme.textTheme.bodySmall?.color : null,
                ),
              );
            },
          ),
          const SizedBox(height: 2),
          Text(
            _selectedAsset?.name ?? '',
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: theme.textTheme.bodySmall,
          ),
        ],
      ),
    );
  }

  Widget _buildAssetChips(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    return Wrap(
      spacing: 8,
      runSpacing: 8,
      children: [
        for (final a in _assets)
          Builder(
            builder: (context) {
              final style = AssetGroupStyle.of(a.group);
              final selected = a.id == _selectedAsset?.id;
              return ChoiceChip(
                selected: selected,
                showCheckmark: false,
                avatar: Icon(
                  style.icon,
                  size: 18,
                  color: selected ? Colors.white : style.color,
                ),
                label: Text(a.name, overflow: TextOverflow.ellipsis),
                labelStyle: TextStyle(
                  fontWeight: FontWeight.w600,
                  color: selected ? Colors.white : null,
                ),
                selectedColor: isDark
                    ? Color.lerp(style.color, Colors.black, 0.15)
                    : style.color,
                side: BorderSide(
                  color: selected
                      ? Colors.transparent
                      : style.color.withValues(alpha: 0.35),
                ),
                onSelected: (_) {
                  HapticFeedback.selectionClick();
                  setState(() => _selectedAsset = a);
                },
              );
            },
          ),
        ActionChip(
          avatar: const Icon(Icons.add_rounded, size: 18),
          label: const Text('New asset'),
          onPressed: _addAsset,
        ),
      ],
    );
  }

  Widget _buildIntervalChips(BuildContext context, Color accent) {
    final choices = Map<int, String>.of(_intervalChoices);
    // Keep an unusual interval (e.g. from an import) selectable.
    if (!choices.containsKey(_intervalDays)) {
      choices[_intervalDays] = '$_intervalDays days';
    }
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return Wrap(
      spacing: 8,
      runSpacing: 8,
      children: [
        for (final e in choices.entries)
          ChoiceChip(
            selected: e.key == _intervalDays,
            showCheckmark: false,
            label: Text(e.value),
            labelStyle: TextStyle(
              fontWeight: FontWeight.w600,
              color: e.key == _intervalDays ? Colors.white : null,
            ),
            selectedColor: isDark
                ? Color.lerp(accent, Colors.black, 0.15)
                : accent,
            onSelected: (_) {
              HapticFeedback.selectionClick();
              setState(() => _intervalDays = e.key);
            },
          ),
      ],
    );
  }

  Widget _buildNextDue(BuildContext context, Color accent) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final String title;
    final String value;
    final IconData icon;
    if (_lastServiceDate == null) {
      title = 'Next service';
      value = 'Pick the last service date';
      icon = Icons.event_outlined;
    } else if (!_isRecurring) {
      title = 'One-time service';
      value = 'No next service scheduled';
      icon = Icons.check_circle_outline_rounded;
    } else {
      final next = _lastServiceDate!.add(Duration(days: _intervalDays));
      final days = DateTime(next.year, next.month, next.day)
          .difference(
            DateTime(
              DateTime.now().year,
              DateTime.now().month,
              DateTime.now().day,
            ),
          )
          .inDays;
      title = 'Next service due';
      value =
          '${_formatDate(next)} · '
          '${days == 0
              ? 'today'
              : days > 0
              ? 'in $days day${days == 1 ? '' : 's'}'
              : '${-days} day${days == -1 ? '' : 's'} overdue'}';
      icon = Icons.event_available_rounded;
    }
    final fg = isDark ? Color.lerp(accent, Colors.white, 0.35)! : accent;

    return AnimatedContainer(
      duration: const Duration(milliseconds: 200),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: accent.withValues(alpha: isDark ? 0.16 : 0.08),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: accent.withValues(alpha: 0.25)),
      ),
      child: Row(
        children: [
          Icon(icon, color: fg),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(title, style: theme.textTheme.bodySmall),
                const SizedBox(height: 2),
                Text(
                  value,
                  style: theme.textTheme.titleSmall?.copyWith(
                    fontWeight: FontWeight.w700,
                    color: fg,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildLinkedAccountDropdown() {
    return InputDecorator(
      decoration: const InputDecoration(
        labelText: 'Pay From Account (Optional)',
        contentPadding: EdgeInsets.symmetric(horizontal: 12, vertical: 8),
        prefixIcon: Icon(Icons.account_balance_wallet_outlined),
      ),
      child: DropdownButtonHideUnderline(
        child: DropdownButton<Account?>(
          value: _linkedAccount,
          isExpanded: true,
          hint: const Text('No Account'),
          items: [
            const DropdownMenuItem<Account?>(
              value: null,
              child: Text('No Account'),
            ),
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

  Widget _buildCostField(BuildContext context) {
    final currency = Currencies.fromCode(_selectedCurrency);
    final primary = Theme.of(context).colorScheme.primary;

    return TextFormField(
      controller: _costController,
      decoration: InputDecoration(
        labelText: 'Cost (Optional)',
        helperText: 'Tap the currency to change it',
        prefixIcon: InkWell(
          onTap: () async {
            HapticFeedback.lightImpact();
            final selected = await showDialog<Currency>(
              context: context,
              builder: (context) => const CurrencySelector(),
            );
            if (selected != null) {
              setState(() => _selectedCurrency = selected.code);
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
                    color: primary,
                    colorBlendMode: BlendMode.srcIn,
                  )
                else
                  Text(
                    currency.symbol,
                    style: TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.bold,
                      color: primary,
                    ),
                  ),
                const SizedBox(width: 4),
                Text(
                  currency.code,
                  style: TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w600,
                    color: primary,
                  ),
                ),
                Icon(Icons.arrow_drop_down, size: 18, color: primary),
              ],
            ),
          ),
        ),
        hintText: '0.00',
      ),
      keyboardType: const TextInputType.numberWithOptions(decimal: true),
      inputFormatters: [
        FilteringTextInputFormatter.allow(RegExp(r'^\d*\.?\d*')),
      ],
      style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w600),
      validator: (value) {
        if (value == null || value.trim().isEmpty) return null;
        return Validators.positiveNumber(value, fieldName: 'Cost');
      },
    );
  }

  Widget _buildNoAssets(BuildContext context, LifeFlowScreenColors colors) {
    final theme = Theme.of(context);
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const AssetBadge(group: AssetGroup.vehicle, size: 72),
            const SizedBox(height: 16),
            Text(
              'Add an asset first',
              style: theme.textTheme.titleMedium?.copyWith(
                fontWeight: FontWeight.w700,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              'Services belong to an asset — your car, AC, laptop… '
              'Add one, then come straight back here.',
              textAlign: TextAlign.center,
              style: theme.textTheme.bodyMedium,
            ),
            const SizedBox(height: 20),
            FilledButton.icon(
              onPressed: _addAsset,
              icon: const Icon(Icons.add_rounded),
              label: const Text('Add Asset'),
            ),
          ],
        ),
      ),
    );
  }
}
