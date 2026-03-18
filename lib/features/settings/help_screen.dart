import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:url_launcher/url_launcher.dart';

/// Help Screen with Data Management and Currency sections
class HelpScreen extends StatelessWidget {
  const HelpScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Help & Support')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          _buildWelcomeSection(),
          const SizedBox(height: 24),

          _buildSection(
            context,
            icon: Icons.account_balance_wallet,
            title: 'Money Management',
            items: [
              _HelpItem(
                question: 'How do I add a transaction?',
                answer:
                    'Tap the + button on the Money tab, select Income or Expense, enter the amount, choose a category, and save.',
              ),
              _HelpItem(
                question: 'Can I track both personal and business expenses?',
                answer:
                    'Yes! When adding a transaction, use the toggle to switch between Personal and Business scope.',
              ),
              _HelpItem(
                question: 'How do I view monthly reports?',
                answer:
                    'Go to the Money tab → Reports. You\'ll see charts showing expenses by category and monthly trends.',
              ),
            ],
          ),

          const SizedBox(height: 16),

          _buildSection(
            context,
            icon: Icons.receipt_long,
            title: 'Bills & Payments',
            items: [
              _HelpItem(
                question: 'How do bill reminders work?',
                answer:
                    'LifeFlow sends notifications 1 day before bills are due and on the due date. Enable notifications in Settings.',
              ),
              _HelpItem(
                question: 'What happens when I mark a bill as paid?',
                answer:
                    'The bill moves to "Paid" tab and the next due date is automatically calculated based on recurrence (monthly, yearly, etc.).',
              ),
              _HelpItem(
                question: 'Can I create a bill reminder for expenses?',
                answer:
                    'Yes! After marking a bill as paid, you can choose to automatically create an expense transaction.',
              ),
            ],
          ),

          const SizedBox(height: 16),

          _buildSection(
            context,
            icon: Icons.task_alt,
            title: 'Tasks',
            items: [
              _HelpItem(
                question: 'How do I create a task?',
                answer:
                    'Tap the + button on the Tasks tab, enter a title, optional description, set a due date, and choose priority.',
              ),
              _HelpItem(
                question: 'What are task priorities?',
                answer:
                    'Low (green), Medium (orange), and High (red). High priority tasks appear at the top of your list.',
              ),
            ],
          ),

          const SizedBox(height: 16),

          _buildSection(
            context,
            icon: Icons.build_circle,
            title: 'Services & Assets',
            items: [
              _HelpItem(
                question: 'What are assets?',
                answer:
                    'Assets are items you own that need maintenance: cars, home appliances, office equipment. Create an asset first, then add service records.',
              ),
              _HelpItem(
                question: 'How do service reminders work?',
                answer:
                    'Set an interval (e.g., every 90 days) and LifeFlow will remind you 7 days before service is due.',
              ),
              _HelpItem(
                question:
                    'What\'s the difference between one-time and recurring services?',
                answer:
                    'One-time services (like a repair) are completed once. Recurring services (like oil changes) repeat automatically based on your interval.',
              ),
            ],
          ),

          const SizedBox(height: 16),

          _buildSection(
            context,
            icon: Icons.repeat,
            title: 'Recurring Transactions',
            items: [
              _HelpItem(
                question: 'What are recurring transactions?',
                answer:
                    'Automatic income or expenses that repeat on a schedule (daily, weekly, monthly, etc.). Perfect for salary, rent, or subscriptions.',
              ),
              _HelpItem(
                question: 'When are recurring transactions created?',
                answer:
                    'LifeFlow automatically generates transactions based on your schedule. Check the Recurring tab to manage them.',
              ),
              _HelpItem(
                question: 'Can I pause a recurring transaction?',
                answer:
                    'Yes! Tap the transaction → Toggle "Active" switch. You can also set an end date.',
              ),
            ],
          ),

          const SizedBox(height: 16),

          // ══════════════════════════════════════════════════════════════
          // ✅ NEW: DATA MANAGEMENT SECTION
          // ══════════════════════════════════════════════════════════════
          _buildSection(
            context,
            icon: Icons.backup,
            iconColor: Colors.blue,
            title: 'Data Management',
            items: [
              _HelpItem(
                question:
                    'What\'s the difference between Backup and CSV Export?',
                answer: '''Create Backup (.json file):
• 100% accurate - preserves everything
• Best for: Device migration, full restore
• Includes: All data, settings, payment history, completion status

Export CSV (.csv file):
• For Excel analysis and data portability
• Best for: Data analysis, importing to other apps
• May not preserve: Payment history, task completion, some date details

💡 Recommendation: Use "Create Backup" for device changes. Use CSV for Excel work.''',
              ),
              _HelpItem(
                question: 'How do I backup my data?',
                answer: '''Step-by-step:
1. Go to Settings → Data Management
2. Tap "Create Backup"
3. Choose where to save (Google Drive, local storage)
4. Done! You'll get a .json file

💡 Tip: Create backups before major changes or monthly for safety.''',
              ),
              _HelpItem(
                question: 'How do I restore from backup?',
                answer: '''Step-by-step:
1. Settings → Data Management → "Restore Backup"
2. Select your .json backup file
3. Choose restore mode:
   • Merge: Add to existing data (keeps everything)
   • Replace: Delete existing data first (clean slate)
4. Review what will be restored
5. Tap "Restore" to complete

⚠️ Important: The app shows you exactly what will be restored before you confirm.''',
              ),
              _HelpItem(
                question: 'What are Backup Reminders?',
                answer: '''LifeFlow can remind you to create backups regularly:

Setup:
• Settings → Data Management → Backup Reminders
• Choose frequency: Weekly, Bi-weekly, or Monthly
• Get notified when it's time to backup

💡 Tip: Enable reminders and set to "Monthly" for peace of mind.''',
              ),
              _HelpItem(
                question: 'How do I export data to Excel?',
                answer: '''For specific modules:
1. Settings → "Export Data (CSV)"
2. Select modules (Transactions, Bills, Tasks, etc.)
3. Tap Export
4. Open in Excel, Google Sheets, or Numbers

For everything at once:
1. Settings → "Export All Data (ZIP)"
2. Get a ZIP file with all CSVs
3. Extract and analyze

💡 Use case: Monthly expense reports, tax preparation, data analysis.''',
              ),
              _HelpItem(
                question: 'Can I import CSV files?',
                answer: '''Yes, but with caution:

Settings → "Import CSV (Advanced)"

⚠️ Warning - CSV import may NOT preserve:
• Bill payment history
• Task completion status
• Category favorites
• Personal/Business scope
• Some date/time details

✅ Best Practice: For accurate data migration, use "Restore Backup" instead of CSV import.

💡 When to use CSV import: Moving data from other apps, bulk importing expenses from spreadsheets.''',
              ),
              _HelpItem(
                question: 'What if I lose my data?',
                answer: '''Prevention:
1. Enable Backup Reminders (Settings → Data Management)
2. Save backups to cloud storage (Google Drive, Dropbox)
3. Create backups before major changes

Recovery:
• If you have a .json backup → Restore Backup
• If you only have CSV files → Import CSV (less accurate)
• No backup → Unfortunately, local data cannot be recovered

💡 Pro Tip: Save your backup files to cloud storage so they're accessible from any device.''',
              ),
            ],
          ),

          const SizedBox(height: 16),

          // ══════════════════════════════════════════════════════════════
          // ✅ NEW: CURRENCY SECTION
          // ══════════════════════════════════════════════════════════════
          _buildSection(
            context,
            icon: Icons.attach_money,
            iconColor: Colors.green,
            title: 'Currency & Formatting',
            items: [
              _HelpItem(
                question: 'How do I change my currency?',
                answer: '''Step-by-step:
1. Go to Settings → Appearance
2. Tap on "Currency"
3. Search or select from popular currencies
4. Tap to confirm

💡 Your selection applies to all new transactions immediately.''',
              ),
              _HelpItem(
                question: 'Which currencies are supported?',
                answer: '''LifeFlow supports 16 major currencies:

Middle East:
• AED (UAE Dirham) د.إ
• SAR (Saudi Riyal) ر.س
• QAR (Qatari Riyal) ر.ق
• OMR (Omani Rial) ر.ع.
• KWD (Kuwaiti Dinar) د.ك

Asia:
• INR (Indian Rupee) ₹
• JPY (Japanese Yen) ¥
• CNY (Chinese Yuan) ¥
• SGD (Singapore Dollar) S\$
• HKD (Hong Kong Dollar) HK\$

Americas & Europe:
• USD (US Dollar) \$
• CAD (Canadian Dollar) C\$
• EUR (Euro) €
• GBP (British Pound) £
• CHF (Swiss Franc) Fr
• AUD (Australian Dollar) A\$

💡 Can't find your currency? LifeFlow focuses on the most commonly used currencies. You can still enter amounts manually.''',
              ),
              _HelpItem(
                question:
                    'What happens to my existing transactions when I change currency?',
                answer: '''Important to understand:

• Existing transactions keep their original currency
  Example: Old transactions stay as "AED 100"

• New transactions use the new currency
  Example: New transactions will be "₹ 100"

• Your data is safe - Changing currency doesn't convert or delete anything

💡 Best Practice: If you need all transactions in one currency, set it before adding data. For multi-currency tracking, this works perfectly!''',
              ),
              _HelpItem(
                question: 'How does currency formatting work?',
                answer: '''LifeFlow uses locale-specific formatting:

US/UK Style (AED, USD, GBP, INR):
• 1,234.56 (comma separator, period decimal)

European Style (EUR):
• 1.234,56 (period separator, comma decimal)

Japan (JPY):
• 1,235 (no decimals - yen doesn't use cents)

Middle East (OMR, KWD):
• 1,234.567 (3 decimal places)

🎨 The app automatically formats amounts based on your selected currency!''',
              ),
              _HelpItem(
                question: 'Can I use multiple currencies?',
                answer: '''Not in one transaction, but you can:

1. Track different currencies in different transactions
2. Each transaction stores its currency
3. Switch currency anytime in Settings
4. View reports per currency

💡 Use case: If you travel or work internationally, you can add expenses in the local currency by switching before adding the transaction.''',
              ),
              _HelpItem(
                question: 'Why doesn\'t LifeFlow convert between currencies?',
                answer: '''By design for accuracy:

• Exchange rates change daily
• Offline-first app (works without internet)
• Avoids confusion from auto-conversion
• You know the exact amount you paid

💡 Alternative: Use a currency converter before entering the amount, then add it in your preferred currency.''',
              ),
              _HelpItem(
                question: 'What\'s that symbol in my currency cards?',
                answer: '''You might see:

• د.إ for AED (UAE Dirham) - Shows as an icon
• ₹ for INR (Indian Rupee) - Native symbol
• \$ for USD - Standard symbol
• € for EUR - Standard symbol

💡 LifeFlow uses authentic currency symbols for a professional, native feel in each region.''',
              ),
            ],
          ),

          const SizedBox(height: 16),

          _buildSection(
            context,
            icon: Icons.settings,
            title: 'Settings & Customization',
            items: [
              _HelpItem(
                question: 'How do I enable dark mode?',
                answer:
                    'Settings → Appearance → Theme. Choose Light, Dark, or System Default.',
              ),
              _HelpItem(
                question: 'Can I customize categories?',
                answer:
                    'Yes! Settings → Manage Categories. Add custom categories with your own icons and colors.',
              ),
              _HelpItem(
                question: 'How do I change my PIN?',
                answer:
                    'Settings → Security → Change PIN. Enter your current PIN, then set a new one.',
              ),
            ],
          ),

          const SizedBox(height: 24),

          _buildContactSection(context),

          const SizedBox(height: 24),
        ],
      ),
    );
  }

  Widget _buildWelcomeSection() {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [
            Color.fromARGB(255, 100, 170, 228),
            Color.fromARGB(255, 112, 172, 233),
          ],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(16),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: Colors.white.withOpacity(0.2),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: const Icon(
                  Icons.help_outline,
                  color: Colors.white,
                  size: 32,
                ),
              ),
              const SizedBox(width: 16),
              const Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Welcome to LifeFlow',
                      style: TextStyle(
                        color: Colors.white,
                        fontSize: 20,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    SizedBox(height: 4),
                    Text(
                      'Your complete financial companion',
                      style: TextStyle(color: Colors.white70, fontSize: 14),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          const Text(
            'Find answers to common questions below, or contact us for additional support.',
            style: TextStyle(color: Colors.white, fontSize: 14),
          ),
        ],
      ),
    );
  }

  Widget _buildSection(
    BuildContext context, {
    required IconData icon,
    required String title,
    required List<_HelpItem> items,
    Color? iconColor,
  }) {
    return Card(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.all(16),
            child: Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(8),
                  decoration: BoxDecoration(
                    color: (iconColor ?? Theme.of(context).colorScheme.primary)
                        .withOpacity(0.1),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Icon(
                    icon,
                    color: iconColor ?? Theme.of(context).colorScheme.primary,
                    size: 24,
                  ),
                ),
                const SizedBox(width: 12),
                Text(
                  title,
                  style: Theme.of(
                    context,
                  ).textTheme.titleLarge?.copyWith(fontWeight: FontWeight.bold),
                ),
              ],
            ),
          ),
          const Divider(height: 1),
          ...items.map((item) => _buildHelpItem(context, item)),
        ],
      ),
    );
  }

  Widget _buildHelpItem(BuildContext context, _HelpItem item) {
    return ExpansionTile(
      title: Text(
        item.question,
        style: const TextStyle(fontWeight: FontWeight.w600),
      ),
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
          child: Text(
            item.answer,
            style: Theme.of(
              context,
            ).textTheme.bodyMedium?.copyWith(height: 1.6),
          ),
        ),
      ],
    );
  }

  Widget _buildContactSection(BuildContext context) {
    return Card(
      color: Theme.of(context).colorScheme.primaryContainer.withOpacity(0.3),
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          children: [
            Icon(
              Icons.support_agent,
              size: 48,
              color: Theme.of(context).colorScheme.primary,
            ),
            const SizedBox(height: 12),
            Text(
              'Need More Help?',
              style: Theme.of(
                context,
              ).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 8),
            Text(
              'Can\'t find what you\'re looking for?',
              style: Theme.of(context).textTheme.bodyMedium,
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 16),
            // ✅ YOUR EXACT EMAIL BUTTON CODE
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
      ),
    );
  }
}

class _HelpItem {
  final String question;
  final String answer;

  _HelpItem({required this.question, required this.answer});
}
