import 'package:flutter/material.dart';
import '../../../data/models/bill.dart';
import '../../../data/models/transaction.dart';
import '../../../data/repositories/transaction_repository.dart';
import '../../../data/repositories/category_repository.dart';
import '../../../core/utils/error_handler.dart';

/// Service to handle Bills → Money automation
/// When a bill is marked as paid, offer to create an expense transaction
class BillToMoneyAutomation {
  static final BillToMoneyAutomation instance = BillToMoneyAutomation._();
  BillToMoneyAutomation._();

  final _transactionRepo = TransactionRepository();
  final _categoryRepo = CategoryRepository();

  /// Show dialog asking if user wants to create expense from paid bill
  Future<bool> showCreateExpenseDialog({
    required BuildContext context,
    required Bill bill,
  }) async {
    // Get category name from categoryId
    final categories = await _categoryRepo.getAll();
    final category = categories.firstWhere(
      (c) => c.id == bill.categoryId,
      orElse: () => categories.first,
    );

    if (!context.mounted) return false;

    final result = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Row(
          children: [
            Icon(Icons.receipt_long, color: Colors.blue),
            SizedBox(width: 12),
            Text('Create Expense?'),
          ],
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Would you like to create an expense entry for this payment?',
              style: TextStyle(fontSize: 14),
            ),
            const SizedBox(height: 16),
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: Colors.blue.withValues(alpha: 0.1),
                borderRadius: BorderRadius.circular(8),
                border: Border.all(color: Colors.blue.withValues(alpha: 0.3)),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  _DetailRow(label: 'Bill', value: bill.name),
                  const SizedBox(height: 4),
                  _DetailRow(
                    label: 'Amount',
                    value: '${bill.currency} ${bill.amount.toStringAsFixed(2)}',
                  ),
                  const SizedBox(height: 4),
                  _DetailRow(label: 'Date', value: _formatDate(DateTime.now())),
                  const SizedBox(height: 4),
                  _DetailRow(label: 'Category', value: category.name),
                ],
              ),
            ),
            const SizedBox(height: 12),
            const Text(
              '💡 This will save you time by automatically recording the expense in your Money tracker.',
              style: TextStyle(fontSize: 12, color: Colors.grey),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Skip'),
          ),
          FilledButton.icon(
            onPressed: () => Navigator.pop(context, true),
            icon: const Icon(Icons.add_circle),
            label: const Text('Create Expense'),
          ),
        ],
      ),
    );

    return result ?? false;
  }

  /// Create expense transaction from bill payment
  Future<void> createExpenseFromBill({
    required BuildContext context,
    required Bill bill,
    required int categoryId,
  }) async {
    try {
      final transaction = Transaction()
        ..type = TransactionType.expense
        ..amount = bill.amount
        ..categoryId = categoryId
        ..date = DateTime.now()
        ..currency = bill.currency
        ..accountId = bill.accountId
        ..scope = TransactionScope.personal
        ..isPersonal = true
        ..note = 'Auto-created from bill: ${bill.name}';

      await _transactionRepo.create(transaction);

      if (!context.mounted) return;

      // Show success message
      context.showSuccess(
        '✅ Expense created: ${bill.currency} ${bill.amount.toStringAsFixed(2)}',
      );
    } catch (e) {
      ErrorHandler.logError('BillToMoneyAutomation.createExpense', e);
      if (!context.mounted) return;
      context.showError(e);
    }
  }

  /// Format date helper
  static String _formatDate(DateTime date) {
    return '${date.day}/${date.month}/${date.year}';
  }
}

/// Detail row widget for dialog
class _DetailRow extends StatelessWidget {
  final String label;
  final String value;

  const _DetailRow({required this.label, required this.value});

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text(label, style: const TextStyle(fontSize: 13, color: Colors.grey)),
        Text(
          value,
          style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600),
        ),
      ],
    );
  }
}
