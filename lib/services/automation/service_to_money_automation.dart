import 'package:flutter/material.dart';
import 'package:lifeflow/data/models/currency_model.dart';
import 'package:lifeflow/services/currency_service.dart';
import '../../../data/models/service_record.dart';
import '../../../data/models/transaction.dart';
import '../../../data/repositories/transaction_repository.dart';
import '../../../core/utils/error_handler.dart';

/// Service to handle Services → Money automation
/// When a service is marked as completed, offer to create an expense transaction
class ServiceToMoneyAutomation {
  static final ServiceToMoneyAutomation instance = ServiceToMoneyAutomation._();
  ServiceToMoneyAutomation._();

  final _transactionRepo = TransactionRepository();

  /// Show dialog asking if user wants to create expense from completed service
  Future<bool> showCreateExpenseDialog({
    required BuildContext context,
    required ServiceRecord service,
    required String assetName,
  }) async {
    final result = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Row(
          children: [
            Icon(Icons.build_circle, color: Colors.purple),
            SizedBox(width: 12),
            Text('Create Expense?'),
          ],
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Would you like to create an expense entry for this service?',
              style: TextStyle(fontSize: 14),
            ),
            const SizedBox(height: 16),
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: Colors.purple.withValues(alpha: 0.1),
                borderRadius: BorderRadius.circular(8),
                border: Border.all(color: Colors.purple.withValues(alpha: 0.3)),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  _DetailRow(label: 'Service', value: service.serviceType),
                  const SizedBox(height: 4),
                  _DetailRow(label: 'Asset', value: assetName),
                  const SizedBox(height: 4),
                  if (service.cost != null)
                    _DetailRow(
                      label: 'Cost',
                      value:
                          Currencies.fromCode(service.currency ?? CurrencyService.instance.code).format(service.cost!),
                    ),
                  if (service.cost != null) const SizedBox(height: 4),
                  _DetailRow(label: 'Date', value: _formatDate(DateTime.now())),
                ],
              ),
            ),
            const SizedBox(height: 12),
            const Text(
              '💡 This will automatically record the service cost in your Money tracker.',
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

  /// Create expense transaction from service completion
  Future<void> createExpenseFromService({
    required BuildContext context,
    required ServiceRecord service,
    required String assetName,
    required int categoryId,
  }) async {
    try {
      // If service has no cost, don't create expense
      if (service.cost == null || service.cost! <= 0) {
        if (!context.mounted) return;
        context.showWarning('Service has no cost specified');
        return;
      }

      final transaction = Transaction()
        ..type = TransactionType.expense
        ..amount = service.cost!
        ..categoryId = categoryId
        ..date = DateTime.now()
        ..currency = service.currency ?? CurrencyService.instance.code
        ..scope = TransactionScope
            .personal // Default to personal
        ..note =
            'Auto-created from service: ${service.serviceType} for $assetName';

      await _transactionRepo.create(transaction);

      if (!context.mounted) return;

      // Show success message
      context.showSuccess(
        '✅ Expense created: ${Currencies.fromCode(service.currency ?? CurrencyService.instance.code).format(service.cost!)} for ${service.serviceType} of $assetName',
      );
    } catch (e) {
      ErrorHandler.logError('ServiceToMoneyAutomation.createExpense', e);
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
