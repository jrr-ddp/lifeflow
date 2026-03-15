import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:lifeflow/app/theme/lifeflow_theme.dart';

class HelpScreen extends StatelessWidget {
  const HelpScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final colors = LifeFlowScreenTheme.services(context);
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final primary = Theme.of(context).colorScheme.primary;

    return Scaffold(
      backgroundColor: colors.body,
      appBar: AppBar(
        backgroundColor: colors.header,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        scrolledUnderElevation: 0,
        title: const Text('Help & Support'),
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          _HelpSectionCard(
            title: '🚀 Quick Start',
            colors: colors,
            isDark: isDark,
            items: [
              _HelpItem(
                icon: Icons.dashboard,
                title: 'Dashboard',
                description:
                    'Your central hub showing income, expenses, upcoming bills, tasks, and services.',
              ),
              _HelpItem(
                icon: Icons.add_circle,
                title: 'Adding Items',
                description:
                    'Tap the + button to add transactions, bills, tasks, or services from any screen.',
              ),
              _HelpItem(
                icon: Icons.lock,
                title: 'App Security',
                description:
                    'Enable PIN or biometric lock in Settings → Security to protect your data.',
              ),
            ],
          ),
          const SizedBox(height: 16),

          _HelpSectionCard(
            title: '🎉 What\'s New in v1.0',
            colors: colors,
            isDark: isDark,
            items: [
              _HelpItem(
                icon: Icons.bolt,
                title: 'Quick Add Feature',
                description:
                    'Repeat recent transactions with one tap. See Quick Add sections at the top of Money tabs.',
              ),
              _HelpItem(
                icon: Icons.copy,
                title: 'Copy Transactions',
                description:
                    'Duplicate any transaction with pre-filled data for faster entry.',
              ),
              _HelpItem(
                icon: Icons.file_download_outlined,
                title: 'Data Export',
                description:
                    'Export your data as CSV files with flexible filtering options.',
              ),
              _HelpItem(
                icon: Icons.repeat,
                title: 'Recurring Transactions',
                description:
                    'Automate regular income and expenses like salary or rent.',
              ),
            ],
          ),
          const SizedBox(height: 16),
          _HelpSectionCard(
            title: '💰 Money Management',
            colors: colors,
            isDark: isDark,
            items: [
              _HelpItem(
                icon: Icons.attach_money,
                title: 'Adding Transactions',
                description:
                    'Go to Money tab → tap + → select Income or Expense → fill details → Save.',
              ),
              _HelpItem(
                icon: Icons.bolt,
                title: 'Quick Add (Time Saver)',
                description:
                    'Repeat recent transactions with 1 tap. See the Quick Add section at the top of Expenses and Income tabs. Tap + on any recent transaction to duplicate it quickly.',
              ),
              _HelpItem(
                icon: Icons.copy,
                title: 'Copy Transaction',
                description:
                    'Tap any transaction → tap Copy → the form opens pre-filled → adjust if needed → Save.',
              ),
              _HelpItem(
                icon: Icons.calendar_today,
                title: 'Smart Date Picker',
                description:
                    'Use Today and Yesterday buttons for faster date selection instead of opening the calendar every time.',
              ),
              _HelpItem(
                icon: Icons.star,
                title: 'Favorite Categories',
                description:
                    'Go to Settings → Manage Categories → tap star on your most-used categories. Favorites appear at the top for faster access.',
              ),
              _HelpItem(
                icon: Icons.category,
                title: 'Categories',
                description:
                    'Organize transactions by category. You can customize them in Settings → Manage Categories.',
              ),
              _HelpItem(
                icon: Icons.bar_chart,
                title: 'Reports',
                description:
                    'View spending patterns, summaries, and trends in the Reports tab.',
              ),
              _HelpItem(
                icon: Icons.repeat,
                title: 'Recurring Transactions',
                description:
                    'Automate regular income and expense entries like salary or subscriptions in Money → Recurring.',
              ),
            ],
          ),
          const SizedBox(height: 16),

          _HelpSectionCard(
            title: '📄 Bills & Payments',
            colors: colors,
            isDark: isDark,
            items: [
              _HelpItem(
                icon: Icons.receipt,
                title: 'Adding Bills',
                description:
                    'Tap + in Bills → enter name, amount, due date, and recurrence → Save.',
              ),
              _HelpItem(
                icon: Icons.check_circle,
                title: 'Marking as Paid',
                description:
                    'Tap the Pay button on any bill, or open the bill and choose Mark Paid.',
              ),
              _HelpItem(
                icon: Icons.notifications,
                title: 'Bill Reminders',
                description:
                    'You can receive reminders for upcoming and overdue bills from Settings.',
              ),
              _HelpItem(
                icon: Icons.replay,
                title: 'Mark as Unpaid',
                description:
                    'In the Paid tab, open a bill and choose Mark as Unpaid to restore it.',
              ),
            ],
          ),
          const SizedBox(height: 16),

          _HelpSectionCard(
            title: '🔄 Understanding Bills vs Auto Transactions',
            colors: colors,
            isDark: isDark,
            items: [
              _HelpItem(
                icon: Icons.receipt_long,
                title: 'Bills & Reminders',
                description:
                    '• Track bills you need to pay\n'
                    '• Get reminders before due dates\n'
                    '• Mark as paid/unpaid\n'
                    '• Optionally create expense when paid\n\n'
                    '📌 Example: Rent, Internet, Credit Card',
              ),
              _HelpItem(
                icon: Icons.repeat,
                title: 'Auto Transactions (Recurring)',
                description:
                    '• Automatically create transactions\n'
                    '• Runs on schedule (daily/weekly/monthly)\n'
                    '• Perfect for predictable income/expenses\n'
                    '• No manual entry needed\n\n'
                    '📌 Example: Salary, Daily Coffee, Weekly Groceries',
              ),
              _HelpItem(
                icon: Icons.lightbulb_outline,
                title: 'Which Should I Use?',
                description:
                    '💡 Need to remember to PAY? → Use Bills\n'
                    '💡 Want auto-tracking? → Use Recurring\n'
                    '💡 Both work together perfectly!',
              ),
            ],
          ),
          const SizedBox(height: 16),

          _HelpSectionCard(
            title: '📋 Tasks',
            colors: colors,
            isDark: isDark,
            items: [
              _HelpItem(
                icon: Icons.add_task,
                title: 'Creating Tasks',
                description:
                    'Add tasks with title, description, due date, and priority.',
              ),
              _HelpItem(
                icon: Icons.warning,
                title: 'Overdue Tasks',
                description:
                    'Tasks past their due date appear in the Overdue tab with clear indicators.',
              ),
              _HelpItem(
                icon: Icons.check_box,
                title: 'Completing Tasks',
                description:
                    'Tap the checkbox on any task to mark it complete. You can undo it later.',
              ),
            ],
          ),
          const SizedBox(height: 16),

          _HelpSectionCard(
            title: '🔧 Services & Assets',
            colors: colors,
            isDark: isDark,
            items: [
              _HelpItem(
                icon: Icons.inventory_2_outlined,
                title: 'Assets First',
                description:
                    'Create an asset first, then add service records for that asset.',
              ),
              _HelpItem(
                icon: Icons.build,
                title: 'Tracking Services',
                description:
                    'Log maintenance for cars, AC units, appliances, office equipment, and more.',
              ),
              _HelpItem(
                icon: Icons.schedule,
                title: 'Service Intervals',
                description:
                    'Set recurring intervals such as monthly, quarterly, or yearly.',
              ),
              _HelpItem(
                icon: Icons.alarm,
                title: 'Service Reminders',
                description:
                    'Get notified when recurring services are due soon or overdue.',
              ),
            ],
          ),
          const SizedBox(height: 16),

          _HelpSectionCard(
            title: '💡 Tips & Best Practices',
            colors: colors,
            isDark: isDark,
            items: [
              _HelpItem(
                icon: Icons.calendar_today,
                title: 'Record Daily',
                description:
                    'Log transactions and updates regularly to keep your records accurate.',
              ),
              _HelpItem(
                icon: Icons.bolt,
                title: 'Use Quick Add',
                description:
                    'Quick Add is the fastest way to repeat frequent transactions like groceries, coffee, or fuel.',
              ),
              _HelpItem(
                icon: Icons.star,
                title: 'Favorite Your Top Categories',
                description:
                    'Keep your most-used categories starred for faster entry.',
              ),
              _HelpItem(
                icon: Icons.note,
                title: 'Add Notes',
                description:
                    'Use notes to remember details behind transactions, tasks, or services.',
              ),
              _HelpItem(
                icon: Icons.trending_up,
                title: 'Check Reports Weekly',
                description:
                    'A short weekly review helps you stay aware of patterns and spending.',
              ),
              _HelpItem(
                icon: Icons.file_download_outlined,
                title: 'Export Your Data',
                description:
                    'Settings → Data Management offers two export options: '
                    'Export All for quick ZIP backups with everything, or '
                    'Custom Export to choose specific data types (transactions, bills, tasks, services) '
                    'and date ranges (this month, this year, or custom dates). '
                    'All files are CSV format and can be opened in Excel or Google Sheets.',
              ),
              _HelpItem(
                icon: Icons.dark_mode,
                title: 'Use Dark Mode',
                description:
                    'Dark mode can reduce eye strain and improve night-time usability.',
              ),
            ],
          ),
          const SizedBox(height: 16),

          _HelpSectionCard(
            title: '🔧 Troubleshooting',
            colors: colors,
            isDark: isDark,
            items: [
              _HelpItem(
                icon: Icons.notifications_off,
                title: 'Notifications Not Working?',
                description:
                    'Check app notification permission and ensure reminders are enabled in Settings.',
              ),
              _HelpItem(
                icon: Icons.delete,
                title: 'Can’t Delete Category?',
                description:
                    'Only custom categories can be deleted. Default categories are protected.',
              ),
              _HelpItem(
                icon: Icons.refresh,
                title: 'App Running Slow?',
                description:
                    'Try reopening the app and cleaning up very old completed items if needed.',
              ),
            ],
          ),
          const SizedBox(height: 16),

          Container(
            decoration: BoxDecoration(
              color: colors.card,
              borderRadius: BorderRadius.circular(LifeFlowTheme.radius),
              border: Border.all(
                color: Theme.of(context).dividerColor,
                width: 1,
              ),
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withOpacity(isDark ? 0.12 : 0.03),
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
                    '📧 Need More Help?',
                    style: Theme.of(context).textTheme.titleMedium,
                  ),
                  const SizedBox(height: 12),
                  RichText(
                    text: TextSpan(
                      style: Theme.of(context).textTheme.bodyMedium,
                      children: [
                        const TextSpan(text: 'Contact us at: '),
                        TextSpan(
                          text: 'jrr_ddp@yahoo.com',
                          style: TextStyle(
                            color: primary,
                            decoration: TextDecoration.underline,
                          ),
                          recognizer: TapGestureRecognizer()
                            ..onTap = () async {
                              final emailUri = Uri(
                                scheme: 'mailto',
                                path: 'jrr_ddp@yahoo.com',
                              );
                              await launchUrl(emailUri);
                            },
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 8),
                  RichText(
                    text: TextSpan(
                      style: Theme.of(context).textTheme.bodyMedium,
                      children: [
                        const TextSpan(text: 'Visit: '),
                        TextSpan(
                          text: 'watermelontech.netlify.app',
                          style: TextStyle(
                            color: primary,
                            decoration: TextDecoration.underline,
                          ),
                          recognizer: TapGestureRecognizer()
                            ..onTap = () async {
                              final url = Uri.parse(
                                'https://watermelontech.netlify.app/',
                              );
                              await launchUrl(
                                url,
                                mode: LaunchMode.externalApplication,
                              );
                            },
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 16),
                  Row(
                    children: [
                      Text(
                        'Version 1.0 [Pilot]',
                        style: Theme.of(context).textTheme.bodySmall,
                      ),
                      const Spacer(),
                      TextButton(
                        onPressed: () async {
                          final emailUri = Uri(
                            scheme: 'mailto',
                            path: 'jrr_ddp@yahoo.com',
                            query:
                                'subject=LifeFlow App Feedback'
                                '&body=Hi Team,%0D%0A%0D%0A'
                                'I would like to share the following feedback:%0D%0A',
                          );
                          await launchUrl(emailUri);
                        },
                        child: const Text('Send Feedback'),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),

          const SizedBox(height: 24),
        ],
      ),
    );
  }
}

class _HelpSectionCard extends StatelessWidget {
  final String title;
  final List<_HelpItem> items;
  final LifeFlowScreenColors colors;
  final bool isDark;

  const _HelpSectionCard({
    required this.title,
    required this.items,
    required this.colors,
    required this.isDark,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: colors.card,
        borderRadius: BorderRadius.circular(LifeFlowTheme.radius),
        border: Border.all(color: Theme.of(context).dividerColor, width: 1),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(isDark ? 0.12 : 0.03),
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
            Text(title, style: Theme.of(context).textTheme.titleMedium),
            const SizedBox(height: 12),
            ...items.map((item) => _HelpExpansionTile(item: item)),
          ],
        ),
      ),
    );
  }
}

class _HelpExpansionTile extends StatelessWidget {
  final _HelpItem item;

  const _HelpExpansionTile({required this.item});

  @override
  Widget build(BuildContext context) {
    final primary = Theme.of(context).colorScheme.primary;

    return Container(
      margin: const EdgeInsets.only(bottom: 8),
      decoration: BoxDecoration(
        color: Theme.of(context).colorScheme.surface,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: Theme.of(context).dividerColor, width: 1),
      ),
      child: Theme(
        data: Theme.of(context).copyWith(
          dividerColor: Colors.transparent,
          splashColor: Colors.transparent,
          highlightColor: Colors.transparent,
        ),
        child: ExpansionTile(
          tilePadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 2),
          childrenPadding: const EdgeInsets.fromLTRB(14, 0, 14, 14),
          leading: Container(
            width: 40,
            height: 40,
            decoration: BoxDecoration(
              color: primary.withOpacity(0.12),
              borderRadius: BorderRadius.circular(14),
            ),
            child: Icon(item.icon, color: primary, size: 20),
          ),
          title: Text(
            item.title,
            style: Theme.of(context).textTheme.labelLarge,
          ),
          children: [
            Align(
              alignment: Alignment.centerLeft,
              child: Text(
                item.description,
                style: Theme.of(
                  context,
                ).textTheme.bodyMedium?.copyWith(height: 1.5),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _HelpItem {
  final IconData icon;
  final String title;
  final String description;

  _HelpItem({
    required this.icon,
    required this.title,
    required this.description,
  });
}
