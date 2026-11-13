import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lifeflow/app/theme/lifeflow_theme.dart';

import '../../core/widgets/currency_symbol.dart';
import '../../core/widgets/icon_picker.dart';
import '../../core/widgets/lifeflow_fab.dart';
import '../../core/widgets/motion.dart';
import '../../data/models/account.dart';
import '../../data/models/asset.dart';
import '../../data/models/service_record.dart';
import '../../data/repositories/account_repository.dart';
import '../../services/currency_service.dart';
import '../accounts/widgets/account_card.dart';
import 'add_edit_asset_screen.dart';
import 'service_actions.dart';
import 'service_status.dart';
import 'services_controller.dart';

/// One asset: its card, and every service with where it stands.
class AssetDetailScreen extends ConsumerStatefulWidget {
  final int assetId;

  const AssetDetailScreen({super.key, required this.assetId});

  @override
  ConsumerState<AssetDetailScreen> createState() => _AssetDetailScreenState();
}

class _AssetDetailScreenState extends ConsumerState<AssetDetailScreen> {
  Map<int, Account> _accounts = {};

  @override
  void initState() {
    super.initState();
    _loadAccounts();
  }

  Future<void> _loadAccounts() async {
    try {
      final list = await AccountRepository().getAll();
      if (mounted) setState(() => _accounts = {for (final a in list) a.id: a});
    } catch (_) {
      // Accounts are only extra detail on each service.
    }
  }

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(servicesProvider);
    final colors = LifeFlowScreenTheme.services(context);
    final theme = Theme.of(context);
    Asset? asset;
    for (final a in state.assets) {
      if (a.id == widget.assetId) asset = a;
    }

    if (asset == null) {
      // Deleted (or not loaded yet).
      return Scaffold(
        backgroundColor: colors.body,
        appBar: AppBar(backgroundColor: colors.header),
        body: Center(
          child: state.isLoading
              ? const CircularProgressIndicator()
              : Text(
                  'This asset no longer exists',
                  style: theme.textTheme.bodyMedium,
                ),
        ),
      );
    }
    final a = asset;

    final services = state.servicesForAsset(a.id)
      ..sort(
        (x, y) =>
            ServiceStatus.compare(ServiceStatus.of(x), ServiceStatus.of(y)),
      );

    return Scaffold(
      backgroundColor: colors.body,
      appBar: AppBar(
        backgroundColor: colors.header,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        scrolledUnderElevation: 0,
        title: Text(a.name, maxLines: 1, overflow: TextOverflow.ellipsis),
        actions: [
          IconButton(
            tooltip: 'Edit asset',
            icon: const Icon(Icons.edit_outlined),
            onPressed: () => openEditAsset(context, ref, a),
          ),
          IconButton(
            tooltip: 'Delete asset',
            icon: Icon(
              Icons.delete_outline_rounded,
              color: theme.colorScheme.error,
            ),
            onPressed: () async {
              final deleted = await confirmDeleteAsset(
                context,
                ref,
                a,
                services.length,
              );
              if (deleted && context.mounted) Navigator.pop(context);
            },
          ),
        ],
      ),
      floatingActionButton: LifeFlowFab(
        icon: Icons.add,
        label: 'Add Service',
        onPressed: () => openAddService(context, ref, assetId: a.id),
      ),
      body: RefreshIndicator(
        onRefresh: () => ref.read(servicesProvider.notifier).loadData(),
        child: ListView(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 104),
          children: [
            EntranceMotion(
              style: EntranceStyle.flip,
              child: _AssetHeroCard(asset: a, services: services),
            ),
            const SizedBox(height: 20),
            Row(
              children: [
                Expanded(
                  child: Text(
                    'Services',
                    style: theme.textTheme.titleMedium?.copyWith(
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
                Text('${services.length}', style: theme.textTheme.bodySmall),
              ],
            ),
            const SizedBox(height: 10),
            if (services.isEmpty)
              _NoServices(
                group: a.group,
                onAdd: () => openAddService(context, ref, assetId: a.id),
              )
            else
              for (var i = 0; i < services.length; i++)
                EntranceMotion(
                  index: i,
                  style: EntranceStyle.fromRight,
                  child: ServiceTile(
                    service: services[i],
                    account: _accounts[services[i].accountId],
                    onTap: () => showServiceSheet(
                      context,
                      ref,
                      services[i],
                      a,
                      account: _accounts[services[i].accountId],
                    ),
                    onDone: () =>
                        markServiceDone(context, ref, services[i], a.name),
                  ),
                ),
          ],
        ),
      ),
    );
  }
}

class _AssetHeroCard extends StatelessWidget {
  final Asset asset;
  final List<ServiceRecord> services;

  const _AssetHeroCard({required this.asset, required this.services});

  @override
  Widget build(BuildContext context) {
    const white70 = Color(0xB3FFFFFF);
    final style = AssetGroupStyle.of(asset.group);
    final statuses = services.map(ServiceStatus.of).toList();
    final overdue = statuses
        .where((s) => s.state == ServiceState.overdue)
        .length;
    final next = worstStatus(services);
    final spent = <String, double>{};
    for (final s in services) {
      if (s.cost == null) continue;
      final c = s.currency ?? CurrencyService.instance.code;
      spent[c] = (spent[c] ?? 0) + s.cost!;
    }

    return MediaQuery.withClampedTextScaling(
      maxScaleFactor: 1.2,
      child: BankCardSurface(
        colors: [
          Color.lerp(style.color, Colors.black, 0.40)!,
          Color.lerp(style.color, Colors.white, 0.05)!,
        ],
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Container(
                  width: 44,
                  height: 44,
                  decoration: BoxDecoration(
                    color: Colors.white.withValues(alpha: 0.18),
                    shape: BoxShape.circle,
                  ),
                  child: Icon(style.icon, color: Colors.white, size: 24),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        style.label.toUpperCase(),
                        style: const TextStyle(
                          color: white70,
                          fontSize: 11,
                          fontWeight: FontWeight.w700,
                          letterSpacing: 1.4,
                        ),
                      ),
                      Text(
                        asset.name,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 20,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 18),
            Row(
              children: [
                Expanded(
                  child: _HeroStat(
                    label: 'Services',
                    value: Text('${services.length}', style: _big),
                  ),
                ),
                Expanded(
                  child: _HeroStat(
                    label: 'Overdue',
                    value: Text(
                      '$overdue',
                      style: _big.copyWith(
                        color: overdue > 0
                            ? const Color(0xFFFFCDD2)
                            : Colors.white,
                      ),
                    ),
                  ),
                ),
                Expanded(
                  flex: 2,
                  child: _HeroStat(
                    label: spent.isEmpty ? 'Next' : 'Recorded cost',
                    value: spent.isEmpty
                        ? Text(
                            next == null || next.daysLeft == null
                                ? '—'
                                : next.label,
                            style: _big.copyWith(fontSize: 15),
                          )
                        : MoneyText(
                            spent.keys.first,
                            spent.values.first,
                            animate: true,
                            style: _big.copyWith(fontSize: 15),
                          ),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  static const _big = TextStyle(
    color: Colors.white,
    fontSize: 20,
    fontWeight: FontWeight.w800,
  );
}

class _HeroStat extends StatelessWidget {
  final String label;
  final Widget value;

  const _HeroStat({required this.label, required this.value});

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: const TextStyle(color: Colors.white60, fontSize: 11),
        ),
        const SizedBox(height: 2),
        FittedBox(
          fit: BoxFit.scaleDown,
          alignment: Alignment.centerLeft,
          child: value,
        ),
      ],
    );
  }
}

class _NoServices extends StatelessWidget {
  final AssetGroup group;
  final VoidCallback onAdd;

  const _NoServices({required this.group, required this.onAdd});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 28),
      child: Column(
        children: [
          Icon(
            Icons.handyman_outlined,
            size: 48,
            color: AssetGroupStyle.of(group).color.withValues(alpha: 0.6),
          ),
          const SizedBox(height: 12),
          Text('No services yet', style: theme.textTheme.titleSmall),
          const SizedBox(height: 4),
          Text(
            'Add one to get reminded before it is due.',
            style: theme.textTheme.bodySmall,
          ),
          const SizedBox(height: 14),
          FilledButton.icon(
            onPressed: onAdd,
            icon: const Icon(Icons.add_rounded),
            label: const Text('Add Service'),
          ),
        ],
      ),
    );
  }
}

/// One service row: progress ring, name, schedule, status and a quick
/// "done" button.
class ServiceTile extends StatelessWidget {
  final ServiceRecord service;
  final Account? account;
  final VoidCallback onTap;
  final VoidCallback onDone;

  /// Shown under the name instead of the schedule (e.g. the asset name on
  /// the Services home page).
  final String? subtitle;

  const ServiceTile({
    super.key,
    required this.service,
    required this.onTap,
    required this.onDone,
    this.account,
    this.subtitle,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = LifeFlowScreenTheme.services(context);
    final status = ServiceStatus.of(service);
    final color = serviceStateColor(context, status.state);
    final animate = LifeFlowMotion.enabled(context);
    final schedule = service.intervalDays > 0
        ? serviceIntervalLabel(service.intervalDays)
        : 'One-time';

    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Material(
        color: colors.card,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(LifeFlowTheme.radius),
          side: BorderSide(
            color: status.state == ServiceState.overdue
                ? color.withValues(alpha: 0.45)
                : theme.dividerColor,
          ),
        ),
        child: InkWell(
          borderRadius: BorderRadius.circular(LifeFlowTheme.radius),
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.fromLTRB(14, 12, 6, 12),
            child: Row(
              children: [
                // Ring fills up as the next service gets closer.
                SizedBox(
                  width: 46,
                  height: 46,
                  child: Stack(
                    alignment: Alignment.center,
                    children: [
                      TweenAnimationBuilder<double>(
                        tween: Tween(begin: 0, end: status.progress ?? 1),
                        duration: animate
                            ? const Duration(milliseconds: 900)
                            : Duration.zero,
                        curve: Curves.easeOutCubic,
                        builder: (context, v, _) => CircularProgressIndicator(
                          value: v,
                          strokeWidth: 4,
                          strokeCap: StrokeCap.round,
                          backgroundColor: color.withValues(alpha: 0.14),
                          valueColor: AlwaysStoppedAnimation(color),
                        ),
                      ),
                      Icon(
                        status.state == ServiceState.oneTime
                            ? Icons.check_rounded
                            : Icons.build_rounded,
                        size: 18,
                        color: color,
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        service.serviceType,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: theme.textTheme.bodyLarge?.copyWith(
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        subtitle ??
                            '$schedule · last ${formatServiceDate(service.lastServiceDate)}',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: theme.textTheme.bodySmall,
                      ),
                      const SizedBox(height: 6),
                      Wrap(
                        spacing: 8,
                        runSpacing: 4,
                        crossAxisAlignment: WrapCrossAlignment.center,
                        children: [
                          StatusPill(status: status),
                          if (service.cost != null)
                            MoneyText(
                              service.currency ?? CurrencyService.instance.code,
                              service.cost!,
                              style: theme.textTheme.bodySmall?.copyWith(
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          if (account != null)
                            Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Icon(
                                  IconPicker.getIcon(account!.iconKey),
                                  size: 12,
                                  color: Color(account!.color),
                                ),
                                const SizedBox(width: 3),
                                Text(
                                  account!.name,
                                  style: theme.textTheme.bodySmall?.copyWith(
                                    fontSize: 11,
                                  ),
                                ),
                              ],
                            ),
                        ],
                      ),
                    ],
                  ),
                ),
                if (status.state != ServiceState.oneTime)
                  IconButton(
                    tooltip: 'Mark done',
                    icon: Icon(
                      Icons.check_circle_outline_rounded,
                      color: serviceStateColor(context, ServiceState.ok),
                    ),
                    onPressed: () {
                      HapticFeedback.selectionClick();
                      onDone();
                    },
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
