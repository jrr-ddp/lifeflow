import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../providers/premium_status_provider.dart';
import '../../app/theme/lifeflow_theme.dart';

/// Wraps any widget that requires Premium access.
///
/// Usage:
/// ```dart
/// PremiumGate(
///   featureName: 'CSV Export',
///   child: ExportButton(),
/// )
/// ```
///
/// When the user has Premium/Trial: renders [child] normally.
/// When locked: renders a lock card with an upgrade CTA.
class PremiumGate extends ConsumerWidget {
  final Widget child;
  final String featureName;

  /// Optional custom locked state widget. Defaults to [_LockedCard].
  final Widget? lockedWidget;

  const PremiumGate({
    super.key,
    required this.child,
    required this.featureName,
    this.lockedWidget,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final premiumAsync = ref.watch(premiumStatusProvider);
    return premiumAsync.when(
      // While loading, show child (avoids flash of locked state on startup)
      loading: () => child,
      // On error, default to showing child (fail open — never block user)
      error: (_, _) => child,
      data: (status) {
        if (status.hasFullAccess) return child;
        return lockedWidget ?? _LockedCard(featureName: featureName);
      },
    );
  }
}

// ── Limit Gate ─────────────────────────────────────────────────────────────

/// Shows [child] when count < limit, or a compact upgrade prompt when the
/// free limit is reached. Use this on Add buttons / FABs.
///
/// Usage:
/// ```dart
/// PremiumLimitGate(
///   featureName: 'bills',
///   currentCount: state.bills.length,
///   freeLimit: PremiumConfig.freeBillLimit,
///   child: FloatingActionButton(onPressed: _addBill, child: Icon(Icons.add)),
/// )
/// ```
class PremiumLimitGate extends ConsumerWidget {
  final Widget child;
  final String featureName;
  final int currentCount;
  final int freeLimit;

  const PremiumLimitGate({
    super.key,
    required this.child,
    required this.featureName,
    required this.currentCount,
    required this.freeLimit,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final premiumAsync = ref.watch(premiumStatusProvider);
    return premiumAsync.when(
      loading: () => child,
      error: (_, _) => child,
      data: (status) {
        if (status.hasFullAccess || currentCount < freeLimit) return child;
        return _LimitReachedFab(featureName: featureName, limit: freeLimit);
      },
    );
  }
}

// ── Trial Banner ───────────────────────────────────────────────────────────

/// A visible banner shown at the top of the Dashboard during the 30-day
/// "Founding Access" trial every new install gets automatically. Disappears
/// on its own once the user upgrades or the trial ends — at which point they
/// fall back to the (still generous) free tier rather than losing access.
class TrialBanner extends ConsumerWidget {
  const TrialBanner({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final premiumAsync = ref.watch(premiumStatusProvider);
    return premiumAsync.when(
      loading: () => const SizedBox.shrink(),
      error: (_, _) => const SizedBox.shrink(),
      data: (status) {
        if (!status.isInTrial) return const SizedBox.shrink();
        final color = Theme.of(context).colorScheme.primary;
        return Material(
          color: color.withValues(alpha: 0.10),
          child: InkWell(
            onTap: () => _openUpgrade(context),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
              child: Row(
                children: [
                  Icon(Icons.star, size: 16, color: color),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      'Founding Trial: ${status.trialDaysLeft} day${status.trialDaysLeft == 1 ? '' : 's'} of full access left',
                      style: TextStyle(
                        fontSize: 13,
                        color: color,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                  Text(
                    'Upgrade →',
                    style: TextStyle(
                      fontSize: 13,
                      color: color,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }

  void _openUpgrade(BuildContext context) {
    Navigator.pushNamed(context, '/upgrade');
  }
}

// ── Private Widgets ────────────────────────────────────────────────────────

class _LockedCard extends StatelessWidget {
  final String featureName;
  const _LockedCard({required this.featureName});

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.all(16),
      padding: const EdgeInsets.all(28),
      decoration: BoxDecoration(
        color: Theme.of(context).colorScheme.surfaceContainerHighest,
        borderRadius: BorderRadius.circular(LifeFlowTheme.radius),
        border: Border.all(
          color: Theme.of(context).colorScheme.primary.withValues(alpha: 0.3),
        ),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: Theme.of(context).colorScheme.primary.withValues(alpha: 0.1),
              shape: BoxShape.circle,
            ),
            child: Icon(
              Icons.lock_outline,
              size: 36,
              color: Theme.of(context).colorScheme.primary,
            ),
          ),
          const SizedBox(height: 16),
          Text(
            featureName,
            style: Theme.of(context).textTheme.titleMedium?.copyWith(
              fontWeight: FontWeight.w700,
            ),
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: 6),
          Text(
            'This is a Premium feature. Upgrade to unlock unlimited access.',
            style: Theme.of(context).textTheme.bodyMedium?.copyWith(
              color: Theme.of(context).textTheme.bodySmall?.color,
            ),
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: 20),
          SizedBox(
            width: double.infinity,
            child: FilledButton.icon(
              onPressed: () => Navigator.pushNamed(context, '/upgrade'),
              icon: const Icon(Icons.star, size: 18),
              label: const Text('Upgrade to Premium'),
            ),
          ),
        ],
      ),
    );
  }
}

class _LimitReachedFab extends StatelessWidget {
  final String featureName;
  final int limit;
  const _LimitReachedFab({required this.featureName, required this.limit});

  @override
  Widget build(BuildContext context) {
    return FloatingActionButton(
      onPressed: () {
        showModalBottomSheet(
          context: context,
          builder: (_) => _LimitReachedSheet(
            featureName: featureName,
            limit: limit,
          ),
        );
      },
      backgroundColor: Theme.of(context).colorScheme.secondary,
      child: const Icon(Icons.lock),
    );
  }
}

class _LimitReachedSheet extends StatelessWidget {
  final String featureName;
  final int limit;
  const _LimitReachedSheet({required this.featureName, required this.limit});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(24, 24, 24, 40),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(
            Icons.lock_outline,
            size: 48,
            color: Theme.of(context).colorScheme.primary,
          ),
          const SizedBox(height: 12),
          Text(
            'Free limit reached',
            style: Theme.of(context).textTheme.titleLarge?.copyWith(
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            'You\'ve reached the free limit of $limit $featureName.\nUpgrade to Premium for unlimited $featureName.',
            style: Theme.of(context).textTheme.bodyMedium,
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: 24),
          SizedBox(
            width: double.infinity,
            child: FilledButton.icon(
              onPressed: () {
                Navigator.pop(context);
                Navigator.pushNamed(context, '/upgrade');
              },
              icon: const Icon(Icons.star, size: 18),
              label: const Text('Upgrade to Premium'),
            ),
          ),
          const SizedBox(height: 8),
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Maybe later'),
          ),
        ],
      ),
    );
  }
}
