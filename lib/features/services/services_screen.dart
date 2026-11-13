import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lifeflow/data/models/category.dart';
import 'package:lifeflow/data/models/currency_model.dart';
import 'package:lifeflow/data/repositories/service_repository.dart';
import 'package:lifeflow/features/services/add_edit_asset_screen.dart';
import 'package:lifeflow/services/currency_service.dart';
import 'services_controller.dart';
// import 'add_edit_asset_screen.dart';
import 'add_edit_service_screen.dart';
import '../../data/models/asset.dart';
import '../../data/models/account.dart';
import '../../data/models/service_record.dart';
import '../../data/repositories/account_repository.dart';
import '../../core/widgets/floating_nav_bar.dart';
import '../../core/widgets/icon_picker.dart';
import '../dashboard/dashboard_conroller.dart';
import '../../services/automation/service_to_money_automation.dart';
import '../../data/repositories/category_repository.dart';
import 'package:lifeflow/app/theme/lifeflow_theme.dart';
import '../../core/config/premium_config.dart';
import '../../providers/premium_status_provider.dart';

enum _DateRange { all, today, week, month, lastMonth, custom }

class ServicesScreen extends ConsumerStatefulWidget {
  const ServicesScreen({super.key});

  @override
  ConsumerState<ServicesScreen> createState() => _ServicesScreenState();
}

class _ServicesScreenState extends ConsumerState<ServicesScreen> {
  final _searchController = TextEditingController();
  bool _searchActive = false;
  _DateRange _dateFilter = _DateRange.all;
  DateTimeRange? _customDateRange;
  final _accountRepo = AccountRepository();
  Map<int, Account> _accountCache = {};

  @override
  void initState() {
    super.initState();
    _loadAccounts();
    // Load data on init
    Future.microtask(() {
      ref.read(servicesProvider.notifier).loadData();
    });
  }

  Future<void> _loadAccounts() async {
    try {
      final accounts = await _accountRepo.getAll();
      if (mounted) setState(() => _accountCache = {for (var a in accounts) a.id: a});
    } catch (_) {
      // DB not yet available (e.g., test environment) — continue without the cache
    }
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(servicesProvider);
    final colors = LifeFlowScreenTheme.services(context);

    return Scaffold(
      resizeToAvoidBottomInset: false,
      backgroundColor: colors.body,
      appBar: AppBar(
        backgroundColor: colors.header,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        scrolledUnderElevation: 0,
        title: const Text('Services & Assets'),
        actions: [
          IconButton(
            icon: const Icon(Icons.add),
            tooltip: 'Add Asset',
            onPressed: () async {
              final premiumStatus =
                  ref.read(premiumStatusProvider).valueOrNull;
              if (premiumStatus != null &&
                  !premiumStatus.hasFullAccess &&
                  state.assets.length >= PremiumConfig.freeAssetLimit) {
                Navigator.pushNamed(context, '/upgrade');
                return;
              }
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
          IconButton(
            icon: Icon(
              Icons.date_range,
              color: _dateFilter != _DateRange.all
                  ? Theme.of(context).colorScheme.primary
                  : null,
            ),
            tooltip: 'Filter by date',
            onPressed: () => _showDateFilterSheet(context),
          ),
          IconButton(
            icon: Icon(_searchActive ? Icons.search_off : Icons.search),
            tooltip: 'Search assets',
            onPressed: () => setState(() {
              _searchActive = !_searchActive;
              if (!_searchActive) _searchController.clear();
            }),
          ),
        ],
      ),

      body: state.isLoading
          ? const Center(child: CircularProgressIndicator())
          : state.assets.isEmpty
          ? _buildEmptyState()
          : Column(
              children: [
                _buildSearchBar(),
                if (_dateFilter != _DateRange.all) _buildDateFilterChip(),
                Expanded(
                  child: RefreshIndicator(
                    onRefresh: () =>
                        ref.read(servicesProvider.notifier).loadData(),
                    child: ListView(
                      padding: EdgeInsets.fromLTRB(
                        16,
                        16,
                        16,
                        16 + navListBottomSpace(context),
                      ),
                      children: [
                        // Upcoming services summary
                        if (!_searchActive &&
                            (state.upcomingServices.isNotEmpty ||
                                state.overdueServices.isNotEmpty))
                          _buildServicesSummary(state),

                        const SizedBox(height: 16),

                        // Assets grouped by type (filtered by search)
                        ...AssetGroup.values.map((group) {
                          final query = _searchController.text
                              .toLowerCase()
                              .trim();
                          final groupAssets = (state.assetsByGroup[group] ?? [])
                              .where((a) {
                                final services = state.servicesForAsset(a.id);
                                if (query.isNotEmpty) {
                                  final nameMatch = a.name
                                      .toLowerCase()
                                      .contains(query);
                                  final serviceMatch = services.any(
                                    (s) =>
                                        s.serviceType.toLowerCase().contains(
                                          query,
                                        ) ||
                                        (s.notes?.toLowerCase().contains(
                                              query,
                                            ) ??
                                            false),
                                  );
                                  if (!nameMatch && !serviceMatch) return false;
                                }
                                if (_dateFilter != _DateRange.all) {
                                  return services.any(
                                    (s) => _inDateRange(s.nextDueDate),
                                  );
                                }
                                return true;
                              })
                              .toList();
                          if (groupAssets.isEmpty) {
                            return const SizedBox.shrink();
                          }

                          return Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Padding(
                                padding: const EdgeInsets.symmetric(
                                  vertical: 8,
                                ),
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
                ),
              ],
            ),
    );
  }

  Widget _buildSearchBar() {
    return AnimatedSize(
      duration: const Duration(milliseconds: 220),
      curve: Curves.easeInOut,
      alignment: Alignment.topCenter,
      child: _searchActive
          ? Padding(
              padding: const EdgeInsets.fromLTRB(8, 6, 8, 4),
              child: TextField(
                controller: _searchController,
                autofocus: true,
                onChanged: (_) => setState(() {}),
                decoration: InputDecoration(
                  hintText: 'Search assets…',
                  prefixIcon: const Icon(Icons.search, size: 20),
                  suffixIcon: _searchController.text.isNotEmpty
                      ? IconButton(
                          icon: const Icon(Icons.close, size: 18),
                          onPressed: () {
                            _searchController.clear();
                            setState(() {});
                          },
                        )
                      : null,
                  filled: true,
                  fillColor: Theme.of(
                    context,
                  ).colorScheme.surfaceContainerHighest,
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12),
                    borderSide: BorderSide.none,
                  ),
                  contentPadding: const EdgeInsets.symmetric(vertical: 0),
                ),
              ),
            )
          : const SizedBox.shrink(),
    );
  }

  DateTimeRange? get _activeDateRange {
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    switch (_dateFilter) {
      case _DateRange.all:
        return null;
      case _DateRange.today:
        return DateTimeRange(
          start: today,
          end: DateTime(today.year, today.month, today.day, 23, 59, 59),
        );
      case _DateRange.week:
        final weekStart = today.subtract(Duration(days: today.weekday - 1));
        return DateTimeRange(start: weekStart, end: now);
      case _DateRange.month:
        return DateTimeRange(start: DateTime(now.year, now.month, 1), end: now);
      case _DateRange.lastMonth:
        return DateTimeRange(
          start: DateTime(now.year, now.month - 1, 1),
          end: DateTime(now.year, now.month, 0, 23, 59, 59),
        );
      case _DateRange.custom:
        return _customDateRange;
    }
  }

  bool _inDateRange(DateTime? date) {
    final range = _activeDateRange;
    if (range == null) return true;
    if (date == null) return false;
    return !date.isBefore(range.start) && !date.isAfter(range.end);
  }

  String _fmtDate(DateTime d) => '${d.day}/${d.month}/${d.year}';

  String get _dateFilterLabel {
    switch (_dateFilter) {
      case _DateRange.all:
        return 'All Time';
      case _DateRange.today:
        return 'Today';
      case _DateRange.week:
        return 'This Week';
      case _DateRange.month:
        return 'This Month';
      case _DateRange.lastMonth:
        return 'Last Month';
      case _DateRange.custom:
        final r = _customDateRange;
        if (r == null) return 'Custom';
        return '${_fmtDate(r.start)} – ${_fmtDate(r.end)}';
    }
  }

  String _labelForDateRange(_DateRange r) {
    switch (r) {
      case _DateRange.all:
        return 'All Time';
      case _DateRange.today:
        return 'Today';
      case _DateRange.week:
        return 'This Week';
      case _DateRange.month:
        return 'This Month';
      case _DateRange.lastMonth:
        return 'Last Month';
      case _DateRange.custom:
        return 'Custom';
    }
  }

  void _showDateFilterSheet(BuildContext context) {
    showModalBottomSheet(
      context: context,
      builder: (ctx) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Filter by Date',
                style: Theme.of(context).textTheme.titleLarge,
              ),
              const SizedBox(height: 16),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: _DateRange.values
                    .where((r) => r != _DateRange.custom)
                    .map(
                      (r) => ChoiceChip(
                        label: Text(_labelForDateRange(r)),
                        selected: _dateFilter == r,
                        onSelected: (_) {
                          setState(() => _dateFilter = r);
                          Navigator.pop(ctx);
                        },
                      ),
                    )
                    .toList(),
              ),
              const SizedBox(height: 8),
              SizedBox(
                width: double.infinity,
                child: OutlinedButton.icon(
                  icon: const Icon(Icons.calendar_today, size: 18),
                  label: const Text('Custom Range…'),
                  onPressed: () async {
                    Navigator.pop(ctx);
                    final range = await showDateRangePicker(
                      context: context,
                      firstDate: DateTime(2020),
                      lastDate: DateTime(2030),
                      initialDateRange: _customDateRange,
                    );
                    if (range != null) {
                      setState(() {
                        _customDateRange = range;
                        _dateFilter = _DateRange.custom;
                      });
                    }
                  },
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildDateFilterChip() {
    return Container(
      color: Theme.of(
        context,
      ).colorScheme.primaryContainer.withValues(alpha: 0.4),
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
      child: Row(
        children: [
          Icon(
            Icons.date_range,
            size: 16,
            color: Theme.of(context).colorScheme.primary,
          ),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              _dateFilterLabel,
              style: Theme.of(context).textTheme.bodySmall?.copyWith(
                color: Theme.of(context).colorScheme.primary,
              ),
            ),
          ),
          TextButton(
            onPressed: () => setState(() {
              _dateFilter = _DateRange.all;
              _customDateRange = null;
            }),
            style: TextButton.styleFrom(
              padding: const EdgeInsets.symmetric(horizontal: 8),
              minimumSize: Size.zero,
              tapTargetSize: MaterialTapTargetSize.shrinkWrap,
            ),
            child: const Text('Clear', style: TextStyle(fontSize: 12)),
          ),
        ],
      ),
    );
  }

  Widget _buildEmptyState() {
    final colors = LifeFlowScreenTheme.services(context);

    return Center(
      child: Container(
        margin: const EdgeInsets.all(24),
        padding: const EdgeInsets.all(24),
        decoration: BoxDecoration(
          color: colors.card,
          borderRadius: BorderRadius.circular(LifeFlowTheme.radius),
          border: Border.all(color: Theme.of(context).dividerColor, width: 1),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(
                alpha: Theme.of(context).brightness == Brightness.dark
                    ? 0.10
                    : 0.03,
              ),
              blurRadius: 14,
              offset: const Offset(0, 6),
            ),
          ],
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              Icons.build_circle,
              size: 56,
              color: Theme.of(context).textTheme.bodySmall?.color,
            ),
            const SizedBox(height: 16),
            Text(
              'No assets yet',
              style: Theme.of(context).textTheme.titleMedium,
            ),
            const SizedBox(height: 8),
            Text(
              'Add your first asset to start tracking services',
              style: Theme.of(context).textTheme.bodyMedium,
              textAlign: TextAlign.center,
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
      ),
    );
  }

  Widget _buildServicesSummary(ServicesState state) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final overdueColor = Theme.of(context).colorScheme.error;
    final upcomingColor = isDark
        ? LifeFlowPalette.darkPrimary
        : LifeFlowPalette.lightPrimary;

    return Container(
      decoration: BoxDecoration(
        color: LifeFlowScreenTheme.services(context).card,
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
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Service Overview',
              style: Theme.of(context).textTheme.titleMedium,
            ),
            const SizedBox(height: 12),
            Row(
              children: [
                Expanded(
                  child: _SummaryItem(
                    icon: Icons.warning,
                    label: 'Overdue',
                    count: state.overdueServices.length,
                    color: overdueColor,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: _SummaryItem(
                    icon: Icons.access_time,
                    label: 'Upcoming',
                    count: state.upcomingServices.length,
                    color: upcomingColor,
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

    final hasOverdue = services.any(
      (s) => s.nextDueDate != null && s.nextDueDate!.isBefore(DateTime.now()),
    );

    final accentColor = hasOverdue
        ? Theme.of(context).colorScheme.error
        : (Theme.of(context).brightness == Brightness.dark
              ? LifeFlowPalette.darkPrimary
              : LifeFlowPalette.lightPrimary);

    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      decoration: BoxDecoration(
        color: LifeFlowScreenTheme.services(context).card,
        borderRadius: BorderRadius.circular(LifeFlowTheme.radius),
        border: Border.all(color: Theme.of(context).dividerColor, width: 1),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(
              alpha: Theme.of(context).brightness == Brightness.dark
                  ? 0.10
                  : 0.03,
            ),
            blurRadius: 14,
            offset: const Offset(0, 6),
          ),
        ],
      ),
      child: InkWell(
        onTap: () => _showAssetDetails(asset, services),
        borderRadius: BorderRadius.circular(LifeFlowTheme.radius),
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Container(
                    width: 46,
                    height: 46,
                    decoration: BoxDecoration(
                      color: accentColor.withValues(alpha: 0.14),
                      borderRadius: BorderRadius.circular(14),
                    ),
                    child: Icon(_getAssetIcon(asset.group), color: accentColor),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          asset.name,
                          style: Theme.of(context).textTheme.labelLarge,
                        ),
                        const SizedBox(height: 2),
                        Text(
                          '${services.length} service ${services.length == 1 ? 'record' : 'records'}',
                          style: Theme.of(context).textTheme.bodySmall,
                        ),
                      ],
                    ),
                  ),
                  if (hasOverdue)
                    Icon(Icons.warning, color: accentColor, size: 20),
                  const SizedBox(width: 8),
                  IconButton(
                    icon: Icon(
                      Icons.add_circle_outline,
                      color: Theme.of(context).colorScheme.primary,
                    ),
                    tooltip: 'Add Service',
                    onPressed: () => _navigateToAddService(asset),
                  ),
                ],
              ),
              if (services.isNotEmpty) ...[
                const SizedBox(height: 12),
                Divider(color: Theme.of(context).dividerColor, height: 1),
                const SizedBox(height: 8),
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

  Widget _buildAccountChip(ServiceRecord service) {
    final account = service.accountId != null ? _accountCache[service.accountId] : null;
    if (account == null) return const SizedBox.shrink();
    final color = Color(account.color).withValues(alpha: 0.85);
    return Padding(
      padding: const EdgeInsets.only(top: 3),
      child: Row(
        children: [
          Icon(IconPicker.getIcon(account.iconKey), size: 10, color: color),
          const SizedBox(width: 3),
          Text(
            account.name,
            style: Theme.of(context).textTheme.bodySmall?.copyWith(
              fontSize: 10,
              color: color,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildServiceListItem(ServiceRecord service) {
    final isOneTime = service.nextDueDate == null;

    if (isOneTime) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(
                Icons.check_circle_outline,
                size: 16,
                color: Theme.of(context).textTheme.bodySmall?.color,
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  service.serviceType,
                  style: Theme.of(context).textTheme.bodyMedium,
                ),
              ),
              Text('One-time', style: Theme.of(context).textTheme.bodySmall),
            ],
          ),
          _buildAccountChip(service),
        ],
      );
    }

    final isOverdue = service.nextDueDate!.isBefore(DateTime.now());
    final daysUntilDue = service.nextDueDate!.difference(DateTime.now()).inDays;

    final overdueColor = Theme.of(context).colorScheme.error;
    final warningColor = Theme.of(context).brightness == Brightness.dark
        ? LifeFlowPalette.darkWarning
        : LifeFlowPalette.lightWarning;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Icon(
              Icons.build,
              size: 16,
              color: isOverdue
                  ? overdueColor
                  : Theme.of(context).textTheme.bodySmall?.color,
            ),
            const SizedBox(width: 8),
            Expanded(
              child: Text(
                service.serviceType,
                style: Theme.of(context).textTheme.bodyMedium,
              ),
            ),
            Text(
              isOverdue
                  ? 'Overdue'
                  : daysUntilDue == 0
                  ? 'Today'
                  : '$daysUntilDue days',
              style: Theme.of(context).textTheme.bodySmall?.copyWith(
                color: isOverdue
                    ? overdueColor
                    : daysUntilDue <= 7
                    ? warningColor
                    : Theme.of(context).textTheme.bodySmall?.color,
                fontWeight: daysUntilDue <= 7 || isOverdue
                    ? FontWeight.w700
                    : FontWeight.w400,
              ),
            ),
          ],
        ),
        _buildAccountChip(service),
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
                          style: Theme.of(context).textTheme.titleLarge
                              ?.copyWith(fontWeight: FontWeight.w700),
                        ),
                        Text(
                          _getGroupName(asset.group),
                          style: Theme.of(context).textTheme.bodyMedium,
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
                    icon: Icon(
                      Icons.delete,
                      color: Theme.of(context).colorScheme.error,
                    ),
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
    final isOneTime = service.nextDueDate == null;
    final isOverdue =
        !isOneTime && service.nextDueDate!.isBefore(DateTime.now());

    final accentColor = isOneTime
        ? (Theme.of(context).brightness == Brightness.dark
              ? LifeFlowPalette.darkPurple
              : LifeFlowPalette.lightPurple)
        : isOverdue
        ? Theme.of(context).colorScheme.error
        : Theme.of(context).brightness == Brightness.dark
        ? LifeFlowPalette.darkPrimary
        : LifeFlowPalette.lightPrimary;

    return Container(
      margin: const EdgeInsets.only(bottom: 8),
      decoration: BoxDecoration(
        color: LifeFlowScreenTheme.services(context).card,
        borderRadius: BorderRadius.circular(LifeFlowTheme.radius),
        border: Border.all(color: Theme.of(context).dividerColor, width: 1),
      ),
      child: InkWell(
        onTap: () => _showServiceDetails(service),
        borderRadius: BorderRadius.circular(LifeFlowTheme.radius),
        child: Padding(
          padding: const EdgeInsets.all(14),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Expanded(
                    child: Text(
                      service.serviceType,
                      style: Theme.of(context).textTheme.labelLarge,
                    ),
                  ),
                  if (service.cost != null) ...[
                    Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        _buildCurrencySymbol(
                          service.currency ?? CurrencyService.instance.code,
                        ),
                        const SizedBox(width: 4),
                        Text(
                          Currencies.fromCode(
                            service.currency ?? CurrencyService.instance.code,
                          ).format(service.cost!, showSymbol: false),
                          style: Theme.of(context).textTheme.labelLarge
                              ?.copyWith(fontWeight: FontWeight.w700),
                        ),
                      ],
                    ),
                    if (service.currency != null &&
                        service.currency != CurrencyService.instance.code)
                      Text(
                        service.currency!,
                        style: TextStyle(
                          fontSize: 10,
                          color: Theme.of(context).textTheme.bodySmall?.color,
                        ),
                      ),
                  ],
                ],
              ),
              const SizedBox(height: 8),
              if (isOneTime) ...[
                Row(
                  children: [
                    Icon(
                      Icons.calendar_today,
                      size: 14,
                      color: Theme.of(context).textTheme.bodySmall?.color,
                    ),
                    const SizedBox(width: 4),
                    Text(
                      'Completed: ${_formatDate(service.lastServiceDate)}',
                      style: Theme.of(context).textTheme.bodySmall,
                    ),
                    const SizedBox(width: 16),
                    Icon(
                      Icons.check_circle_outline,
                      size: 14,
                      color: Theme.of(context).textTheme.bodySmall?.color,
                    ),
                    const SizedBox(width: 4),
                    Text(
                      'One-time service',
                      style: Theme.of(context).textTheme.bodySmall,
                    ),
                  ],
                ),
              ] else ...[
                Row(
                  children: [
                    Icon(
                      Icons.calendar_today,
                      size: 14,
                      color: Theme.of(context).textTheme.bodySmall?.color,
                    ),
                    const SizedBox(width: 4),
                    Text(
                      'Last: ${_formatDate(service.lastServiceDate)}',
                      style: Theme.of(context).textTheme.bodySmall,
                    ),
                    const SizedBox(width: 16),
                    Icon(Icons.event, size: 14, color: accentColor),
                    const SizedBox(width: 4),
                    Text(
                      'Next: ${_formatDate(service.nextDueDate!)}',
                      style: Theme.of(
                        context,
                      ).textTheme.bodySmall?.copyWith(color: accentColor),
                    ),
                  ],
                ),
              ],
              if (service.notes != null) ...[
                const SizedBox(height: 8),
                Text(
                  service.notes!,
                  style: Theme.of(context).textTheme.bodySmall,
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
          // '${service.cost != null ? 'Cost: AED ${service.cost!.toStringAsFixed(2)}' : 'No cost specified'}',
          '${service.cost != null ? 'Cost: ${Currencies.fromCode(service.currency ?? CurrencyService.instance.code).format(service.cost!)}' : 'No cost specified'}',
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
                value: Currencies.fromCode(
                  service.currency ?? CurrencyService.instance.code,
                ).format(service.cost!),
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
            child: Text(
              'Delete',
              style: TextStyle(color: Theme.of(context).colorScheme.error),
            ),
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
              style: FilledButton.styleFrom(
                backgroundColor: Theme.of(context).brightness == Brightness.dark
                    ? LifeFlowPalette.darkSuccess
                    : LifeFlowPalette.lightSuccess,
              ),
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
            child: Text(
              'Delete',
              style: TextStyle(color: Theme.of(context).colorScheme.error),
            ),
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
            child: Text(
              'Delete',
              style: TextStyle(color: Theme.of(context).colorScheme.error),
            ),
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

  Widget _buildCurrencySymbol(String currencyCode) {
    final currency = Currencies.fromCode(currencyCode);
    final isDark = Theme.of(context).brightness == Brightness.dark;

    final color = isDark
        ? LifeFlowPalette.darkPrimary
        : LifeFlowPalette.lightPrimary;

    if (currency.pngAsset != null) {
      return Image.asset(
        currency.pngAsset!,
        width: 14,
        height: 14,
        color: color,
        colorBlendMode: BlendMode.srcIn,
      );
    } else {
      return Text(
        currency.symbol,
        style: TextStyle(
          fontSize: 14,
          fontWeight: FontWeight.bold,
          color: color,
        ),
      );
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
          style: Theme.of(context).textTheme.bodyMedium?.copyWith(
            fontWeight: FontWeight.w700,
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
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 100,
            child: Text(label, style: Theme.of(context).textTheme.bodySmall),
          ),
          Expanded(
            child: Text(
              value,
              style: Theme.of(
                context,
              ).textTheme.bodyMedium?.copyWith(fontWeight: FontWeight.w600),
            ),
          ),
        ],
      ),
    );
  }
}
