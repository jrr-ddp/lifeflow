import 'package:flutter/material.dart';
import '../animations/app_animations.dart';
import '../../app/theme/lifeflow_theme.dart';

// ---------------------------------------------------------------------------
// Base primitives
// ---------------------------------------------------------------------------

/// A single rectangular skeleton shape — the building block for all skeletons.
class SkeletonBox extends StatelessWidget {
  final double? width;
  final double? height;
  final double borderRadius;

  const SkeletonBox({
    super.key,
    this.width,
    this.height,
    this.borderRadius = 8,
  });

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final color = isDark ? LifeFlowPalette.darkElevated : const Color(0xFFE4E9EF);

    return Container(
      width: width,
      height: height,
      decoration: BoxDecoration(
        color: color,
        borderRadius: BorderRadius.circular(borderRadius),
      ),
    );
  }
}

/// A single skeleton text line. [widthFactor] is relative to parent (0.0–1.0).
class SkeletonText extends StatelessWidget {
  final double widthFactor;
  final double height;

  const SkeletonText({
    super.key,
    this.widthFactor = 0.7,
    this.height = 14,
  });

  @override
  Widget build(BuildContext context) {
    return FractionallySizedBox(
      widthFactor: widthFactor,
      child: SkeletonBox(height: height, borderRadius: height / 2),
    );
  }
}

// ---------------------------------------------------------------------------
// Composed list item skeletons
// ---------------------------------------------------------------------------

/// Mimics a typical transaction / bill list tile with icon + two text lines + amount.
class SkeletonListTile extends StatelessWidget {
  const SkeletonListTile({super.key});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      child: Row(
        children: [
          SkeletonBox(width: 44, height: 44, borderRadius: 14),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const SkeletonText(widthFactor: 0.55, height: 14),
                const SizedBox(height: 6),
                SkeletonText(widthFactor: 0.38, height: 11),
              ],
            ),
          ),
          const SizedBox(width: 12),
          SkeletonBox(width: 60, height: 16, borderRadius: 8),
        ],
      ),
    );
  }
}

/// Skeleton for a card section with a title + list of items.
class SkeletonCardSection extends StatelessWidget {
  final int itemCount;

  const SkeletonCardSection({super.key, this.itemCount = 3});

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final cardColor = isDark ? LifeFlowPalette.darkCard : LifeFlowPalette.lightSurface;
    final border = isDark ? LifeFlowPalette.darkBorder : LifeFlowPalette.lightBorder;

    return Container(
      decoration: BoxDecoration(
        color: cardColor,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Padding(
            padding: EdgeInsets.fromLTRB(16, 14, 16, 4),
            child: SkeletonText(widthFactor: 0.35, height: 16),
          ),
          for (int i = 0; i < itemCount; i++) ...[
            const SkeletonListTile(),
            if (i < itemCount - 1)
              Divider(
                height: 1,
                indent: 72,
                endIndent: 16,
                color: border,
              ),
          ],
          const SizedBox(height: 6),
        ],
      ),
    );
  }
}

// ---------------------------------------------------------------------------
// Dashboard-specific skeletons
// ---------------------------------------------------------------------------

/// Mimics the three summary cards (income / expense / balance) on the dashboard.
class _SkeletonSummaryCard extends StatelessWidget {
  const _SkeletonSummaryCard();

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final color = isDark ? LifeFlowPalette.darkElevated : LifeFlowPalette.lightElevated;
    final border = isDark ? LifeFlowPalette.darkBorder : LifeFlowPalette.lightBorder;

    return Container(
      width: 140,
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: color,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SkeletonBox(width: 32, height: 32, borderRadius: 10),
          const SizedBox(height: 10),
          const SkeletonText(widthFactor: 0.7, height: 11),
          const SizedBox(height: 6),
          const SkeletonText(widthFactor: 0.9, height: 18),
        ],
      ),
    );
  }
}

/// Full dashboard skeleton — mirrors the real dashboard layout during loading.
class SkeletonDashboardContent extends StatelessWidget {
  const SkeletonDashboardContent({super.key});

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final cardColor = isDark ? LifeFlowPalette.darkCard : LifeFlowPalette.lightSurface;
    final border = isDark ? LifeFlowPalette.darkBorder : LifeFlowPalette.lightBorder;

    return ShimmerLoading(
      child: SingleChildScrollView(
        physics: const NeverScrollableScrollPhysics(),
        padding: const EdgeInsets.fromLTRB(16, 20, 16, 24),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Month selector row
            Row(
              children: [
                SkeletonBox(width: 28, height: 28, borderRadius: 8),
                const SizedBox(width: 8),
                const SkeletonBox(width: 120, height: 20, borderRadius: 10),
                const SizedBox(width: 8),
                SkeletonBox(width: 28, height: 28, borderRadius: 8),
              ],
            ),
            const SizedBox(height: 16),

            // Summary cards row
            SizedBox(
              height: 115,
              child: ListView.separated(
                scrollDirection: Axis.horizontal,
                itemCount: 3,
                separatorBuilder: (_, _) => const SizedBox(width: 10),
                itemBuilder: (_, _) => const _SkeletonSummaryCard(),
              ),
            ),
            const SizedBox(height: 20),

            // Net worth card
            Container(
              height: 90,
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: cardColor,
                borderRadius: BorderRadius.circular(20),
                border: Border.all(color: border),
              ),
              child: Row(
                children: [
                  SkeletonBox(width: 44, height: 44, borderRadius: 14),
                  const SizedBox(width: 14),
                  const Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        SkeletonText(widthFactor: 0.4, height: 12),
                        SizedBox(height: 6),
                        SkeletonText(widthFactor: 0.6, height: 20),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 20),

            // Chart placeholder
            Container(
              height: 180,
              decoration: BoxDecoration(
                color: cardColor,
                borderRadius: BorderRadius.circular(20),
                border: Border.all(color: border),
              ),
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const SkeletonText(widthFactor: 0.4, height: 14),
                  const SizedBox(height: 12),
                  Expanded(
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.end,
                      mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                      children: [
                        for (final h in [0.5, 0.8, 0.4, 0.9, 0.6, 0.75])
                          Expanded(
                            child: Padding(
                              padding: const EdgeInsets.symmetric(horizontal: 3),
                              child: FractionallySizedBox(
                                heightFactor: h,
                                alignment: Alignment.bottomCenter,
                                child: const SkeletonBox(borderRadius: 6),
                              ),
                            ),
                          ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 20),

            // Upcoming bills section
            const SkeletonCardSection(itemCount: 3),
            const SizedBox(height: 16),

            // Tasks section
            const SkeletonCardSection(itemCount: 2),
          ],
        ),
      ),
    );
  }
}

// ---------------------------------------------------------------------------
// Bills screen skeleton
// ---------------------------------------------------------------------------

/// Full bills screen skeleton — mirrors the bills list layout.
class SkeletonBillsContent extends StatelessWidget {
  const SkeletonBillsContent({super.key});

  @override
  Widget build(BuildContext context) {
    return ShimmerLoading(
      child: SingleChildScrollView(
        physics: const NeverScrollableScrollPhysics(),
        padding: const EdgeInsets.fromLTRB(16, 16, 16, 24),
        child: Column(
          children: [
            const SkeletonCardSection(itemCount: 4),
            const SizedBox(height: 16),
            const SkeletonCardSection(itemCount: 3),
            const SizedBox(height: 16),
            const SkeletonCardSection(itemCount: 2),
          ],
        ),
      ),
    );
  }
}

// ---------------------------------------------------------------------------
// Money / Transactions screen skeleton
// ---------------------------------------------------------------------------

/// Full transactions screen skeleton — mirrors the transactions list layout.
class SkeletonMoneyContent extends StatelessWidget {
  const SkeletonMoneyContent({super.key});

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final cardColor = isDark ? LifeFlowPalette.darkCard : LifeFlowPalette.lightSurface;
    final border = isDark ? LifeFlowPalette.darkBorder : LifeFlowPalette.lightBorder;

    return ShimmerLoading(
      child: SingleChildScrollView(
        physics: const NeverScrollableScrollPhysics(),
        padding: const EdgeInsets.fromLTRB(16, 16, 16, 24),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Income / Expense summary row
            Row(
              children: [
                Expanded(
                  child: Container(
                    height: 76,
                    padding: const EdgeInsets.all(14),
                    decoration: BoxDecoration(
                      color: cardColor,
                      borderRadius: BorderRadius.circular(18),
                      border: Border.all(color: border),
                    ),
                    child: const Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        SkeletonText(widthFactor: 0.5, height: 11),
                        SizedBox(height: 8),
                        SkeletonText(widthFactor: 0.8, height: 18),
                      ],
                    ),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Container(
                    height: 76,
                    padding: const EdgeInsets.all(14),
                    decoration: BoxDecoration(
                      color: cardColor,
                      borderRadius: BorderRadius.circular(18),
                      border: Border.all(color: border),
                    ),
                    child: const Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        SkeletonText(widthFactor: 0.5, height: 11),
                        SizedBox(height: 8),
                        SkeletonText(widthFactor: 0.8, height: 18),
                      ],
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 16),

            // Transaction lists
            const SkeletonCardSection(itemCount: 5),
            const SizedBox(height: 16),
            const SkeletonCardSection(itemCount: 4),
          ],
        ),
      ),
    );
  }
}
