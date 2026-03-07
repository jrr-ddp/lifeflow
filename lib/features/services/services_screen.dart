import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lifeflow/data/models/category.dart';
import 'package:lifeflow/data/repositories/service_repository.dart';
import 'package:lifeflow/features/services/add_edit_asset_screen.dart';
import 'services_controller.dart';
// import 'add_edit_asset_screen.dart';
import 'add_edit_service_screen.dart';
import '../../data/models/asset.dart';
import '../../data/models/service_record.dart';
import '../dashboard/dashboard_conroller.dart';
import '../../services/automation/service_to_money_automation.dart';
import '../../data/repositories/category_repository.dart';

class ServicesScreen extends ConsumerStatefulWidget {
  const ServicesScreen({super.key});

  @override
  ConsumerState<ServicesScreen> createState() => _ServicesScreenState();
}

class _ServicesScreenState extends ConsumerState<ServicesScreen> {
  @override
  void initState() {
    super.initState();
    // Load data on init
    Future.microtask(() {
      ref.read(servicesProvider.notifier).loadData();
    });
  }

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(servicesProvider);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Services & Assets'),
        actions: [
          IconButton(
            icon: const Icon(Icons.add),
            tooltip: 'Add Asset',
            onPressed: () async {
              final result = await Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (context) => const AddEditAssetScreen(),
                ),
              );
              if (result == true) {
                ref.read(servicesProvider.notifier).loadData();
              }
            },
          ),
        ],
      ),
      body: state.isLoading
          ? const Center(child: CircularProgressIndicator())
          : state.assets.isEmpty
          ? _buildEmptyState()
          : RefreshIndicator(
              onRefresh: () => ref.read(servicesProvider.notifier).loadData(),
              child: ListView(
                padding: const EdgeInsets.all(16),
                children: [
                  // Upcoming services summary
                  if (state.upcomingServices.isNotEmpty ||
                      state.overdueServices.isNotEmpty)
                    _buildServicesSummary(state),

                  const SizedBox(height: 16),

                  // Assets grouped by type
                  ...AssetGroup.values.map((group) {
                    final groupAssets = state.assetsByGroup[group] ?? [];
                    if (groupAssets.isEmpty) return const SizedBox.shrink();

                    return Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Padding(
                          padding: const EdgeInsets.symmetric(vertical: 8),
                          child: Text(
                            _getGroupName(group),
                            style: const TextStyle(
                              fontSize: 18,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ),
                        ...groupAssets.map(
                          (asset) => _buildAssetCard(asset, state),
                        ),
                        const SizedBox(height: 16),
                      ],
                    );
                  }),
                ],
              ),
            ),
    );
  }

  Widget _buildEmptyState() {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          const Icon(Icons.build_circle, size: 64, color: Colors.grey),
          const SizedBox(height: 16),
          const Text(
            'No assets yet',
            style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 8),
          const Text(
            'Add your first asset to start tracking services',
            style: TextStyle(color: Colors.grey),
          ),
          const SizedBox(height: 24),
          FilledButton.icon(
            onPressed: () async {
              final result = await Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (context) => const AddEditAssetScreen(),
                ),
              );
              if (result == true) {
                ref.read(servicesProvider.notifier).loadData();
              }
            },
            icon: const Icon(Icons.add),
            label: const Text('Add Asset'),
          ),
        ],
      ),
    );
  }

  Widget _buildServicesSummary(ServicesState state) {
    return Card(
      color: state.overdueServices.isNotEmpty
          ? Colors.red.withOpacity(0.1)
          : Colors.blue.withOpacity(0.05),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Service Overview',
              style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 12),
            Row(
              children: [
                Expanded(
                  child: _SummaryItem(
                    icon: Icons.warning,
                    label: 'Overdue',
                    count: state.overdueServices.length,
                    color: Colors.red,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: _SummaryItem(
                    icon: Icons.access_time,
                    label: 'Upcoming',
                    count: state.upcomingServices.length,
                    color: Colors.blue,
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildAssetCard(Asset asset, ServicesState state) {
    final services = state.servicesForAsset(asset.id);

    //  Check for overdue services (only for recurring services)
    final hasOverdue = services.any(
      (s) => s.nextDueDate != null && s.nextDueDate!.isBefore(DateTime.now()),
    );

    return Card(
      margin: const EdgeInsets.only(bottom: 8),
      child: InkWell(
        onTap: () => _showAssetDetails(asset, services),
        borderRadius: BorderRadius.circular(12),
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  CircleAvatar(
                    backgroundColor: hasOverdue
                        ? Colors.red.withOpacity(0.2)
                        : Colors.blue.withOpacity(0.2),
                    child: Icon(
                      _getAssetIcon(asset.group),
                      color: hasOverdue ? Colors.red : Colors.blue,
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          asset.name,
                          style: const TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        Text(
                          '${services.length} service ${services.length == 1 ? 'record' : 'records'}',
                          style: const TextStyle(
                            fontSize: 12,
                            color: Colors.grey,
                          ),
                        ),
                      ],
                    ),
                  ),
                  if (hasOverdue)
                    const Icon(Icons.warning, color: Colors.red, size: 20),
                  const SizedBox(width: 8),
                  IconButton(
                    icon: const Icon(Icons.add_circle_outline),
                    tooltip: 'Add Service',
                    onPressed: () => _navigateToAddService(asset),
                  ),
                ],
              ),
              if (services.isNotEmpty) ...[
                const Divider(height: 24),
                ...services
                    .take(2)
                    .map(
                      (service) => Padding(
                        padding: const EdgeInsets.only(top: 8),
                        child: _buildServiceListItem(service),
                      ),
                    ),
                if (services.length > 2)
                  Padding(
                    padding: const EdgeInsets.only(top: 8),
                    child: TextButton(
                      onPressed: () => _showAssetDetails(asset, services),
                      child: Text('View all ${services.length} services'),
                    ),
                  ),
              ],
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildServiceListItem(ServiceRecord service) {
    //  Handle one-time services (nextDueDate is null)
    if (service.nextDueDate == null) {
      return Row(
        children: [
          const Icon(Icons.check_circle_outline, size: 16, color: Colors.grey),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              service.serviceType,
              style: const TextStyle(fontSize: 14),
            ),
          ),
          const Text(
            'One-time',
            style: TextStyle(fontSize: 12, color: Colors.grey),
          ),
        ],
      );
    }

    // Recurring service
    final isOverdue = service.nextDueDate!.isBefore(DateTime.now());
    final daysUntilDue = service.nextDueDate!.difference(DateTime.now()).inDays;

    return Row(
      children: [
        Icon(
          Icons.build,
          size: 16,
          color: isOverdue ? Colors.red : Colors.grey,
        ),
        const SizedBox(width: 8),
        Expanded(
          child: Text(
            service.serviceType,
            style: const TextStyle(fontSize: 14),
          ),
        ),
        Text(
          isOverdue
              ? 'Overdue'
              : daysUntilDue == 0
              ? 'Today'
              : '$daysUntilDue days',
          style: TextStyle(
            fontSize: 12,
            color: isOverdue
                ? Colors.red
                : daysUntilDue <= 7
                ? Colors.orange
                : Colors.grey,
          ),
        ),
      ],
    );
  }

  void _showAssetDetails(Asset asset, List<ServiceRecord> services) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      builder: (context) => DraggableScrollableSheet(
        initialChildSize: 0.7,
        minChildSize: 0.5,
        maxChildSize: 0.95,
        expand: false,
        builder: (context, scrollController) => Column(
          children: [
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: Theme.of(context).colorScheme.surface,
                border: Border(
                  bottom: BorderSide(color: Theme.of(context).dividerColor),
                ),
              ),
              child: Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          asset.name,
                          style: const TextStyle(
                            fontSize: 20,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        Text(
                          _getGroupName(asset.group),
                          style: const TextStyle(
                            fontSize: 14,
                            color: Colors.grey,
                          ),
                        ),
                      ],
                    ),
                  ),
                  IconButton(
                    icon: const Icon(Icons.edit),
                    onPressed: () async {
                      Navigator.pop(context);
                      final result = await Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (context) =>
                              AddEditAssetScreen(asset: asset),
                        ),
                      );
                      if (result == true) {
                        ref.read(servicesProvider.notifier).loadData();
                      }
                    },
                  ),
                  IconButton(
                    icon: const Icon(Icons.delete),
                    onPressed: () {
                      Navigator.pop(context);
                      _showDeleteAssetDialog(asset);
                    },
                  ),
                ],
              ),
            ),
            Expanded(
              child: services.isEmpty
                  ? Center(
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          const Icon(Icons.build, size: 48, color: Colors.grey),
                          const SizedBox(height: 16),
                          const Text('No service records yet'),
                          const SizedBox(height: 16),
                          FilledButton.icon(
                            onPressed: () {
                              Navigator.pop(context);
                              _navigateToAddService(asset);
                            },
                            icon: const Icon(Icons.add),
                            label: const Text('Add Service'),
                          ),
                        ],
                      ),
                    )
                  : ListView.builder(
                      controller: scrollController,
                      padding: const EdgeInsets.all(16),
                      itemCount: services.length + 1,
                      itemBuilder: (context, index) {
                        if (index == services.length) {
                          return Padding(
                            padding: const EdgeInsets.symmetric(vertical: 16),
                            child: OutlinedButton.icon(
                              onPressed: () {
                                Navigator.pop(context);
                                _navigateToAddService(asset);
                              },
                              icon: const Icon(Icons.add),
                              label: const Text('Add Service Record'),
                            ),
                          );
                        }
                        return _buildServiceCard(services[index]);
                      },
                    ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildServiceCard(ServiceRecord service) {
    //  Handle one-time services
    final isOneTime = service.nextDueDate == null;
    final isOverdue =
        !isOneTime && service.nextDueDate!.isBefore(DateTime.now());

    return Card(
      margin: const EdgeInsets.only(bottom: 8),
      color: isOverdue ? Colors.red.withOpacity(0.05) : null,
      child: InkWell(
        onTap: () => _showServiceDetails(service),
        borderRadius: BorderRadius.circular(12),
        child: Padding(
          padding: const EdgeInsets.all(12),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Expanded(
                    child: Text(
                      service.serviceType,
                      style: const TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
                  if (service.cost != null)
                    Text(
                      'AED ${service.cost!.toStringAsFixed(2)}',
                      style: const TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                ],
              ),
              const SizedBox(height: 8),

              //  Show different UI for one-time vs recurring
              if (isOneTime) ...[
                Row(
                  children: [
                    const Icon(
                      Icons.calendar_today,
                      size: 14,
                      color: Colors.grey,
                    ),
                    const SizedBox(width: 4),
                    Text(
                      'Completed: ${_formatDate(service.lastServiceDate)}',
                      style: const TextStyle(fontSize: 12, color: Colors.grey),
                    ),
                    const SizedBox(width: 16),
                    const Icon(
                      Icons.check_circle_outline,
                      size: 14,
                      color: Colors.grey,
                    ),
                    const SizedBox(width: 4),
                    const Text(
                      'One-time service',
                      style: TextStyle(fontSize: 12, color: Colors.grey),
                    ),
                  ],
                ),
              ] else ...[
                Row(
                  children: [
                    const Icon(
                      Icons.calendar_today,
                      size: 14,
                      color: Colors.grey,
                    ),
                    const SizedBox(width: 4),
                    Text(
                      'Last: ${_formatDate(service.lastServiceDate)}',
                      style: const TextStyle(fontSize: 12, color: Colors.grey),
                    ),
                    const SizedBox(width: 16),
                    Icon(
                      Icons.event,
                      size: 14,
                      color: isOverdue ? Colors.red : Colors.blue,
                    ),
                    const SizedBox(width: 4),
                    Text(
                      'Next: ${_formatDate(service.nextDueDate!)}',
                      style: TextStyle(
                        fontSize: 12,
                        color: isOverdue ? Colors.red : Colors.blue,
                      ),
                    ),
                  ],
                ),
              ],

              if (service.notes != null) ...[
                const SizedBox(height: 8),
                Text(
                  service.notes!,
                  style: const TextStyle(fontSize: 12, color: Colors.grey),
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }

  void _showMarkServiceCompleteDialog(
    ServiceRecord service,
    String assetName,
  ) async {
    // First show confirmation
    final shouldMarkComplete = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Mark Service Complete'),
        content: Text(
          'Mark "${service.serviceType}" as completed?\n\n'
          '${service.cost != null ? 'Cost: AED ${service.cost!.toStringAsFixed(2)}' : 'No cost specified'}',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Mark Complete'),
          ),
        ],
      ),
    );

    if (shouldMarkComplete != true) return;

    // Update service (mark as completed by updating last service date)
    service.lastServiceDate = DateTime.now();

    // If recurring, calculate next due date
    if (service.nextDueDate != null && service.intervalDays > 0) {
      service.nextDueDate = DateTime.now().add(
        Duration(days: service.intervalDays),
      );
    }

    // Save updated service
    await ref.read(servicesProvider.notifier).updateService(service);
    await ref.read(dashboardProvider.notifier).loadDashboard();

    if (!mounted) return;

    // 🎯 NEW: Show automation dialog (only if service has cost)
    if (service.cost != null && service.cost! > 0) {
      final shouldCreateExpense = await ServiceToMoneyAutomation.instance
          .showCreateExpenseDialog(
            context: context,
            service: service,
            assetName: assetName,
          );

      if (shouldCreateExpense && mounted) {
        // Get category ID for services
        final categoryRepo = CategoryRepository();
        final categories = await categoryRepo.getAll();

        // Find "Service" or "Maintenance" category
        final category = categories.firstWhere(
          (c) =>
              c.name.toLowerCase().contains('service') ||
              c.name.toLowerCase().contains('maintenance'),
          orElse: () =>
              categories.firstWhere((c) => c.type == CategoryType.money),
        );

        // Create expense transaction
        await ServiceToMoneyAutomation.instance.createExpenseFromService(
          context: context,
          service: service,
          assetName: assetName,
          categoryId: category.id,
        );

        // Reload dashboard
        if (mounted) {
          await ref.read(dashboardProvider.notifier).loadDashboard();
        }
      }
    }
  }

  void _showServiceDetails(ServiceRecord service) {
    //  Check if one-time service
    final isOneTime = service.nextDueDate == null;

    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(service.serviceType),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _DetailRow(
              label: 'Last Service',
              value: _formatDate(service.lastServiceDate),
            ),

            //  Only show next due for recurring services
            if (!isOneTime)
              _DetailRow(
                label: 'Next Due',
                value: _formatDate(service.nextDueDate!),
              ),

            _DetailRow(
              label: 'Type',
              value: isOneTime
                  ? 'One-time service'
                  : 'Recurring (${service.intervalDays} days)',
            ),

            if (service.cost != null)
              _DetailRow(
                label: 'Cost',
                value: 'AED ${service.cost!.toStringAsFixed(2)}',
              ),
            if (service.notes != null)
              _DetailRow(label: 'Notes', value: service.notes!),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () {
              Navigator.pop(context);
              _showDeleteServiceDialog(service);
            },
            child: const Text('Delete', style: TextStyle(color: Colors.red)),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Close'),
          ),
          FilledButton(
            onPressed: () async {
              Navigator.pop(context);
              final result = await Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (context) => AddEditServiceScreen(service: service),
                ),
              );
              if (result == true) {
                ref.read(servicesProvider.notifier).loadData();
                ref.read(dashboardProvider.notifier).loadDashboard();
              }
            },
            child: const Text('Edit'),
          ),
          SizedBox(
            width: double.infinity,
            child: FilledButton.icon(
              onPressed: () async {
                Navigator.pop(context);

                // Get asset name
                final assets = await AssetRepository().getAll();
                final asset = assets.firstWhere(
                  (a) => a.id == service.assetId,
                  orElse: () => assets.first,
                );

                _showMarkServiceCompleteDialog(service, asset.name);
              },
              icon: const Icon(Icons.check_circle),
              label: const Text('Mark as Complete'),
              style: FilledButton.styleFrom(backgroundColor: Colors.green),
            ),
          ),
        ],
      ),
    );
  }

  Future<void> _navigateToAddService(Asset asset) async {
    final result = await Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => AddEditServiceScreen(assetId: asset.id),
      ),
    );
    if (result == true) {
      ref.read(servicesProvider.notifier).loadData();
      ref.read(dashboardProvider.notifier).loadDashboard();
    }
  }

  void _showDeleteAssetDialog(Asset asset) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Delete Asset'),
        content: Text(
          'Are you sure you want to delete "${asset.name}"?\n\n'
          'This will also delete all associated service records.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () {
              ref.read(servicesProvider.notifier).deleteAsset(asset.id);
              ref.read(dashboardProvider.notifier).loadDashboard();
              Navigator.pop(context);
            },
            child: const Text('Delete', style: TextStyle(color: Colors.red)),
          ),
        ],
      ),
    );
  }

  void _showDeleteServiceDialog(ServiceRecord service) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Delete Service'),
        content: Text(
          'Delete this service record for "${service.serviceType}"?',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () {
              ref.read(servicesProvider.notifier).deleteService(service.id);
              ref.read(dashboardProvider.notifier).loadDashboard();
              Navigator.pop(context);
            },
            child: const Text('Delete', style: TextStyle(color: Colors.red)),
          ),
        ],
      ),
    );
  }

  String _formatDate(DateTime date) {
    return '${date.day}/${date.month}/${date.year}';
  }

  String _getGroupName(AssetGroup group) {
    switch (group) {
      case AssetGroup.home:
        return 'Home';
      case AssetGroup.office:
        return 'Office';
      case AssetGroup.vehicle:
        return 'Vehicle';
      case AssetGroup.other:
        return 'Other';
    }
  }

  IconData _getAssetIcon(AssetGroup group) {
    switch (group) {
      case AssetGroup.home:
        return Icons.home;
      case AssetGroup.office:
        return Icons.business;
      case AssetGroup.vehicle:
        return Icons.directions_car;
      case AssetGroup.other:
        return Icons.category;
    }
  }
}

class _SummaryItem extends StatelessWidget {
  final IconData icon;
  final String label;
  final int count;
  final Color color;

  const _SummaryItem({
    required this.icon,
    required this.label,
    required this.count,
    required this.color,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Icon(icon, color: color, size: 20),
        const SizedBox(width: 8),
        Text(
          '$count $label',
          style: TextStyle(
            fontSize: 14,
            fontWeight: FontWeight.w600,
            color: color,
          ),
        ),
      ],
    );
  }
}

class _DetailRow extends StatelessWidget {
  final String label;
  final String value;

  const _DetailRow({required this.label, required this.value});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 100,
            child: Text(
              label,
              style: const TextStyle(fontSize: 14, color: Colors.grey),
            ),
          ),
          Expanded(
            child: Text(
              value,
              style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w500),
            ),
          ),
        ],
      ),
    );
  }
}
