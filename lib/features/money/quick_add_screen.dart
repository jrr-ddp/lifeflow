import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../app/theme/lifeflow_theme.dart';
import '../../core/config/premium_config.dart';
import '../../core/text_suggestions/suggestion_providers.dart';
import '../../core/utils/validators.dart';
import '../../core/widgets/icon_picker.dart';
import '../../core/widgets/smart_text_field.dart';
import '../../data/local/isar_service.dart';
import '../../data/models/account.dart';
import '../../data/models/app_settings.dart';
import '../../data/models/category.dart';
import '../../data/models/currency_model.dart';
import '../../data/models/task_item.dart';
import '../../data/models/transaction.dart';
import '../../data/repositories/account_repository.dart';
import '../../data/repositories/category_repository.dart';
import '../../data/repositories/task_repository.dart';
import '../../data/repositories/transaction_repository.dart';
import '../../providers/premium_status_provider.dart';
import '../../services/currency_service.dart';
import '../../services/default_account_service.dart';
import '../../services/security/biometric_service.dart';
import '../../services/security/secure_storage_service.dart';
import '../../widgets/currency_selector_dialog.dart';

/// Entry point screen for the home-screen "Quick Add" widget.
///
/// Runs inside its own lightweight Flutter engine (see lib/quick_add_main.dart)
/// so it never pays for the main app's splash screen, auth check, Firebase or
/// RevenueCat init. It talks to the same Isar database and repositories as the
/// full app — Isar supports attaching to an already-open instance from a
/// second isolate/engine.
class QuickAddScreen extends StatefulWidget {
  const QuickAddScreen({super.key});

  @override
  State<QuickAddScreen> createState() => _QuickAddScreenState();
}

enum _LockState { checking, locked, unlocked, notRequired }

/// Only Expense, Income and Task belong on a "capture it right now" surface:
/// both are high-frequency, spontaneous actions with no required link to
/// another record. Bill/Asset are deliberate, low-frequency setup actions,
/// and Service can't be added cold since it requires an existing Asset.
enum _QuickAddType { expense, income, task }

/// How many categories show inline before overflowing into the "More" sheet.
const int _inlineCategoryCap = 6;

/// Returns 23:59 on [date]'s calendar day — used as the due-date time for the
/// "Today"/"Tomorrow"/date-picker task shortcuts in Quick Add.
DateTime quickAddEndOfDay(DateTime date) =>
    DateTime(date.year, date.month, date.day, 23, 59);

/// Whether [a] falls on the same calendar day as [b] (ignoring time-of-day).
/// Returns false if [a] is null.
bool isSameCalendarDay(DateTime? a, DateTime b) {
  if (a == null) return false;
  return a.year == b.year && a.month == b.month && a.day == b.day;
}

/// Picks which categories show in Quick Add's inline row vs. the "More"
/// overflow sheet: the first [cap] categories (favorites-first), with
/// [selected] swapped in if it falls outside that set — e.g. because it was
/// picked from the "More" sheet — so the current selection stays visible.
List<Category> capQuickAddCategories(
  List<Category> categories, {
  required int cap,
  Category? selected,
}) {
  if (categories.length <= cap) return categories;
  final top = categories.take(cap).toList();
  if (selected != null && !top.any((c) => c.id == selected.id)) {
    top.removeLast();
    top.insert(0, selected);
  }
  return top;
}

class _QuickAddScreenState extends State<QuickAddScreen> {
  final _formKey = GlobalKey<FormState>();
  final _amountController = TextEditingController();
  final _noteController = TextEditingController();
  final _taskTitleController = TextEditingController();
  final _pinController = TextEditingController();

  _LockState _lockState = _LockState.checking;
  bool _biometricEnabled = false;
  String? _lockError;
  bool _verifyingPin = false;

  _QuickAddType _type = _QuickAddType.expense;
  DateTime? _taskDueDate;

  List<Category> _categories = [];
  Category? _selectedCategory;
  List<Account> _accounts = [];
  Account? _selectedAccount;
  String _selectedCurrency = 'AED';
  bool _loadingForm = true;
  bool _saving = false;

  bool _hasFullAccess = true;
  int _transactionCount = 0;
  int _taskCount = 0;

  bool get _limitReached {
    if (_hasFullAccess) return false;
    if (_type == _QuickAddType.task) {
      return _taskCount >= PremiumConfig.freeTaskLimit;
    }
    return _transactionCount >= PremiumConfig.freeTransactionLimit;
  }

  @override
  void initState() {
    super.initState();
    _checkLock();
  }

  @override
  void dispose() {
    _amountController.dispose();
    _noteController.dispose();
    _taskTitleController.dispose();
    _pinController.dispose();
    super.dispose();
  }

  Future<void> _checkLock() async {
    try {
      final isar = await IsarService.ensureInitialized();
      final settings = await isar.appSettings.get(1);
      final lockEnabled = settings?.appLockEnabled ?? false;

      if (!lockEnabled) {
        setState(() => _lockState = _LockState.notRequired);
        await _loadForm();
        return;
      }

      final biometricEnabled = await SecureStorageService.instance
          .isBiometricEnabled();
      if (!mounted) return;
      setState(() {
        _lockState = _LockState.locked;
        _biometricEnabled = biometricEnabled;
      });

      // Offer biometric immediately for a fast unlock.
      if (biometricEnabled) {
        _authenticateWithBiometric();
      }
    } catch (e) {
      // Fail closed: if we can't determine lock state, don't skip it.
      if (!mounted) return;
      setState(() {
        _lockState = _LockState.locked;
        _lockError = 'Unable to verify lock status. Enter your PIN.';
      });
    }
  }

  Future<void> _authenticateWithBiometric() async {
    final result = await BiometricService.instance.authenticate();
    if (!mounted) return;
    if (result == BiometricAuthResult.success) {
      setState(() => _lockState = _LockState.unlocked);
      await _loadForm();
    }
  }

  Future<void> _verifyPin() async {
    final pin = _pinController.text;
    if (pin.length < 4) {
      setState(() => _lockError = 'Enter your PIN');
      return;
    }
    setState(() {
      _verifyingPin = true;
      _lockError = null;
    });

    final valid = await SecureStorageService.instance.verifyPin(pin);
    if (!mounted) return;
    if (valid) {
      setState(() => _lockState = _LockState.unlocked);
      await _loadForm();
    } else {
      setState(() {
        _verifyingPin = false;
        _lockError = 'Incorrect PIN';
        _pinController.clear();
      });
    }
  }

  Future<void> _loadForm() async {
    try {
      final isar = await IsarService.ensureInitialized();

      final categories = await CategoryRepository().getByType(
        CategoryType.money,
      );
      categories.sort((a, b) {
        if (a.isFavorite && !b.isFavorite) return -1;
        if (!a.isFavorite && b.isFavorite) return 1;
        return a.name.compareTo(b.name);
      });

      final accounts = await AccountRepository().getAll();
      final defaultAccount = await DefaultAccountService.getEffectiveDefault(
        accounts,
      );

      final prefs = await SharedPreferences.getInstance();
      final hasFullAccess = prefs.getBool(cachedHasFullAccessKey) ?? true;
      final transactionCount = await isar.transactions.count();
      final taskCount = await isar.taskItems.count();

      if (!mounted) return;
      setState(() {
        _categories = categories;
        _selectedCategory = categories.isNotEmpty ? categories.first : null;
        _accounts = accounts;
        _selectedAccount = defaultAccount;
        _selectedCurrency =
            defaultAccount?.currency ?? CurrencyService.instance.code;
        _hasFullAccess = hasFullAccess;
        _transactionCount = transactionCount;
        _taskCount = taskCount;
        _loadingForm = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() => _loadingForm = false);
    }
  }

  Future<void> _pickTaskDate() async {
    final now = DateTime.now();
    final picked = await showDatePicker(
      context: context,
      initialDate: _taskDueDate ?? now,
      firstDate: now.subtract(const Duration(days: 1)),
      lastDate: now.add(const Duration(days: 3650)),
    );
    if (picked != null) {
      setState(() => _taskDueDate = quickAddEndOfDay(picked));
    }
  }

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) return;
    if (_type != _QuickAddType.task && _selectedCategory == null) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(const SnackBar(content: Text('Choose a category')));
      return;
    }

    setState(() => _saving = true);
    try {
      if (_type == _QuickAddType.task) {
        final task = TaskItem()
          ..title = _taskTitleController.text.trim()
          ..description = _noteController.text.trim().isEmpty
              ? null
              : _noteController.text.trim()
          ..dueDate = _taskDueDate
          ..priority = TaskPriority.medium;
        await TaskRepository().create(task);
      } else {
        final transaction = Transaction()
          ..amount = double.parse(_amountController.text)
          ..categoryId = _selectedCategory!.id
          ..type = _type == _QuickAddType.income
              ? TransactionType.income
              : TransactionType.expense
          ..scope = TransactionScope.personal
          ..isPersonal = true
          ..date = DateTime.now()
          ..note = _noteController.text.trim().isEmpty
              ? null
              : _noteController.text.trim()
          ..currency = _selectedCurrency
          ..accountId = _selectedAccount?.id;
        await TransactionRepository().create(transaction);
      }

      HapticFeedback.mediumImpact();
      if (!mounted) return;
      SystemNavigator.pop();
    } catch (e) {
      if (!mounted) return;
      setState(() => _saving = false);
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Could not save. Please try again.')),
      );
    }
  }

  /// The inline row shows the top [_inlineCategoryCap] categories (favorites
  /// first). If the current selection falls outside that set — because it
  /// was picked from the "More" sheet — it's swapped into the row so the
  /// user can still see what's selected without reopening the sheet.
  List<Category> get _inlineCategories => capQuickAddCategories(
    _categories,
    cap: _inlineCategoryCap,
    selected: _selectedCategory,
  );

  Future<void> _pickCategoryFromSheet() async {
    final selected = await showModalBottomSheet<Category>(
      context: context,
      showDragHandle: true,
      isScrollControlled: true,
      builder: (context) => _CategoryPickerSheet(
        categories: _categories,
        selectedId: _selectedCategory?.id,
      ),
    );
    if (selected != null) {
      setState(() => _selectedCategory = selected);
    }
  }

  void _openFullApp() {
    // No premium data available in this lightweight engine — just close and
    // let the user open LifeFlow normally to upgrade.
    SystemNavigator.pop();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.black54,
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(16),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 420),
              child: Material(
                borderRadius: BorderRadius.circular(LifeFlowTheme.radius),
                clipBehavior: Clip.antiAlias,
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: _buildContent(),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildContent() {
    switch (_lockState) {
      case _LockState.checking:
        return const SizedBox(
          height: 120,
          child: Center(child: CircularProgressIndicator()),
        );
      case _LockState.locked:
        return _buildLockGate();
      case _LockState.notRequired:
      case _LockState.unlocked:
        return _loadingForm ? _buildLoadingForm() : _buildForm();
    }
  }

  Widget _buildLoadingForm() {
    return const SizedBox(
      height: 120,
      child: Center(child: CircularProgressIndicator()),
    );
  }

  Widget _buildLockGate() {
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const Icon(Icons.lock_outline, size: 40),
        const SizedBox(height: 12),
        Text(
          'Unlock to continue',
          textAlign: TextAlign.center,
          style: Theme.of(
            context,
          ).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w700),
        ),
        const SizedBox(height: 16),
        TextField(
          controller: _pinController,
          decoration: InputDecoration(
            labelText: 'PIN',
            border: const OutlineInputBorder(),
            errorText: _lockError,
          ),
          obscureText: true,
          keyboardType: TextInputType.number,
          maxLength: 6,
          inputFormatters: [FilteringTextInputFormatter.digitsOnly],
          onSubmitted: (_) => _verifyPin(),
        ),
        const SizedBox(height: 8),
        FilledButton(
          onPressed: _verifyingPin ? null : _verifyPin,
          child: _verifyingPin
              ? const SizedBox(
                  height: 18,
                  width: 18,
                  child: CircularProgressIndicator(strokeWidth: 2),
                )
              : const Text('Unlock'),
        ),
        if (_biometricEnabled) ...[
          const SizedBox(height: 8),
          OutlinedButton.icon(
            onPressed: _authenticateWithBiometric,
            icon: const Icon(Icons.fingerprint),
            label: const Text('Use Biometric'),
          ),
        ],
        TextButton(
          onPressed: () => SystemNavigator.pop(),
          child: const Text('Cancel'),
        ),
      ],
    );
  }

  Widget _buildForm() {
    return Form(
      key: _formKey,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            'Quick Add',
            style: Theme.of(
              context,
            ).textTheme.titleLarge?.copyWith(fontWeight: FontWeight.w700),
          ),
          const SizedBox(height: 16),
          SegmentedButton<_QuickAddType>(
            showSelectedIcon: false,
            style: const ButtonStyle(
              visualDensity: VisualDensity.compact,
              tapTargetSize: MaterialTapTargetSize.shrinkWrap,
              padding: WidgetStatePropertyAll(
                EdgeInsets.symmetric(horizontal: 4),
              ),
            ),
            segments: const [
              ButtonSegment(
                value: _QuickAddType.expense,
                label: Text('Expense'),
              ),
              ButtonSegment(
                value: _QuickAddType.income,
                label: Text('Income'),
              ),
              ButtonSegment(value: _QuickAddType.task, label: Text('Task')),
            ],
            selected: {_type},
            onSelectionChanged: (selection) =>
                setState(() => _type = selection.first),
          ),
          const SizedBox(height: 16),
          if (_limitReached) _buildLimitReached() else _buildTypeBody(),
        ],
      ),
    );
  }

  Widget _buildLimitReached() {
    final label = _type == _QuickAddType.task ? 'tasks' : 'transactions';
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(
          Icons.lock_outline,
          size: 40,
          color: Theme.of(context).colorScheme.primary,
        ),
        const SizedBox(height: 12),
        Text(
          'Free limit reached',
          style: Theme.of(
            context,
          ).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w700),
        ),
        const SizedBox(height: 8),
        Text(
          'Open LifeFlow to upgrade to Premium for unlimited $label.',
          textAlign: TextAlign.center,
        ),
        const SizedBox(height: 16),
        FilledButton(
          onPressed: _openFullApp,
          child: const Text('Open LifeFlow'),
        ),
      ],
    );
  }

  Widget _buildTypeBody() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (_type == _QuickAddType.task) ..._buildTaskFields() else ..._buildTransactionFields(),
        const SizedBox(height: 16),
        SmartTextField(
          key: const ValueKey('quick_add_note'),
          controller: _noteController,
          suggestionField: _type == _QuickAddType.task
              ? SuggestionField.taskDescription
              : SuggestionField.transactionNote,
          decoration: InputDecoration(
            labelText: _type == _QuickAddType.task
                ? 'Description (optional)'
                : 'Note (optional)',
            border: const OutlineInputBorder(),
          ),
          maxLines: 2,
          maxLength: 500,
          validator: Validators.note,
        ),
        const SizedBox(height: 8),
        Row(
          children: [
            Expanded(
              child: TextButton(
                onPressed: () => SystemNavigator.pop(),
                child: const Text('Cancel'),
              ),
            ),
            const SizedBox(width: 8),
            Expanded(
              child: FilledButton(
                onPressed: _saving ? null : _save,
                child: _saving
                    ? const SizedBox(
                        height: 18,
                        width: 18,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      )
                    : const Text('Save'),
              ),
            ),
          ],
        ),
      ],
    );
  }

  Future<void> _pickCurrency() async {
    HapticFeedback.lightImpact();
    final selected = await showDialog<Currency>(
      context: context,
      builder: (context) => const CurrencySelector(),
    );
    if (selected != null) {
      setState(() => _selectedCurrency = selected.code);
    }
  }

  List<Widget> _buildTransactionFields() {
    final currency = Currencies.fromCode(_selectedCurrency);
    return [
      TextFormField(
        key: const ValueKey('quick_add_amount'),
        controller: _amountController,
        autofocus: true,
        decoration: InputDecoration(
          labelText: 'Amount',
          border: const OutlineInputBorder(),
          hintText: '0.00',
          prefixIcon: InkWell(
            onTap: _pickCurrency,
            child: Padding(
              padding: const EdgeInsets.only(left: 12, right: 6),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  if (currency.pngAsset != null)
                    Image.asset(
                      currency.pngAsset!,
                      width: 16,
                      height: 16,
                      color: Theme.of(context).colorScheme.primary,
                      colorBlendMode: BlendMode.srcIn,
                    )
                  else
                    Text(
                      currency.symbol,
                      style: TextStyle(
                        fontSize: 15,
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
                  Icon(
                    Icons.arrow_drop_down,
                    size: 18,
                    color: Theme.of(context).colorScheme.primary,
                  ),
                ],
              ),
            ),
          ),
        ),
        keyboardType: const TextInputType.numberWithOptions(decimal: true),
        style: const TextStyle(fontSize: 22, fontWeight: FontWeight.w600),
        validator: Validators.amount,
      ),
      const SizedBox(height: 16),
      if (_categories.isEmpty)
        const Text('No categories yet — open LifeFlow first.')
      else
        SizedBox(
          height: 44,
          child: ListView.separated(
            scrollDirection: Axis.horizontal,
            itemCount:
                _inlineCategories.length +
                (_categories.length > _inlineCategoryCap ? 1 : 0),
            separatorBuilder: (_, _) => const SizedBox(width: 8),
            itemBuilder: (context, index) {
              if (index == _inlineCategories.length) {
                return ActionChip(
                  avatar: const Icon(Icons.more_horiz, size: 18),
                  label: const Text('More'),
                  onPressed: _pickCategoryFromSheet,
                );
              }
              final category = _inlineCategories[index];
              final selected = _selectedCategory?.id == category.id;
              return ChoiceChip(
                selected: selected,
                onSelected: (_) =>
                    setState(() => _selectedCategory = category),
                avatar: Icon(IconPicker.getIcon(category.iconKey), size: 18),
                label: Text(category.name),
              );
            },
          ),
        ),
      if (_accounts.length > 1) ...[
        const SizedBox(height: 16),
        SizedBox(
          height: 40,
          child: ListView.separated(
            scrollDirection: Axis.horizontal,
            itemCount: _accounts.length,
            separatorBuilder: (_, _) => const SizedBox(width: 8),
            itemBuilder: (context, index) {
              final account = _accounts[index];
              final selected = _selectedAccount?.id == account.id;
              return ChoiceChip(
                selected: selected,
                onSelected: (_) => setState(() {
                  _selectedAccount = account;
                  _selectedCurrency = account.currency;
                }),
                avatar: Icon(IconPicker.getIcon(account.iconKey), size: 16),
                label: Text(account.name),
              );
            },
          ),
        ),
      ],
    ];
  }

  List<Widget> _buildTaskFields() {
    final now = DateTime.now();
    final tomorrow = now.add(const Duration(days: 1));
    final isPreset = _taskDueDate == null ||
        isSameCalendarDay(_taskDueDate, now) ||
        isSameCalendarDay(_taskDueDate, tomorrow);

    return [
      TextFormField(
        key: const ValueKey('quick_add_title'),
        controller: _taskTitleController,
        autofocus: true,
        decoration: const InputDecoration(
          labelText: 'Task title',
          border: OutlineInputBorder(),
        ),
        style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w600),
        validator: Validators.taskTitle,
      ),
      const SizedBox(height: 16),
      Wrap(
        spacing: 8,
        runSpacing: 8,
        children: [
          ChoiceChip(
            selected: _taskDueDate == null,
            onSelected: (_) => setState(() => _taskDueDate = null),
            label: const Text('No date'),
          ),
          ChoiceChip(
            selected: isSameCalendarDay(_taskDueDate, now),
            onSelected: (_) =>
                setState(() => _taskDueDate = quickAddEndOfDay(now)),
            label: const Text('Today'),
          ),
          ChoiceChip(
            selected: isSameCalendarDay(_taskDueDate, tomorrow),
            onSelected: (_) =>
                setState(() => _taskDueDate = quickAddEndOfDay(tomorrow)),
            label: const Text('Tomorrow'),
          ),
          ActionChip(
            avatar: const Icon(Icons.calendar_month, size: 16),
            label: Text(
              isPreset
                  ? 'Pick date'
                  : '${_taskDueDate!.day}/${_taskDueDate!.month}/${_taskDueDate!.year}',
            ),
            onPressed: _pickTaskDate,
          ),
        ],
      ),
    ];
  }
}

/// Full category grid shown when the inline row's "More" chip is tapped.
/// Pops with the tapped [Category], or null if dismissed without a choice.
class _CategoryPickerSheet extends StatelessWidget {
  final List<Category> categories;
  final int? selectedId;

  const _CategoryPickerSheet({required this.categories, required this.selectedId});

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      child: ConstrainedBox(
        constraints: BoxConstraints(
          maxHeight: MediaQuery.of(context).size.height * 0.7,
        ),
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Choose a category',
                  style: Theme.of(context).textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 12),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: categories.map((category) {
                    final selected = category.id == selectedId;
                    return ChoiceChip(
                      selected: selected,
                      onSelected: (_) => Navigator.pop(context, category),
                      avatar: Icon(
                        IconPicker.getIcon(category.iconKey),
                        size: 18,
                      ),
                      label: Text(category.name),
                    );
                  }).toList(),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
