import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lifeflow/app/theme/lifeflow_theme.dart';

import '../../core/config/premium_config.dart';
import '../../core/widgets/floating_nav_bar.dart';
import '../../core/widgets/lifeflow_fab.dart';
import '../../core/widgets/motion.dart';
import '../../data/models/asset.dart';
import '../../data/models/service_record.dart';
import '../../providers/premium_status_provider.dart';
import '../accounts/widgets/account_card.dart';
import 'add_edit_asset_screen.dart';
import 'asset_detail_screen.dart';
import 'service_actions.dart';
import 'service_status.dart';
import 'services_controller.dart';
import 'package:lifeflow/core/widgets/module_header.dart';

enum _DateRange { all, today, week, month, lastMonth, custom }

/// Which assets the list shows, by how urgent their services are.
enum _StatusFilter { all, overdue, dueSoon, upToDate }

/// Services tab: what needs attention, then every asset by type.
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
  _StatusFilter _statusFilter = _StatusFilter.all;

  @override
  void initState() {
    super.initState();
    Future.microtask(() => ref.read(servicesProvider.notifier).loadData());
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  Future<void> _addAsset(ServicesState state) async {
    final premiumStatus = ref.read(premiumStatusProvider).valueOrNull;
    if (premiumStatus != null &&
        !premiumStatus.hasFullAccess &&
        state.assets.length >= PremiumConfig.freeAssetLimit) {
      Navigator.pushNamed(context, '/upgrade');
      return;
    }
    final result = await Navigator.push(
      context,
      MaterialPageRoute(builder: (context) => const AddEditAssetScreen()),
    );
    if (result == true) ref.read(servicesProvider.notifier).loadData();
  }

  void _openAsset(Asset asset) {
    HapticFeedback.selectionClick();
    Navigator.push(
      context,
      MaterialPageRoute(builder: (_) => AssetDetailScreen(assetId: asset.id)),
    );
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
        toolbarHeight: kModuleToolbarHeight,
        titleSpacing: 16,
        title: ModuleTitle(
          icon: Icons.build_rounded,
          color: Theme.of(context).brightness == Brightness.dark
              ? LifeFlowPalette.darkPurple
              : LifeFlowPalette.lightPurple,
          title: 'Services & Assets',
          subtitle: 'Upkeep for your things',
        ),
        actions: [
          HeaderAction(
            icon: _searchActive
                ? Icons.search_off_rounded
                : Icons.search_rounded,
            tooltip: 'Search assets',
            active: _searchActive,
            onPressed: () => setState(() {
              _searchActive = !_searchActive;
              if (!_searchActive) _searchController.clear();
            }),
          ),
          HeaderAction(
            icon: Icons.date_range_rounded,
            tooltip: 'Filter by date',
            active: _dateFilter != _DateRange.all,
            onPressed: () => _showDateFilterSheet(context),
          ),
          HeaderAction(
            icon: Icons.add_home_work_rounded,
            tooltip: 'Add Asset',
            onPressed: () => _addAsset(state),
          ),
          const SizedBox(width: 10),
        ],
      ),
      floatingActionButtonLocation: NavBarInset.fabLocation(context),
      floatingActionButton: state.assets.isEmpty
          ? null
          : LifeFlowFab(
              icon: Icons.add,
              label: 'Add Service',
              onPressed: () => openAddService(context, ref),
            ),
      body: state.isLoading && state.assets.isEmpty
          ? const Center(child: CircularProgressIndicator())
          : state.assets.isEmpty
          ? _buildEmptyState(state)
          : Column(
              children: [
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  child: _buildSearchBar(),
                ),
                if (_dateFilter != _DateRange.all)
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 16),
                    child: _buildDateFilterChip(),
                  ),
                Expanded(
                  child: RefreshIndicator(
                    onRefresh: () =>
                        ref.read(servicesProvider.notifier).loadData(),
                    child: _buildContent(context, state),
                  ),
                ),
              ],
            ),
    );
  }

  Widget _buildContent(BuildContext context, ServicesState state) {
    final theme = Theme.of(context);
    final query = _searchController.text.toLowerCase().trim();
    final assetsById = {for (final a in state.assets) a.id: a};

    bool assetVisible(Asset a) {
      final services = state.servicesForAsset(a.id);
      if (query.isNotEmpty) {
        final nameMatch = a.name.toLowerCase().contains(query);
        final serviceMatch = services.any(
          (s) =>
              s.serviceType.toLowerCase().contains(query) ||
              (s.notes?.toLowerCase().contains(query) ?? false),
        );
        if (!nameMatch && !serviceMatch) return false;
      }
      if (_dateFilter != _DateRange.all &&
          !services.any((s) => _inDateRange(s.nextDueDate))) {
        return false;
      }
      final worst = worstStatus(services)?.state;
      switch (_statusFilter) {
        case _StatusFilter.all:
          return true;
        case _StatusFilter.overdue:
          return worst == ServiceState.overdue;
        case _StatusFilter.dueSoon:
          return worst == ServiceState.dueSoon;
        case _StatusFilter.upToDate:
          return worst == ServiceState.ok ||
              worst == ServiceState.oneTime ||
              worst == null;
      }
    }

    // Overdue + due soon, most urgent first.
    final attention =
        state.services
            .where((s) {
              final st = ServiceStatus.of(s).state;
              return st == ServiceState.overdue || st == ServiceState.dueSoon;
            })
            .where((s) => assetsById.containsKey(s.assetId))
            .toList()
          ..sort(
            (a, b) =>
                ServiceStatus.compare(ServiceStatus.of(a), ServiceStatus.of(b)),
          );

    final showOverview = !_searchActive;
    final visibleByGroup = {
      for (final g in AssetGroup.values)
        g: (state.assetsByGroup[g] ?? []).where(assetVisible).toList(),
    };
    final anyVisible = visibleByGroup.values.any((l) => l.isNotEmpty);

    return ListView(
      padding: EdgeInsets.fromLTRB(16, 8, 16, 24 + navListBottomSpace(context)),
      children: [
        if (showOverview) ...[
          const SizedBox(height: 8),
          EntranceMotion(
            style: EntranceStyle.flip,
            child: _OverviewCard(state: state, attention: attention),
          ),
        ],
        if (showOverview && attention.isNotEmpty) ...[
          const SizedBox(height: 20),
          _SectionTitle(
            title: 'Needs attention',
            trailing: '${attention.length}',
          ),
          const SizedBox(height: 10),
          SizedBox(
            height: 156,
            child: ListView.separated(
              scrollDirection: Axis.horizontal,
              clipBehavior: Clip.none,
              itemCount: attention.length,
              separatorBuilder: (_, _) => const SizedBox(width: 10),
              itemBuilder: (context, i) {
                final s = attention[i];
                final asset = assetsById[s.assetId]!;
                return EntranceMotion(
                  index: i,
                  style: EntranceStyle.fromRight,
                  child: _AttentionCard(
                    service: s,
                    asset: asset,
                    onTap: () => showServiceSheet(context, ref, s, asset),
                    onDone: () => markServiceDone(context, ref, s, asset.name),
                  ),
                );
              },
            ),
          ),
        ],
        const SizedBox(height: 18),
        _buildStatusChips(),
        for (final group in AssetGroup.values)
          Builder(
            builder: (context) {
              final assets = visibleByGroup[group]!;
              if (assets.isEmpty) return const SizedBox.shrink();
              final style = AssetGroupStyle.of(group);
              return Padding(
                padding: const EdgeInsets.only(top: 16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Row(
                      children: [
                        Icon(style.icon, size: 18, color: style.color),
                        const SizedBox(width: 6),
                        Expanded(
                          child: Text(
                            style.label,
                            style: theme.textTheme.titleSmall?.copyWith(
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ),
                        Text(
                          '${assets.length}',
                          style: theme.textTheme.bodySmall,
                        ),
                      ],
                    ),
                    const SizedBox(height: 10),
                    for (var i = 0; i < assets.length; i++)
                      EntranceMotion(
                        index: i,
                        child: _AssetCard(
                          asset: assets[i],
                          services: state.servicesForAsset(assets[i].id),
                          onTap: () => _openAsset(assets[i]),
                          onAddService: () => openAddService(
                            context,
                            ref,
                            assetId: assets[i].id,
                          ),
                        ),
                      ),
                  ],
                ),
              );
            },
          ),
        if (!anyVisible)
          Padding(
            padding: const EdgeInsets.only(top: 32),
            child: Center(
              child: Text(
                'Nothing matches these filters',
                style: theme.textTheme.bodyMedium,
              ),
            ),
          ),
      ],
    );
  }

  Widget _buildStatusChips() {
    const labels = {
      _StatusFilter.all: 'All',
      _StatusFilter.overdue: 'Overdue',
      _StatusFilter.dueSoon: 'Due soon',
      _StatusFilter.upToDate: 'Up to date',
    };
    final accent = LifeFlowPalette.brandEndOf(context);
    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      child: Row(
        children: [
          for (final e in labels.entries)
            Padding(
              padding: const EdgeInsets.only(right: 8),
              child: ChoiceChip(
                selected: _statusFilter == e.key,
                showCheckmark: false,
                label: Text(e.value),
                labelStyle: TextStyle(
                  fontWeight: FontWeight.w700,
                  color: _statusFilter == e.key ? Colors.white : null,
                ),
                selectedColor: accent,
                side: BorderSide(
                  color: _statusFilter == e.key
                      ? Colors.transparent
                      : Theme.of(context).dividerColor,
                ),
                onSelected: (_) {
                  HapticFeedback.selectionClick();
                  setState(() => _statusFilter = e.key);
                },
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
              padding: const EdgeInsets.only(top: 6, bottom: 4),
              child: TextField(
                controller: _searchController,
                autofocus: true,
                onChanged: (_) => setState(() {}),
                decoration: InputDecoration(
                  hintText: 'Search assets or services…',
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
                ),
              ),
            )
          : const SizedBox(width: double.infinity),
    );
  }

  // ─── Date filter (by next due date) ───────────────────────────────────────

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
        final r0 = _customDateRange;
        if (r0 == null) return 'Custom';
        return '${formatServiceDate(r0.start)} – ${formatServiceDate(r0.end)}';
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
                'Next due date',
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
    return Padding(
      padding: const EdgeInsets.only(top: 6),
      child: Align(
        alignment: Alignment.centerLeft,
        child: InputChip(
          avatar: const Icon(Icons.date_range, size: 16),
          label: Text('Due: ${_labelForDateRange(_dateFilter)}'),
          onPressed: () => _showDateFilterSheet(context),
          onDeleted: () => setState(() {
            _dateFilter = _DateRange.all;
            _customDateRange = null;
          }),
        ),
      ),
    );
  }

  // ─── Empty state ──────────────────────────────────────────────────────────

  Widget _buildEmptyState(ServicesState state) {
    final theme = Theme.of(context);
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(28),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                AssetBadge(group: AssetGroup.home, size: 48),
                SizedBox(width: 10),
                AssetBadge(group: AssetGroup.vehicle, size: 60),
                SizedBox(width: 10),
                AssetBadge(group: AssetGroup.office, size: 48),
              ],
            ),
            const SizedBox(height: 20),
            Text(
              'No assets yet',
              style: theme.textTheme.titleMedium?.copyWith(
                fontWeight: FontWeight.w700,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              'Add your car, AC, laptop… and LifeFlow reminds you before '
              'each service is due.',
              style: theme.textTheme.bodyMedium,
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 22),
            FilledButton.icon(
              onPressed: () => _addAsset(state),
              icon: const Icon(Icons.add),
              label: const Text('Add Asset'),
            ),
          ],
        ),
      ),
    );
  }
}

// ─── Overview card ─────────────────────────────────────────────────────────

class _OverviewCard extends StatelessWidget {
  final ServicesState state;
  final List<ServiceRecord> attention;

  const _OverviewCard({required this.state, required this.attention});

  @override
  Widget build(BuildContext context) {
    const white70 = Color(0xB3FFFFFF);
    final statuses = state.services.map(ServiceStatus.of).toList();
    final overdue = statuses
        .where((s) => s.state == ServiceState.overdue)
        .length;
    final dueSoon = statuses
        .where((s) => s.state == ServiceState.dueSoon)
        .length;
    final next = attention.isEmpty ? null : attention.first;
    Asset? nextAsset;
    if (next != null) {
      for (final a in state.assets) {
        if (a.id == next.assetId) nextAsset = a;
      }
    }

    return MediaQuery.withClampedTextScaling(
      maxScaleFactor: 1.2,
      child: BankCardSurface(
        colors: [
          LifeFlowPalette.brandStartOf(context),
          LifeFlowPalette.brandEndOf(context),
        ],
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'MAINTENANCE',
              style: TextStyle(
                color: white70,
                fontSize: 11,
                fontWeight: FontWeight.w700,
                letterSpacing: 1.4,
              ),
            ),
            const SizedBox(height: 6),
            Text(
              overdue + dueSoon == 0
                  ? 'All up to date'
                  : '${overdue + dueSoon} need${overdue + dueSoon == 1 ? 's' : ''} attention',
              style: const TextStyle(
                color: Colors.white,
                fontSize: 24,
                fontWeight: FontWeight.w800,
              ),
            ),
            if (next != null && nextAsset != null) ...[
              const SizedBox(height: 4),
              Text(
                'Next: ${next.serviceType} · ${nextAsset.name} · '
                '${ServiceStatus.of(next).label.toLowerCase()}',
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(color: white70, fontSize: 12.5),
              ),
            ],
            const SizedBox(height: 16),
            Row(
              children: [
                Expanded(
                  child: _OverviewStat(
                    icon: Icons.error_outline_rounded,
                    label: 'Overdue',
                    value: overdue,
                    highlight: overdue > 0,
                  ),
                ),
                Expanded(
                  child: _OverviewStat(
                    icon: Icons.schedule_rounded,
                    label: 'Due soon',
                    value: dueSoon,
                  ),
                ),
                Expanded(
                  child: _OverviewStat(
                    icon: Icons.inventory_2_outlined,
                    label: 'Assets',
                    value: state.assets.length,
                  ),
                ),
                Expanded(
                  child: _OverviewStat(
                    icon: Icons.build_outlined,
                    label: 'Services',
                    value: state.services.length,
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

class _OverviewStat extends StatelessWidget {
  final IconData icon;
  final String label;
  final int value;
  final bool highlight;

  const _OverviewStat({
    required this.icon,
    required this.label,
    required this.value,
    this.highlight = false,
  });

  @override
  Widget build(BuildContext context) {
    final color = highlight ? const Color(0xFFFFCDD2) : Colors.white;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Icon(icon, size: 13, color: Colors.white60),
            const SizedBox(width: 3),
            Flexible(
              child: Text(
                label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(color: Colors.white60, fontSize: 10.5),
              ),
            ),
          ],
        ),
        const SizedBox(height: 2),
        CountUp(
          value: value.toDouble(),
          builder: (context, v) => Text(
            '${v.round()}',
            style: TextStyle(
              color: color,
              fontSize: 18,
              fontWeight: FontWeight.w800,
            ),
          ),
        ),
      ],
    );
  }
}

class _SectionTitle extends StatelessWidget {
  final String title;
  final String? trailing;

  const _SectionTitle({required this.title, this.trailing});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Row(
      children: [
        Expanded(
          child: Text(
            title,
            style: theme.textTheme.titleMedium?.copyWith(
              fontWeight: FontWeight.w700,
            ),
          ),
        ),
        if (trailing != null) Text(trailing!, style: theme.textTheme.bodySmall),
      ],
    );
  }
}

// ─── Needs-attention card ──────────────────────────────────────────────────

class _AttentionCard extends StatelessWidget {
  final ServiceRecord service;
  final Asset asset;
  final VoidCallback onTap;
  final VoidCallback onDone;

  const _AttentionCard({
    required this.service,
    required this.asset,
    required this.onTap,
    required this.onDone,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = LifeFlowScreenTheme.services(context);
    final status = ServiceStatus.of(service);
    final color = serviceStateColor(context, status.state);

    return SizedBox(
      width: 196,
      child: Material(
        color: colors.card,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(LifeFlowTheme.radius),
          side: BorderSide(color: color.withValues(alpha: 0.45)),
        ),
        child: InkWell(
          borderRadius: BorderRadius.circular(LifeFlowTheme.radius),
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.fromLTRB(12, 12, 12, 8),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    AssetBadge(group: asset.group, size: 32),
                    const Spacer(),
                    StatusPill(status: status, compact: true),
                  ],
                ),
                const Spacer(),
                Text(
                  service.serviceType,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: theme.textTheme.bodyLarge?.copyWith(
                    fontWeight: FontWeight.w700,
                  ),
                ),
                Text(
                  asset.name,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: theme.textTheme.bodySmall,
                ),
                const SizedBox(height: 4),
                SizedBox(
                  height: 32,
                  child: TextButton.icon(
                    style: TextButton.styleFrom(
                      padding: EdgeInsets.zero,
                      foregroundColor: serviceStateColor(
                        context,
                        ServiceState.ok,
                      ),
                      visualDensity: VisualDensity.compact,
                    ),
                    onPressed: onDone,
                    icon: const Icon(Icons.check_circle_outline, size: 18),
                    label: const Text(
                      'Mark done',
                      style: TextStyle(fontWeight: FontWeight.w700),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

// ─── Asset card ────────────────────────────────────────────────────────────

class _AssetCard extends StatelessWidget {
  final Asset asset;
  final List<ServiceRecord> services;
  final VoidCallback onTap;
  final VoidCallback onAddService;

  const _AssetCard({
    required this.asset,
    required this.services,
    required this.onTap,
    required this.onAddService,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = LifeFlowScreenTheme.services(context);
    ServiceRecord? soonest;
    ServiceStatus? worst;
    for (final s in services) {
      final st = ServiceStatus.of(s);
      if (worst == null || ServiceStatus.compare(st, worst) < 0) {
        worst = st;
        soonest = s;
      }
    }
    final color = worst == null
        ? theme.dividerColor
        : serviceStateColor(context, worst.state);
    final animate = LifeFlowMotion.enabled(context);

    final subtitle = services.isEmpty
        ? 'No services yet'
        : '${services.length} service${services.length == 1 ? '' : 's'}'
              '${soonest != null && worst?.daysLeft != null ? ' · next ${soonest.serviceType}' : ''}';

    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Material(
        color: colors.card,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(LifeFlowTheme.radius),
          side: BorderSide(
            color: worst?.state == ServiceState.overdue
                ? color.withValues(alpha: 0.45)
                : theme.dividerColor,
          ),
        ),
        child: InkWell(
          borderRadius: BorderRadius.circular(LifeFlowTheme.radius),
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.fromLTRB(14, 12, 4, 12),
            child: Column(
              children: [
                Row(
                  children: [
                    AssetBadge(group: asset.group, size: 42),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            asset.name,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: theme.textTheme.bodyLarge?.copyWith(
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            subtitle,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: theme.textTheme.bodySmall,
                          ),
                        ],
                      ),
                    ),
                    if (worst != null) ...[
                      const SizedBox(width: 6),
                      StatusPill(status: worst, compact: true),
                    ],
                    IconButton(
                      tooltip: 'Add Service',
                      icon: Icon(
                        Icons.add_circle_outline_rounded,
                        color: LifeFlowPalette.brandEndOf(context),
                      ),
                      onPressed: onAddService,
                    ),
                  ],
                ),
                if (worst?.progress != null) ...[
                  const SizedBox(height: 10),
                  Padding(
                    padding: const EdgeInsets.only(right: 10),
                    child: TweenAnimationBuilder<double>(
                      tween: Tween(begin: 0, end: worst!.progress!),
                      duration: animate
                          ? const Duration(milliseconds: 900)
                          : Duration.zero,
                      curve: Curves.easeOutCubic,
                      builder: (context, v, _) => ClipRRect(
                        borderRadius: BorderRadius.circular(3),
                        child: LinearProgressIndicator(
                          value: v,
                          minHeight: 5,
                          backgroundColor: color.withValues(alpha: 0.14),
                          valueColor: AlwaysStoppedAnimation(color),
                        ),
                      ),
                    ),
                  ),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }
}
