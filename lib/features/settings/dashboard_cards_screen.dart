import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../app/theme/lifeflow_theme.dart';
import '../dashboard/dashboard_layout.dart';

/// Settings → Dashboard cards: show / hide each dashboard card and drag to
/// change their order.
class DashboardCardsScreen extends ConsumerWidget {
  const DashboardCardsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final layout = ref.watch(dashboardLayoutProvider);
    final notifier = ref.read(dashboardLayoutProvider.notifier);
    final colors = LifeFlowScreenTheme.services(context);
    final theme = Theme.of(context);

    return Scaffold(
      backgroundColor: colors.body,
      appBar: AppBar(
        backgroundColor: colors.header,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        scrolledUnderElevation: 0,
        title: const Text('Dashboard cards'),
        actions: [
          TextButton(
            onPressed: () {
              HapticFeedback.lightImpact();
              notifier.reset();
            },
            child: const Text('Reset'),
          ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 12, 16, 24),
        children: [
          Text(
            'Choose which cards the dashboard shows. Drag ≡ to change the '
            'order. The month selector is always shown.',
            style: theme.textTheme.bodySmall,
          ),
          const SizedBox(height: 14),
          _Group(
            colors: colors,
            child: _CardTile(
              section: DashboardSection.helpCard,
              visible: layout.isVisible(DashboardSection.helpCard),
              onChanged: (v) =>
                  notifier.setVisible(DashboardSection.helpCard, v),
              trailing: Padding(
                padding: const EdgeInsets.only(right: 12),
                child: Text('Top', style: theme.textTheme.labelSmall),
              ),
            ),
          ),
          const SizedBox(height: 14),
          _Group(
            colors: colors,
            child: ReorderableListView(
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              buildDefaultDragHandles: false,
              onReorderItem: (from, to) {
                HapticFeedback.selectionClick();
                notifier.move(from, to);
              },
              proxyDecorator: (child, _, _) => Material(
                elevation: 4,
                color: colors.card,
                borderRadius: BorderRadius.circular(LifeFlowTheme.radius),
                child: child,
              ),
              children: [
                for (var i = 0; i < layout.order.length; i++)
                  _CardTile(
                    key: ValueKey(layout.order[i]),
                    section: layout.order[i],
                    visible: layout.isVisible(layout.order[i]),
                    onChanged: (v) => notifier.setVisible(layout.order[i], v),
                    trailing: ReorderableDragStartListener(
                      index: i,
                      child: Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 12),
                        child: Icon(
                          Icons.drag_handle_rounded,
                          color: theme.textTheme.bodySmall?.color,
                        ),
                      ),
                    ),
                  ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _Group extends StatelessWidget {
  final Widget child;
  final LifeFlowScreenColors colors;

  const _Group({required this.child, required this.colors});

  @override
  Widget build(BuildContext context) {
    return Container(
      clipBehavior: Clip.antiAlias,
      decoration: BoxDecoration(
        color: colors.card,
        borderRadius: BorderRadius.circular(LifeFlowTheme.radius),
        border: Border.all(color: Theme.of(context).dividerColor),
      ),
      child: child,
    );
  }
}

class _CardTile extends StatelessWidget {
  final DashboardSection section;
  final bool visible;
  final ValueChanged<bool> onChanged;
  final Widget trailing;

  const _CardTile({
    super.key,
    required this.section,
    required this.visible,
    required this.onChanged,
    required this.trailing,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final tint = visible
        ? theme.colorScheme.primary
        : theme.textTheme.bodySmall?.color ?? Colors.grey;

    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: () {
          HapticFeedback.selectionClick();
          onChanged(!visible);
        },
        child: Padding(
          padding: const EdgeInsets.fromLTRB(14, 10, 0, 10),
          child: Row(
            children: [
              Container(
                width: 34,
                height: 34,
                decoration: BoxDecoration(
                  color: tint.withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Icon(section.icon, size: 18, color: tint),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      section.label,
                      style: theme.textTheme.bodyLarge?.copyWith(
                        fontWeight: FontWeight.w600,
                        color: visible
                            ? null
                            : theme.textTheme.bodySmall?.color,
                      ),
                    ),
                    Text(
                      section.description,
                      style: theme.textTheme.bodySmall,
                    ),
                  ],
                ),
              ),
              Switch(value: visible, onChanged: onChanged),
              trailing,
            ],
          ),
        ),
      ),
    );
  }
}
