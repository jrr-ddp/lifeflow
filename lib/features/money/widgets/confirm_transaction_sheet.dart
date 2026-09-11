import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../../../data/models/transaction.dart';
import '../../../data/models/recurring_transaction.dart';
import '../../../data/repositories/transaction_repository.dart';
import '../../../data/repositories/recurring_transaction_repository.dart';
import '../../../core/utils/error_handler.dart';
import '../add_transaction_screen.dart';

/// Bottom sheet for two scenarios:
///
/// 1. **Confirm pending** — pass [pendingTransaction]. The user can adjust the
///    actual date and amount before confirming an auto-generated pending entry.
///
/// 2. **Record now** — pass [recurring]. Creates a new confirmed transaction
///    immediately (e.g. salary arrived early) and advances the schedule.
///
/// Returns `true` if any transaction was saved (caller should refresh state).
class ConfirmTransactionSheet extends StatefulWidget {
  final Transaction? pendingTransaction;
  final RecurringTransaction? recurring;

  const ConfirmTransactionSheet({
    super.key,
    this.pendingTransaction,
    this.recurring,
  }) : assert(
         pendingTransaction != null || recurring != null,
         'Provide either pendingTransaction or recurring',
       );

  @override
  State<ConfirmTransactionSheet> createState() =>
      _ConfirmTransactionSheetState();
}

class _ConfirmTransactionSheetState extends State<ConfirmTransactionSheet> {
  final _amountController = TextEditingController();
  final _noteController = TextEditingController();

  late DateTime _date;
  late TransactionType _type;
  late String _title;
  bool _loading = false;

  @override
  void initState() {
    super.initState();
    if (widget.pendingTransaction != null) {
      final t = widget.pendingTransaction!;
      _date = t.date;
      _type = t.type;
      _amountController.text = t.amount.toStringAsFixed(2);
      _noteController.text = t.note ?? '';
      _title = t.type == TransactionType.income
          ? 'Confirm Income'
          : 'Confirm Expense';
    } else {
      final r = widget.recurring!;
      _date = DateTime.now();
      _type = r.type;
      _amountController.text = r.amount.toStringAsFixed(2);
      _noteController.text = r.note ?? '';
      _title = 'Record ${r.title}';
    }
  }

  @override
  void dispose() {
    _amountController.dispose();
    _noteController.dispose();
    super.dispose();
  }

  Future<void> _confirm() async {
    final amount = double.tryParse(_amountController.text);
    if (amount == null || amount <= 0) {
      context.showWarning('Enter a valid amount');
      return;
    }

    setState(() => _loading = true);
    try {
      final note = _noteController.text.trim().isEmpty
          ? null
          : _noteController.text.trim();

      if (widget.pendingTransaction != null) {
        await TransactionRepository().confirmTransaction(
          widget.pendingTransaction!.id,
          date: _date,
          amount: amount,
          note: note,
        );
      } else {
        await RecurringTransactionRepository().recordNow(
          widget.recurring!,
          date: _date,
          amount: amount,
          note: note,
        );
      }

      if (!mounted) return;
      context.showSuccess('Saved');
      Navigator.pop(context, true);
    } catch (e) {
      ErrorHandler.logError('ConfirmTransactionSheet._confirm', e);
      if (!mounted) return;
      context.showError(e);
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _dismiss() async {
    if (widget.pendingTransaction == null) {
      Navigator.pop(context);
      return;
    }
    final confirm = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Dismiss Entry'),
        content: const Text(
          'This removes the pending entry without recording it. Continue?',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(ctx, true),
            style: TextButton.styleFrom(
              foregroundColor: Theme.of(context).colorScheme.error,
            ),
            child: const Text('Dismiss'),
          ),
        ],
      ),
    );
    if (confirm == true) {
      await TransactionRepository().delete(widget.pendingTransaction!.id);
      if (!mounted) return;
      Navigator.pop(context, true);
    }
  }

  /// "Skip / remind later" — moves the pending entry's expected date forward so
  /// its reminder resurfaces later. Forward only (the payment may land a few
  /// days late); to record it for an earlier date, use Confirm with the date
  /// picker instead.
  Future<void> _skip() async {
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final tomorrow = today.add(const Duration(days: 1));

    final picked = await showModalBottomSheet<DateTime>(
      context: context,
      builder: (ctx) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Padding(
              padding: EdgeInsets.fromLTRB(16, 16, 16, 4),
              child: Align(
                alignment: Alignment.centerLeft,
                child: Text('Remind me…'),
              ),
            ),
            ListTile(
              leading: const Icon(Icons.wb_sunny_outlined),
              title: const Text('Tomorrow'),
              onTap: () => Navigator.pop(ctx, tomorrow),
            ),
            ListTile(
              leading: const Icon(Icons.calendar_view_week_outlined),
              title: const Text('In 3 days'),
              onTap: () => Navigator.pop(ctx, today.add(const Duration(days: 3))),
            ),
            ListTile(
              leading: const Icon(Icons.event_outlined),
              title: const Text('Pick a date…'),
              onTap: () async {
                final d = await showDatePicker(
                  context: ctx,
                  initialDate: tomorrow,
                  firstDate: tomorrow,
                  lastDate: DateTime.now().add(const Duration(days: 365)),
                );
                if (ctx.mounted) Navigator.pop(ctx, d);
              },
            ),
          ],
        ),
      ),
    );

    if (picked == null) return;

    setState(() => _loading = true);
    try {
      await TransactionRepository().snoozePending(
        widget.pendingTransaction!.id,
        picked,
      );
      if (!mounted) return;
      context.showSuccess(
        'Reminder moved to ${picked.day}/${picked.month}/${picked.year}',
      );
      Navigator.pop(context, true);
    } catch (e) {
      ErrorHandler.logError('ConfirmTransactionSheet._skip', e);
      if (!mounted) return;
      context.showError(e);
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final isIncome = _type == TransactionType.income;
    final accentColor = isIncome ? Colors.green : Colors.red;

    return Padding(
      padding: EdgeInsets.only(
        bottom: MediaQuery.of(context).viewInsets.bottom,
      ),
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(24, 16, 24, 32),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // Handle bar
            Center(
              child: Container(
                width: 40,
                height: 4,
                margin: const EdgeInsets.only(bottom: 20),
                decoration: BoxDecoration(
                  color: Theme.of(context).dividerColor,
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
            ),

            // Header
            Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(10),
                  decoration: BoxDecoration(
                    color: accentColor.withValues(alpha: 0.12),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Icon(
                    isIncome
                        ? Icons.add_circle_outline
                        : Icons.remove_circle_outline,
                    color: accentColor,
                    size: 24,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Text(
                    _title,
                    style: Theme.of(context).textTheme.titleLarge?.copyWith(
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 24),

            // Date picker row
            InkWell(
              onTap: () async {
                final picked = await showDatePicker(
                  context: context,
                  initialDate: _date,
                  firstDate: DateTime(2020),
                  lastDate: DateTime.now().add(const Duration(days: 30)),
                );
                if (picked != null) setState(() => _date = picked);
              },
              borderRadius: BorderRadius.circular(12),
              child: Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 16,
                  vertical: 14,
                ),
                decoration: BoxDecoration(
                  border: Border.all(color: Theme.of(context).dividerColor),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Row(
                  children: [
                    const Icon(Icons.calendar_today, size: 18),
                    const SizedBox(width: 12),
                    Text(
                      'Date: ${_date.day}/${_date.month}/${_date.year}',
                      style: Theme.of(context).textTheme.bodyMedium,
                    ),
                    const Spacer(),
                    Icon(
                      Icons.edit,
                      size: 16,
                      color: Theme.of(context).colorScheme.primary,
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 12),

            // Amount field
            TextFormField(
              controller: _amountController,
              decoration: InputDecoration(
                labelText: 'Actual Amount',
                helperText: 'Edit if the actual amount differs',
                border: const OutlineInputBorder(),
                prefixIcon: Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 14,
                    vertical: 14,
                  ),
                  child: Text(
                    isIncome ? '+' : '−',
                    style: TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.bold,
                      color: accentColor,
                    ),
                  ),
                ),
              ),
              keyboardType: const TextInputType.numberWithOptions(decimal: true),
              inputFormatters: [
                FilteringTextInputFormatter.allow(RegExp(r'^\d*\.?\d{0,2}')),
              ],
              style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w600),
            ),
            const SizedBox(height: 12),

            // Note field
            TextFormField(
              controller: _noteController,
              decoration: const InputDecoration(
                labelText: 'Note (Optional)',
                border: OutlineInputBorder(),
                hintText: 'e.g. "Leave salary included"',
              ),
              maxLines: 2,
            ),
            const SizedBox(height: 20),

            // Add Extra shortcut
            OutlinedButton.icon(
              onPressed: () async {
                final result = await Navigator.push<bool>(
                  context,
                  MaterialPageRoute(
                    builder: (_) =>
                        AddTransactionScreen(initialType: _type),
                  ),
                );
                if (result == true && mounted) Navigator.pop(context, true);
              },
              icon: const Icon(Icons.add, size: 16),
              label: const Text('Add Extra (e.g. leave salary)'),
            ),

            // Skip / remind later (pending entries only)
            if (widget.pendingTransaction != null) ...[
              const SizedBox(height: 4),
              TextButton.icon(
                onPressed: _loading ? null : _skip,
                icon: const Icon(Icons.snooze, size: 16),
                label: const Text('Skip / Remind later'),
              ),
            ],
            const SizedBox(height: 12),

            // Confirm / Dismiss buttons
            Row(
              children: [
                if (widget.pendingTransaction != null) ...[
                  Expanded(
                    child: OutlinedButton(
                      onPressed: _loading ? null : _dismiss,
                      style: OutlinedButton.styleFrom(
                        foregroundColor: Theme.of(context).colorScheme.error,
                        side: BorderSide(
                          color: Theme.of(context).colorScheme.error,
                        ),
                        padding: const EdgeInsets.symmetric(vertical: 14),
                      ),
                      child: const Text('Dismiss'),
                    ),
                  ),
                  const SizedBox(width: 8),
                ],
                Expanded(
                  flex: 2,
                  child: FilledButton(
                    onPressed: _loading ? null : _confirm,
                    style: FilledButton.styleFrom(
                      backgroundColor: accentColor,
                      padding: const EdgeInsets.symmetric(vertical: 14),
                    ),
                    child: _loading
                        ? const SizedBox(
                            height: 20,
                            width: 20,
                            child: CircularProgressIndicator(
                              strokeWidth: 2,
                              color: Colors.white,
                            ),
                          )
                        : const Text('Confirm & Save'),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
