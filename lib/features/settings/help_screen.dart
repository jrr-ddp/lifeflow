import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';

/// Help & Support screen with comprehensive user guide
/// File: lib/features/settings/help_screen.dart
class HelpScreen extends StatelessWidget {
  const HelpScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Help & Support')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          // Quick Start
          _buildSection(
            context,
            title: '🚀 Quick Start',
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

          const Divider(height: 32),

          // Money Management
          _buildSection(
            context,
            title: '💰 Money Management',
            items: [
              _HelpItem(
                icon: Icons.attach_money,
                title: 'Adding Transactions',
                description:
                    'Go to Money tab → tap + → select Income or Expense → fill details → Save',
              ),
              _HelpItem(
                icon: Icons.bolt,
                title: '⚡ Quick Add (Time Saver!)',
                description:
                    'Repeat recent transactions with 1 tap! See "Quick Add" section at top of Expenses/Income tabs. Tap + on any recent transaction to duplicate it instantly. Saves 80% of time!',
              ),
              _HelpItem(
                icon: Icons.copy,
                title: '📋 Copy Transaction',
                description:
                    'Tap any transaction → tap Copy button → form opens pre-filled → adjust if needed → Save. Perfect for similar purchases or regular expenses.',
              ),
              _HelpItem(
                icon: Icons.calendar_today,
                title: '📅 Smart Date Picker',
                description:
                    'Use Today/Yesterday buttons for quick date selection instead of opening calendar. Saves 70% of time!',
              ),
              _HelpItem(
                icon: Icons.star,
                title: '⭐ Favorite Categories',
                description:
                    'Go to Settings → Manage Categories → tap star on your most-used categories. Favorites appear at top of lists for faster access.',
              ),
              _HelpItem(
                icon: Icons.category,
                title: 'Categories',
                description:
                    'Organize transactions by category. Customize in Settings → Manage Categories.',
              ),
              _HelpItem(
                icon: Icons.bar_chart,
                title: 'Reports',
                description:
                    'View spending patterns with pie charts and monthly trends in the Reports tab.',
              ),
              _HelpItem(
                icon: Icons.repeat,
                title: 'Recurring Transactions',
                description:
                    'Automate regular income/expenses like salary or groceries. Set up in Money → Recurring tab.',
              ),
            ],
          ),

          const Divider(height: 32),

          // Bills & Payments
          _buildSection(
            context,
            title: '📄 Bills & Payments',
            items: [
              _HelpItem(
                icon: Icons.receipt,
                title: 'Adding Bills',
                description:
                    'Tap + in Bills tab → enter name, amount, due date, and recurrence → Save',
              ),
              _HelpItem(
                icon: Icons.check_circle,
                title: 'Marking as Paid',
                description:
                    'Tap the Pay button on any bill, or tap the bill and select Mark Paid.',
              ),
              _HelpItem(
                icon: Icons.notifications,
                title: 'Bill Reminders',
                description:
                    'Get notified 3 days, 1 day, and on the due date. Enable in Settings.',
              ),
              _HelpItem(
                icon: Icons.replay,
                title: 'Unpaying Bills',
                description:
                    'In Paid tab, tap a bill → Mark as Unpaid to restore it to pending.',
              ),
            ],
          ),

          const Divider(height: 32),

          // Tasks
          _buildSection(
            context,
            title: '📋 Tasks',
            items: [
              _HelpItem(
                icon: Icons.add_task,
                title: 'Creating Tasks',
                description:
                    'Add tasks with title, description, due date, and priority. Set reminders.',
              ),
              _HelpItem(
                icon: Icons.warning,
                title: 'Overdue Tasks',
                description:
                    'Tasks past their due date appear in the Overdue tab with red indicators.',
              ),
              _HelpItem(
                icon: Icons.check_box,
                title: 'Completing Tasks',
                description:
                    'Tap the checkbox on any task to mark it complete. Undo anytime.',
              ),
            ],
          ),

          const Divider(height: 32),

          // Services
          _buildSection(
            context,
            title: '🔧 Services & Assets',
            items: [
              _HelpItem(
                icon: Icons.build,
                title: 'Tracking Services',
                description:
                    'Log maintenance for cars, AC units, appliances, and subscriptions.',
              ),
              _HelpItem(
                icon: Icons.schedule,
                title: 'Service Intervals',
                description:
                    'Set how often services are needed (e.g., every 3 months, yearly).',
              ),
              _HelpItem(
                icon: Icons.alarm,
                title: 'Service Reminders',
                description:
                    'Get notified 7 days, 3 days, and on the service due date.',
              ),
            ],
          ),

          const Divider(height: 32),

          // Tips & Best Practices
          _buildSection(
            context,
            title: '💡 Tips & Best Practices',
            items: [
              _HelpItem(
                icon: Icons.calendar_today,
                title: 'Record Daily',
                description:
                    'Log transactions as they happen to keep accurate records.',
              ),
              _HelpItem(
                icon: Icons.bolt,
                title: 'Use Quick Add',
                description:
                    'Save 80% of time by using Quick Add for repeated transactions like coffee, groceries, or fuel.',
              ),
              _HelpItem(
                icon: Icons.star,
                title: 'Favorite Your Top Categories',
                description:
                    'Star your 3 most-used categories (e.g., Food, Transport, Salary) for instant access.',
              ),
              _HelpItem(
                icon: Icons.note,
                title: 'Add Notes',
                description:
                    'Include notes on transactions to remember what they were for.',
              ),
              _HelpItem(
                icon: Icons.trending_up,
                title: 'Check Reports Weekly',
                description:
                    'Review your spending patterns weekly to stay aware.',
              ),
              _HelpItem(
                icon: Icons.dark_mode,
                title: 'Use Dark Mode',
                description:
                    'Enable dark mode in Settings to save battery and reduce eye strain.',
              ),
            ],
          ),

          const Divider(height: 32),

          // Troubleshooting
          _buildSection(
            context,
            title: '🔧 Troubleshooting',
            items: [
              _HelpItem(
                icon: Icons.notifications_off,
                title: 'Notifications Not Working?',
                description:
                    'Check Settings → Notifications and ensure the app has permission.',
              ),
              _HelpItem(
                icon: Icons.delete,
                title: 'Can\'t Delete Category?',
                description:
                    'Only custom categories can be deleted. Default categories are protected.',
              ),
              _HelpItem(
                icon: Icons.refresh,
                title: 'App Running Slow?',
                description:
                    'Try closing and reopening the app. Clear old completed tasks.',
              ),
            ],
          ),

          const SizedBox(height: 32),

          // Contact Support
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    '📧 Need More Help?',
                    style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                  ),
                  const SizedBox(height: 12),
                  RichText(
                    text: TextSpan(
                      style: const TextStyle(
                        fontSize: 14,
                        color: Colors.blueGrey,
                      ),
                      children: [
                        const TextSpan(text: 'Contact us at: '),
                        TextSpan(
                          text: 'jrr_ddp@yahoo.com',
                          style: const TextStyle(
                            color: Colors.blue,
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
                      style: const TextStyle(
                        fontSize: 14,
                        color: Colors.blueGrey,
                      ),
                      children: [
                        const TextSpan(text: 'Visit: '),
                        TextSpan(
                          text: 'https://watermelontech.netlify.app/',
                          style: const TextStyle(
                            color: Colors.blue,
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
                      const Text(
                        'Version 1.0 [Pilot]',
                        style: TextStyle(fontSize: 12, color: Colors.grey),
                      ),
                      const Spacer(),
                      TextButton(
                        onPressed: () async {
                          final Uri emailUri = Uri(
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

          const SizedBox(height: 32),
        ],
      ),
    );
  }

  Widget _buildSection(
    BuildContext context, {
    required String title,
    required List<_HelpItem> items,
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.only(bottom: 12),
          child: Text(
            title,
            style: const TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
          ),
        ),
        ...items.map((item) => _buildHelpItem(context, item)),
      ],
    );
  }

  Widget _buildHelpItem(BuildContext context, _HelpItem item) {
    return Card(
      margin: const EdgeInsets.only(bottom: 8),
      child: ExpansionTile(
        leading: Icon(item.icon, color: Theme.of(context).colorScheme.primary),
        title: Text(
          item.title,
          style: const TextStyle(fontWeight: FontWeight.w600),
        ),
        children: [
          Padding(
            padding: const EdgeInsets.all(16),
            child: Text(
              item.description,
              style: const TextStyle(fontSize: 14, height: 1.5),
            ),
          ),
        ],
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
