import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import 'package:lifeflow/app/theme/lifeflow_theme.dart';

import '../../core/widgets/currency_symbol.dart';
import '../../data/models/account.dart';
import '../../data/models/asset.dart';
import '../../data/models/category.dart';
import '../../data/models/service_record.dart';
import '../../data/repositories/category_repository.dart';
import '../../services/automation/service_to_money_automation.dart';
import '../../services/currency_service.dart';
import '../dashboard/dashboard_conroller.dart';
import 'add_edit_asset_screen.dart';
import 'add_edit_service_screen.dart';
import 'service_status.dart';
import 'services_controller.dart';

String formatServiceDate(DateTime d) => DateFormat('d MMM yyyy').format(d);

/// "Every 3 months", "Every year", "Every 45 days".
String serviceIntervalLabel(int days) {
  switch (days) {
    case 30:
      return 'Every month';
    case 60:
      return 'Every 2 months';
    case 90:
      return 'Every 3 months';
    case 180:
      return 'Every 6 months';
    case 365:
      return 'Every year';
    case 730:
      return 'Every 2 years';
    default:
      return 'Every $days days';
  }
}

/// Colour for a service status.
Color serviceStateColor(BuildContext context, ServiceState state) {
  final isDark = Theme.of(context).brightness == Brightness.dark;
  switch (state) {
    case ServiceState.overdue:
      return isDark ? LifeFlowPalette.darkDanger : LifeFlowPalette.lightDanger;
    case ServiceState.dueSoon:
      return isDark
          ? LifeFlowPalette.darkWarning
          : LifeFlowPalette.lightWarning;
    case ServiceState.ok:
      return isDark
          ? LifeFlowPalette.darkSuccess
          : LifeFlowPalette.lightSuccess;
    case ServiceState.oneTime:
      return Theme.of(context).textTheme.bodySmall?.color ?? Colors.grey;
  }
}

void _refresh(WidgetRef ref) {
  ref.read(servicesProvider.notifier).loadData();
  ref.read(dashboardProvider.notifier).loadDashboard();
}

Future<void> openAddService(
  BuildContext context,
  WidgetRef ref, {
  int? assetId,
}) async {
  final result = await Navigator.push(
    context,
    MaterialPageRoute(builder: (_) => AddEditServiceScreen(assetId: assetId)),
  );
  if (result == true) _refresh(ref);
}

Future<void> openEditService(
  BuildContext context,
  WidgetRef ref,
  ServiceRecord service,
) async {
  final result = await Navigator.push(
    context,
    MaterialPageRoute(builder: (_) => AddEditServiceScreen(service: service)),
  );
  if (result == true) _refresh(ref);
}

Future<void> openEditAsset(
  BuildContext context,
  WidgetRef ref,
  Asset asset,
) async {
  final result = await Navigator.push(
    context,
    MaterialPageRoute(builder: (_) => AddEditAssetScreen(asset: asset)),
  );
  if (result == true) _refresh(ref);
}

/// Marks [service] done today (moving the next due date on for repeating
/// services) and offers to log its cost as an expense.
Future<void> markServiceDone(
  BuildContext context,
  WidgetRef ref,
  ServiceRecord service,
  String assetName,
) async {
  final confirmed = await showDialog<bool>(
    context: context,
    builder: (ctx) => AlertDialog(
      title: const Text('Mark service done?'),
      content: Text(
        '"${service.serviceType}" on $assetName will be marked as done today.'
        '${service.nextDueDate != null && service.intervalDays > 0 ? '\n\nNext one: ${formatServiceDate(DateTime.now().add(Duration(days: service.intervalDays)))}.' : ''}',
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(ctx, false),
          child: const Text('Cancel'),
        ),
        FilledButton(
          onPressed: () => Navigator.pop(ctx, true),
          child: const Text('Mark done'),
        ),
      ],
    ),
  );
  if (confirmed != true) return;

  HapticFeedback.mediumImpact();
  service.lastServiceDate = DateTime.now();
  if (service.nextDueDate != null && service.intervalDays > 0) {
    service.nextDueDate = DateTime.now().add(
      Duration(days: service.intervalDays),
    );
  }
  await ref.read(servicesProvider.notifier).updateService(service);
  await ref.read(dashboardProvider.notifier).loadDashboard();

  if (!context.mounted) return;
  if (service.cost == null || service.cost! <= 0) return;

  final createExpense = await ServiceToMoneyAutomation.instance
      .showCreateExpenseDialog(
        context: context,
        service: service,
        assetName: assetName,
      );
  if (!createExpense || !context.mounted) return;

  final categories = await CategoryRepository().getAll();
  final category = categories.firstWhere(
    (c) =>
        c.name.toLowerCase().contains('service') ||
        c.name.toLowerCase().contains('maintenance'),
    orElse: () => categories.firstWhere((c) => c.type == CategoryType.money),
  );
  if (!context.mounted) return;
  await ServiceToMoneyAutomation.instance.createExpenseFromService(
    context: context,
    service: service,
    assetName: assetName,
    categoryId: category.id,
  );
  await ref.read(dashboardProvider.notifier).loadDashboard();
}

Future<bool> confirmDeleteService(
  BuildContext context,
  WidgetRef ref,
  ServiceRecord service,
) async {
  final ok = await showDialog<bool>(
    context: context,
    builder: (ctx) => AlertDialog(
      title: const Text('Delete service?'),
      content: Text('Delete "${service.serviceType}" and its schedule?'),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(ctx, false),
          child: const Text('Cancel'),
        ),
        TextButton(
          onPressed: () => Navigator.pop(ctx, true),
          style: TextButton.styleFrom(
            foregroundColor: Theme.of(ctx).colorScheme.error,
          ),
          child: const Text('Delete'),
        ),
      ],
    ),
  );
  if (ok != true) return false;
  await ref.read(servicesProvider.notifier).deleteService(service.id);
  await ref.read(dashboardProvider.notifier).loadDashboard();
  return true;
}

Future<bool> confirmDeleteAsset(
  BuildContext context,
  WidgetRef ref,
  Asset asset,
  int serviceCount,
) async {
  final ok = await showDialog<bool>(
    context: context,
    builder: (ctx) => AlertDialog(
      title: const Text('Delete asset?'),
      content: Text(
        serviceCount == 0
            ? 'Delete "${asset.name}"?'
            : 'Delete "${asset.name}" and its $serviceCount '
                  'service${serviceCount == 1 ? '' : 's'}?',
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(ctx, false),
          child: const Text('Cancel'),
        ),
        TextButton(
          onPressed: () => Navigator.pop(ctx, true),
          style: TextButton.styleFrom(
            foregroundColor: Theme.of(ctx).colorScheme.error,
          ),
          child: const Text('Delete'),
        ),
      ],
    ),
  );
  if (ok != true) return false;
  await ref.read(servicesProvider.notifier).deleteAsset(asset.id);
  await ref.read(dashboardProvider.notifier).loadDashboard();
  return true;
}

/// Bottom sheet with everything about one service and its actions.
Future<void> showServiceSheet(
  BuildContext context,
  WidgetRef ref,
  ServiceRecord service,
  Asset? asset, {
  Account? account,
}) {
  HapticFeedback.lightImpact();
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    builder: (sheetContext) {
      final theme = Theme.of(sheetContext);
      final status = ServiceStatus.of(service);
      final color = serviceStateColor(sheetContext, status.state);
      final group = asset?.group ?? AssetGroup.other;

      Widget row(IconData icon, String label, Widget value) => Padding(
        padding: const EdgeInsets.symmetric(vertical: 7),
        child: Row(
          children: [
            Icon(icon, size: 18, color: theme.textTheme.bodySmall?.color),
            const SizedBox(width: 10),
            SizedBox(
              width: 96,
              child: Text(label, style: theme.textTheme.bodySmall),
            ),
            Expanded(child: value),
          ],
        ),
      );
      TextStyle? valueStyle = theme.textTheme.bodyMedium?.copyWith(
        fontWeight: FontWeight.w600,
      );

      return SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(20, 8, 20, 16),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Center(
              child: Container(
                width: 40,
                height: 4,
                margin: const EdgeInsets.only(bottom: 16),
                decoration: BoxDecoration(
                  color: theme.dividerColor,
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
            ),
            Row(
              children: [
                AssetBadge(group: group, size: 50),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        service.serviceType,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: theme.textTheme.titleMedium?.copyWith(
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                      if (asset != null)
                        Text(asset.name, style: theme.textTheme.bodySmall),
                    ],
                  ),
                ),
                StatusPill(status: status),
              ],
            ),
            const SizedBox(height: 14),
            if (status.progress != null) ...[
              ClipRRect(
                borderRadius: BorderRadius.circular(4),
                child: LinearProgressIndicator(
                  value: status.progress,
                  minHeight: 6,
                  backgroundColor: color.withValues(alpha: 0.14),
                  valueColor: AlwaysStoppedAnimation(color),
                ),
              ),
              const SizedBox(height: 10),
            ],
            row(
              Icons.history_rounded,
              'Last done',
              Text(
                formatServiceDate(service.lastServiceDate),
                style: valueStyle,
              ),
            ),
            if (service.nextDueDate != null)
              row(
                Icons.event_rounded,
                'Next due',
                Text(
                  formatServiceDate(service.nextDueDate!),
                  style: valueStyle?.copyWith(color: color),
                ),
              ),
            row(
              Icons.repeat_rounded,
              'Repeats',
              Text(
                service.intervalDays > 0
                    ? serviceIntervalLabel(service.intervalDays)
                    : 'One-time',
                style: valueStyle,
              ),
            ),
            if (service.cost != null)
              row(
                Icons.payments_outlined,
                'Cost',
                Align(
                  alignment: Alignment.centerLeft,
                  child: MoneyText(
                    service.currency ?? CurrencyService.instance.code,
                    service.cost!,
                    style: valueStyle,
                  ),
                ),
              ),
            if (account != null)
              row(
                Icons.account_balance_wallet_outlined,
                'Paid from',
                Text(account.name, style: valueStyle),
              ),
            if (service.notes != null && service.notes!.isNotEmpty)
              row(
                Icons.notes_rounded,
                'Notes',
                Text(service.notes!, style: valueStyle),
              ),
            const SizedBox(height: 14),
            FilledButton.icon(
              style: FilledButton.styleFrom(
                backgroundColor: serviceStateColor(
                  sheetContext,
                  ServiceState.ok,
                ),
                minimumSize: const Size.fromHeight(48),
              ),
              onPressed: () {
                Navigator.pop(sheetContext);
                markServiceDone(context, ref, service, asset?.name ?? '');
              },
              icon: const Icon(Icons.check_circle_rounded),
              label: const Text('Mark done today'),
            ),
            const SizedBox(height: 8),
            Row(
              children: [
                Expanded(
                  child: OutlinedButton.icon(
                    onPressed: () {
                      Navigator.pop(sheetContext);
                      openEditService(context, ref, service);
                    },
                    icon: const Icon(Icons.edit_outlined),
                    label: const Text('Edit'),
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: OutlinedButton.icon(
                    style: OutlinedButton.styleFrom(
                      foregroundColor: theme.colorScheme.error,
                    ),
                    onPressed: () {
                      Navigator.pop(sheetContext);
                      confirmDeleteService(context, ref, service);
                    },
                    icon: const Icon(Icons.delete_outline_rounded),
                    label: const Text('Delete'),
                  ),
                ),
              ],
            ),
          ],
        ),
      );
    },
  );
}

/// Small coloured pill: "Overdue by 3 days", "In 5 days", "One-time".
class StatusPill extends StatelessWidget {
  final ServiceStatus status;
  final bool compact;

  const StatusPill({super.key, required this.status, this.compact = false});

  @override
  Widget build(BuildContext context) {
    final color = serviceStateColor(context, status.state);
    final d = status.daysLeft;
    final text = compact && d != null
        ? (d < 0
              ? '${-d}d late'
              : d == 0
              ? 'Today'
              : '${d}d')
        : status.label;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 4),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.14),
        borderRadius: BorderRadius.circular(99),
      ),
      child: Text(
        text,
        maxLines: 1,
        style: TextStyle(
          color: color,
          fontSize: 11,
          fontWeight: FontWeight.w800,
        ),
      ),
    );
  }
}
