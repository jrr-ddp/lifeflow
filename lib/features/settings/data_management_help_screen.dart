import 'package:flutter/material.dart';

import '../../app/theme/lifeflow_theme.dart';
import '../../core/widgets/motion.dart';

class DataManagementHelpScreen extends StatelessWidget {
  const DataManagementHelpScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;

    return Scaffold(
      backgroundColor: LifeFlowScreenTheme.services(context).body,
      appBar: AppBar(
        backgroundColor: LifeFlowScreenTheme.services(context).header,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        scrolledUnderElevation: 0,
        title: const Text('Data Management Help'),
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: staggeredEntrances(firstStyle: EntranceStyle.flip, [
          // ══════════════════════════════════════════════════════════════
          // INTRO
          // ══════════════════════════════════════════════════════════════
          _HelpCard(
            isDark: isDark,
            icon: Icons.info_outline,
            iconColor: Colors.blue,
            title: 'Understanding Your Options',
            content: const Text(
              'LifeFlow offers different tools for different purposes. Choose the right one based on what you need to do.',
              style: TextStyle(fontSize: 15),
            ),
          ),

          const SizedBox(height: 24),

          // ══════════════════════════════════════════════════════════════
          // QUICK REFERENCE
          // ══════════════════════════════════════════════════════════════
          Text(
            '🎯 Quick Reference',
            style: theme.textTheme.titleMedium?.copyWith(
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: 12),

          _QuickReferenceCard(
            isDark: isDark,
            scenario: 'I\'m getting a new phone',
            solution: 'Use: Create Backup → Restore Backup',
            icon: Icons.phone_android,
            color: Colors.blue,
          ),
          const SizedBox(height: 8),

          _QuickReferenceCard(
            isDark: isDark,
            scenario: 'I need data in Excel',
            solution: 'Use: Export Data (CSV)',
            icon: Icons.table_chart,
            color: Colors.green,
          ),
          const SizedBox(height: 8),

          _QuickReferenceCard(
            isDark: isDark,
            scenario: 'I want to analyze all my data',
            solution: 'Use: Export All Data (ZIP)',
            icon: Icons.analytics,
            color: Colors.teal,
          ),

          const SizedBox(height: 32),

          // ══════════════════════════════════════════════════════════════
          // DETAILED EXPLANATIONS
          // ══════════════════════════════════════════════════════════════
          Text(
            '📚 Detailed Explanations',
            style: theme.textTheme.titleMedium?.copyWith(
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: 16),

          // BACKUP/RESTORE (RECOMMENDED)
          _FeatureCard(
            isDark: isDark,
            icon: Icons.backup,
            iconColor: Colors.blue,
            title: 'Create Backup',
            badge: '⭐ RECOMMENDED',
            badgeColor: Colors.amber,
            description: 'Perfect for device migration and data safety.',
            features: const [
              '✅ 100% accurate restore',
              '✅ Preserves all data & settings',
              '✅ Includes payment history',
              '✅ Keeps task completion status',
              '✅ Maintains UI preferences',
              '✅ Preserves all dates & times',
            ],
            bestFor: 'Moving to a new device, creating safety backups',
            fileFormat: '.json (LifeFlow backup file)',
          ),

          const SizedBox(height: 16),

          _FeatureCard(
            isDark: isDark,
            icon: Icons.restore,
            iconColor: Colors.orange,
            title: 'Restore Backup',
            badge: '⭐ RECOMMENDED',
            badgeColor: Colors.amber,
            description: '100% accurate restore from backup files.',
            features: const [
              '✅ Restores everything perfectly',
              '✅ Two modes: Merge or Replace All',
              '✅ Preview before restoring',
              '✅ Shows exactly what will be restored',
            ],
            bestFor: 'Restoring from device migration or backup',
            fileFormat: '.json (LifeFlow backup file)',
          ),

          const SizedBox(height: 24),
          const Divider(),
          const SizedBox(height: 24),

          // CSV EXPORT/IMPORT
          _FeatureCard(
            isDark: isDark,
            icon: Icons.upload_file,
            iconColor: Colors.green,
            title: 'Export Data (CSV)',
            description: 'Export selected modules to CSV for Excel analysis.',
            features: const [
              '✅ Choose which modules to export',
              '✅ Compatible with Excel & Google Sheets',
              '✅ Easy to analyze and visualize',
              '✅ Can be imported to other apps',
            ],
            limitations: const [
              '⚠️ May not preserve some details',
              '⚠️ Not for device migration',
            ],
            bestFor:
                'Excel analysis, data visualization, sharing specific data',
            fileFormat: 'Individual .csv files',
          ),

          const SizedBox(height: 16),

          _FeatureCard(
            isDark: isDark,
            icon: Icons.folder_zip,
            iconColor: Colors.teal,
            title: 'Export All Data (ZIP)',
            description: 'Export all modules to a single ZIP file.',
            features: const [
              '✅ All data in one convenient file',
              '✅ Perfect for Excel analysis',
              '✅ Easy to share',
              '✅ Organized in separate CSV files',
            ],
            limitations: const [
              '⚠️ May not preserve some details',
              '⚠️ Not for device migration',
            ],
            bestFor: 'Complete Excel analysis, sharing all data',
            fileFormat: '.zip containing multiple .csv files',
          ),

          const SizedBox(height: 16),

          _FeatureCard(
            isDark: isDark,
            icon: Icons.file_upload,
            iconColor: Colors.purple,
            title: 'Import CSV (Advanced)',
            badge: '⚠️ ADVANCED',
            badgeColor: Colors.orange,
            description: 'Import data from CSV files exported from Excel.',
            features: const [
              '✅ Import from Excel/Google Sheets',
              '✅ Supports multiple file formats',
              '✅ Useful for data migration from other apps',
              '✅ Checks against existing data first, so importing the same file twice will not create duplicates',
              '✅ Accounts and Transfers included in a ZIP import',
            ],
            limitations: const [
              '❌ Does NOT preserve payment history',
              '❌ Does NOT preserve favorites',
              '❌ Does NOT preserve personal/business scope',
              '❌ May lose some date/time details',
            ],
            bestFor: 'Importing from other apps or Excel sheets',
            fileFormat: '.csv or .zip files',
            warning: '⚠️ For device migration, use Restore Backup instead!',
          ),

          const SizedBox(height: 32),

          // ══════════════════════════════════════════════════════════════
          // COMPARISON TABLE
          // ══════════════════════════════════════════════════════════════
          Text(
            '📊 Feature Comparison',
            style: theme.textTheme.titleMedium?.copyWith(
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: 16),

          _ComparisonTable(isDark: isDark),

          const SizedBox(height: 32),

          // ══════════════════════════════════════════════════════════════
          // TIPS
          // ══════════════════════════════════════════════════════════════
          _HelpCard(
            isDark: isDark,
            icon: Icons.lightbulb_outline,
            iconColor: Colors.amber,
            title: '💡 Pro Tips',
            content: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                _TipItem('Create regular backups to protect your data'),
                _TipItem('Use CSV export for monthly analysis in Excel'),
                _TipItem('Before device migration, create a backup first'),
                _TipItem('Test restore on new device before wiping old device'),
                _TipItem(
                  'CSV is great for sharing data, Backup is great for moving data',
                ),
              ],
            ),
          ),

          const SizedBox(height: 16),

          // ══════════════════════════════════════════════════════════════
          // FAQ
          // ══════════════════════════════════════════════════════════════
          _HelpCard(
            isDark: isDark,
            icon: Icons.help_outline,
            iconColor: Colors.blue,
            title: '❓ Frequently Asked Questions',
            content: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                _FAQItem(
                  question: 'Which should I use for a new phone?',
                  answer:
                      'Always use Create Backup → Restore Backup. It preserves everything perfectly.',
                ),
                const SizedBox(height: 12),
                _FAQItem(
                  question: 'Can I edit CSV files in Excel?',
                  answer:
                      'Yes! That\'s what CSV export is designed for. Edit in Excel and import back.',
                ),
                const SizedBox(height: 12),
                _FAQItem(
                  question: 'Why is CSV import showing a warning?',
                  answer:
                      'CSV format cannot store all details. For perfect restore, use Backup/Restore instead.',
                ),
                const SizedBox(height: 12),
                _FAQItem(
                  question: 'What\'s the difference between Merge and Replace?',
                  answer:
                      'Merge adds backup data on top of what you already have — it checks each record against your existing data first, so restoring the same backup twice will not create duplicates. Replace deletes everything first, then restores from the backup. Before deleting, LifeFlow checks the file and saves a safety copy; if the restore fails, your previous data is put back automatically.',
                ),
                const SizedBox(height: 12),
                _FAQItem(
                  question:
                      'Some transactions appear twice. How do I clean them up?',
                  answer:
                      'Open Settings → Find duplicates. It groups transactions with the same day, amount, category and note. Copies without an account and extra auto-generated entries are ticked for you; identical purchases you entered yourself are left unticked, because two coffees on the same day can be real. Check each group, then tap Remove. Nothing is deleted until you confirm. Recurring rules also never create the same entry twice on one day.',
                ),
              ],
            ),
          ),

          const SizedBox(height: 32),
        ]),
      ),
    );
  }
}

// ══════════════════════════════════════════════════════════════════════════
// HELPER WIDGETS
// ══════════════════════════════════════════════════════════════════════════

class _HelpCard extends StatelessWidget {
  final bool isDark;
  final IconData icon;
  final Color iconColor;
  final String title;
  final Widget content;

  const _HelpCard({
    required this.isDark,
    required this.icon,
    required this.iconColor,
    required this.title,
    required this.content,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: LifeFlowScreenTheme.services(context).card,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: Theme.of(context).dividerColor),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(icon, color: iconColor, size: 24),
              const SizedBox(width: 12),
              Expanded(
                child: Text(
                  title,
                  style: const TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          content,
        ],
      ),
    );
  }
}

class _QuickReferenceCard extends StatelessWidget {
  final bool isDark;
  final String scenario;
  final String solution;
  final IconData icon;
  final Color color;

  const _QuickReferenceCard({
    required this.isDark,
    required this.scenario,
    required this.solution,
    required this.icon,
    required this.color,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: LifeFlowScreenTheme.services(context).card,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: Theme.of(context).dividerColor),
      ),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(8),
            decoration: BoxDecoration(
              color: color.withValues(alpha: 0.1),
              borderRadius: BorderRadius.circular(8),
            ),
            child: Icon(icon, color: color, size: 20),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  scenario,
                  style: const TextStyle(fontSize: 13, color: Colors.grey),
                ),
                const SizedBox(height: 2),
                Text(
                  solution,
                  style: const TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w600,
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

class _FeatureCard extends StatelessWidget {
  final bool isDark;
  final IconData icon;
  final Color iconColor;
  final String title;
  final String? badge;
  final Color? badgeColor;
  final String description;
  final List<String> features;
  final List<String>? limitations;
  final String bestFor;
  final String fileFormat;
  final String? warning;

  const _FeatureCard({
    required this.isDark,
    required this.icon,
    required this.iconColor,
    required this.title,
    this.badge,
    this.badgeColor,
    required this.description,
    required this.features,
    this.limitations,
    required this.bestFor,
    required this.fileFormat,
    this.warning,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: LifeFlowScreenTheme.services(context).card,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: Theme.of(context).dividerColor),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: iconColor.withValues(alpha: 0.1),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Icon(icon, color: iconColor, size: 22),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      style: const TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    if (badge != null) ...[
                      const SizedBox(height: 4),
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 8,
                          vertical: 2,
                        ),
                        decoration: BoxDecoration(
                          color: (badgeColor ?? Colors.blue).withValues(
                            alpha: 0.1,
                          ),
                          borderRadius: BorderRadius.circular(4),
                        ),
                        child: Text(
                          badge!,
                          style: TextStyle(
                            fontSize: 10,
                            fontWeight: FontWeight.bold,
                            color: badgeColor ?? Colors.blue,
                          ),
                        ),
                      ),
                    ],
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Text(description, style: const TextStyle(fontSize: 14)),
          const SizedBox(height: 12),
          ...features.map(
            (f) => Padding(
              padding: const EdgeInsets.only(bottom: 4),
              child: Text(f, style: const TextStyle(fontSize: 13)),
            ),
          ),
          if (limitations != null) ...[
            const SizedBox(height: 8),
            ...limitations!.map(
              (l) => Padding(
                padding: const EdgeInsets.only(bottom: 4),
                child: Text(l, style: const TextStyle(fontSize: 13)),
              ),
            ),
          ],
          const SizedBox(height: 12),
          Container(
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(
              color: Colors.blue.withValues(alpha: 0.05),
              borderRadius: BorderRadius.circular(8),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    const Icon(Icons.flag, size: 14, color: Colors.blue),
                    const SizedBox(width: 6),
                    const Text(
                      'Best for:',
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 4),
                Text(bestFor, style: const TextStyle(fontSize: 12)),
                const SizedBox(height: 8),
                Row(
                  children: [
                    const Icon(Icons.description, size: 14, color: Colors.grey),
                    const SizedBox(width: 6),
                    const Text(
                      'Format:',
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 4),
                Text(fileFormat, style: const TextStyle(fontSize: 12)),
              ],
            ),
          ),
          if (warning != null) ...[
            const SizedBox(height: 12),
            Container(
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(
                color: Colors.orange.withValues(alpha: 0.1),
                borderRadius: BorderRadius.circular(8),
                border: Border.all(color: Colors.orange.withValues(alpha: 0.3)),
              ),
              child: Row(
                children: [
                  const Icon(
                    Icons.warning_amber,
                    size: 18,
                    color: Colors.orange,
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      warning!,
                      style: const TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class _ComparisonTable extends StatelessWidget {
  final bool isDark;

  const _ComparisonTable({required this.isDark});

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: LifeFlowScreenTheme.services(context).card,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: Theme.of(context).dividerColor),
      ),
      child: Column(
        children: [
          _ComparisonRow(
            isDark: isDark,
            feature: 'Feature',
            backup: 'Backup',
            csv: 'CSV',
            isHeader: true,
          ),
          _ComparisonRow(
            isDark: isDark,
            feature: '100% Accurate',
            backup: '✅',
            csv: '⚠️',
          ),
          _ComparisonRow(
            isDark: isDark,
            feature: 'Payment History',
            backup: '✅',
            csv: '❌',
          ),
          _ComparisonRow(
            isDark: isDark,
            feature: 'Task Completion Status',
            backup: '✅',
            csv: '✅',
          ),
          _ComparisonRow(
            isDark: isDark,
            feature: 'Excel Compatible',
            backup: '❌',
            csv: '✅',
          ),
          _ComparisonRow(
            isDark: isDark,
            feature: 'Device Migration',
            backup: '✅',
            csv: '❌',
          ),
          _ComparisonRow(
            isDark: isDark,
            feature: 'Data Analysis',
            backup: '❌',
            csv: '✅',
          ),
        ],
      ),
    );
  }
}

class _ComparisonRow extends StatelessWidget {
  final bool isDark;
  final String feature;
  final String backup;
  final String csv;
  final bool isHeader;

  const _ComparisonRow({
    required this.isDark,
    required this.feature,
    required this.backup,
    required this.csv,
    this.isHeader = false,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      decoration: BoxDecoration(
        color: isHeader
            ? (isDark ? Colors.grey[800] : Colors.grey[100])
            : Colors.transparent,
        border: Border(
          bottom: BorderSide(color: Theme.of(context).dividerColor),
        ),
      ),
      child: Row(
        children: [
          Expanded(
            flex: 2,
            child: Text(
              feature,
              style: TextStyle(
                fontSize: 13,
                fontWeight: isHeader ? FontWeight.bold : FontWeight.normal,
              ),
            ),
          ),
          Expanded(
            child: Text(
              backup,
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: 13,
                fontWeight: isHeader ? FontWeight.bold : FontWeight.normal,
              ),
            ),
          ),
          Expanded(
            child: Text(
              csv,
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: 13,
                fontWeight: isHeader ? FontWeight.bold : FontWeight.normal,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _TipItem extends StatelessWidget {
  final String text;

  const _TipItem(this.text);

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text('• ', style: TextStyle(fontSize: 16)),
          Expanded(child: Text(text, style: const TextStyle(fontSize: 14))),
        ],
      ),
    );
  }
}

class _FAQItem extends StatelessWidget {
  final String question;
  final String answer;

  const _FAQItem({required this.question, required this.answer});

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Q: $question',
          style: const TextStyle(fontSize: 14, fontWeight: FontWeight.bold),
        ),
        const SizedBox(height: 4),
        Text('A: $answer', style: const TextStyle(fontSize: 13)),
      ],
    );
  }
}
