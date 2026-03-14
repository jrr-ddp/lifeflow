import 'package:flutter/material.dart';
import 'package:lifeflow/app/theme/lifeflow_theme.dart';
import '../settings/help_screen.dart';

class QuickStartDialog {
  static void show(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final colors = LifeFlowScreenTheme.dashboard(context);
    final primary = Theme.of(context).colorScheme.primary;

    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (context) => AlertDialog(
        backgroundColor: colors.card,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
        title: Row(
          children: [
            Container(
              width: 48,
              height: 48,
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  colors: [primary, primary.withOpacity(0.7)],
                ),
                borderRadius: BorderRadius.circular(16),
              ),
              child: const Icon(
                Icons.celebration_outlined,
                color: Colors.white,
                size: 24,
              ),
            ),
            const SizedBox(width: 16),
            const Expanded(
              child: Text(
                'Welcome to LifeFlow!',
                style: TextStyle(fontSize: 22, fontWeight: FontWeight.bold),
              ),
            ),
          ],
        ),
        content: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Your all-in-one app for managing:',
                style: Theme.of(context).textTheme.titleSmall?.copyWith(
                  fontWeight: FontWeight.w600,
                  color: Theme.of(
                    context,
                  ).textTheme.bodyLarge?.color?.withOpacity(0.8),
                ),
              ),
              const SizedBox(height: 20),
              _buildFeature(
                context,
                Icons.attach_money_outlined,
                'Money & Expenses',
                'Track income and spending',
                isDark
                    ? LifeFlowPalette.darkSuccess
                    : LifeFlowPalette.lightSuccess,
              ),
              const SizedBox(height: 12),
              _buildFeature(
                context,
                Icons.receipt_long_outlined,
                'Bills & Payments',
                'Never miss a payment',
                isDark
                    ? LifeFlowPalette.darkWarning
                    : LifeFlowPalette.lightWarning,
              ),
              const SizedBox(height: 12),
              _buildFeature(
                context,
                Icons.task_alt_outlined,
                'Tasks & To-dos',
                'Stay organized',
                isDark
                    ? LifeFlowPalette.darkPrimary
                    : LifeFlowPalette.lightPrimary,
              ),
              const SizedBox(height: 12),
              _buildFeature(
                context,
                Icons.build_outlined,
                'Services & Maintenance',
                'Track asset upkeep',
                isDark
                    ? LifeFlowPalette.darkPurple
                    : LifeFlowPalette.lightPrimary,
              ),
              const SizedBox(height: 12),
              _buildFeature(
                context,
                Icons.repeat,
                'Recurring Transactions',
                'Automate regular expenses',
                isDark
                    ? LifeFlowPalette.darkSuccess
                    : LifeFlowPalette.lightSuccess,
              ),
              const SizedBox(height: 24),
              Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: primary.withOpacity(0.08),
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(
                    color: primary.withOpacity(0.2),
                    width: 1.5,
                  ),
                ),
                child: Row(
                  children: [
                    Icon(Icons.lightbulb_outline, color: primary, size: 24),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Text(
                        'Tap "View Tutorial" below to learn how to use each feature!',
                        style: Theme.of(
                          context,
                        ).textTheme.bodyMedium?.copyWith(height: 1.4),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () {
              Navigator.pop(context);
              Navigator.push(
                context,
                MaterialPageRoute(builder: (context) => const HelpScreen()),
              );
            },
            style: TextButton.styleFrom(
              padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 12),
            ),
            child: const Text('View Tutorial', style: TextStyle(fontSize: 15)),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context),
            style: FilledButton.styleFrom(
              padding: const EdgeInsets.symmetric(horizontal: 32, vertical: 12),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(12),
              ),
            ),
            child: const Text(
              'Get Started',
              style: TextStyle(fontSize: 15, fontWeight: FontWeight.w600),
            ),
          ),
        ],
        actionsPadding: const EdgeInsets.fromLTRB(24, 0, 24, 20),
      ),
    );
  }

  static Widget _buildFeature(
    BuildContext context,
    IconData icon,
    String title,
    String subtitle,
    Color accentColor,
  ) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Theme.of(context).colorScheme.surface,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: Theme.of(context).dividerColor, width: 1),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 44,
            height: 44,
            decoration: BoxDecoration(
              color: accentColor.withOpacity(0.12),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Icon(icon, size: 22, color: accentColor),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: Theme.of(
                    context,
                  ).textTheme.titleSmall?.copyWith(fontWeight: FontWeight.w600),
                ),
                const SizedBox(height: 3),
                Text(
                  subtitle,
                  style: Theme.of(context).textTheme.bodySmall?.copyWith(
                    color: Theme.of(
                      context,
                    ).textTheme.bodySmall?.color?.withOpacity(0.7),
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
