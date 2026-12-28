import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../app/theme/lifeflow_theme.dart';
import '../../core/platform/platform_info.dart';
import '../../core/widgets/motion.dart';
import 'help_guides.dart';

/// Help Screen with Data Management and Currency sections
class HelpScreen extends StatefulWidget {
  const HelpScreen({super.key});

  @override
  State<HelpScreen> createState() => _HelpScreenState();
}

class _HelpScreenState extends State<HelpScreen> {
  final _searchController = TextEditingController();
  bool _searchActive = false;

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final colors = LifeFlowScreenTheme.services(context);

    return Scaffold(
      backgroundColor: colors.body,
      resizeToAvoidBottomInset: false,
      appBar: AppBar(
        backgroundColor: colors.header,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        scrolledUnderElevation: 0,
        title: const Text('Help & Support'),
        actions: [
          IconButton(
            icon: Icon(_searchActive ? Icons.search_off : Icons.search),
            tooltip: 'Search help',
            onPressed: () => setState(() {
              _searchActive = !_searchActive;
              if (!_searchActive) _searchController.clear();
            }),
          ),
        ],
      ),
      body: Column(
        children: [
          _buildSearchBar(),
          Expanded(
            child: ListView(
              padding: const EdgeInsets.all(16),
              children: staggeredEntrances(firstStyle: EntranceStyle.flip, [
                _buildWelcomeSection(),
                const SizedBox(height: 24),

                if (_searchController.text.isEmpty) ...[
                  const VisualGuidesStrip(),
                  const SizedBox(height: 24),
                ],

                // The widget, tile, notification and back-tap shortcuts
                // exist on Android only.
                if (PlatformInfo.hasAndroidShortcuts) ...[
                  _buildQuickAddSpotlight(context),
                  const SizedBox(height: 24),
                ],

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
                      question:
                          'Can I track both personal and business expenses?',
                      answer:
                          'Yes! When adding a transaction, use the toggle to switch between Personal and Business scope.',
                    ),
                    _HelpItem(
                      question: 'How do I view monthly reports?',
                      answer:
                          'Go to the Money tab → Reports. You\'ll see charts showing expenses by category and monthly trends.',
                    ),
                    _HelpItem(
                      question: 'How do multi-currency summary cards work?',
                      answer:
                          'The Money and Dashboard screens show 3 cards for your default currency (Income, Expense, Balance). If you use other currencies, tap the "+ more currencies" button below to see a detailed breakdown of all currencies in an expandable modal.',
                    ),
                    _HelpItem(
                      question: 'What does the expandable currency modal show?',
                      answer:
                          'When you tap "+ more currencies", you\'ll see 4 sections:\n\n1. Income - All currencies with income\n2. Expense - All currencies with expenses\n3. Balance (Net Position) - Only currencies where you have income\n4. Total Spent (No Income) - Currencies with only expenses (explained with a warning that these have no income)',
                    ),
                    _HelpItem(
                      question:
                          'What happens when I tap the Income, Expense, or Balance card?',
                      answer:
                          '''On the Dashboard, the three summary cards are shortcuts:

• Income / Expense — opens a sheet breaking that month down by category, largest first, each with its share of the total. Tap a category to jump to the Money tab showing just those transactions; or use "View all" to open the full list. The month matches the one selected on the Dashboard.
• Balance — this is the month's income minus expense, so it opens the Money tab → Reports for a fuller picture. (It is not your account balance or net worth — see the Accounts tab for those.)''',
                    ),
                    _HelpItem(
                      question:
                          'Can I split one transaction across multiple categories?',
                      answer:
                          'Yes! When adding or editing a transaction, tap "Split" next to Category. Add as many categories as you need and enter an amount for each — the amounts must add up to the total, and a banner shows whether you\'re still short or fully allocated. This is useful when a single payment covers more than one category (for example, part personal / part business), and each category\'s share is counted correctly in Reports, CSV export, and backups.',
                    ),
                    _HelpItem(
                      question:
                          'Does Copy or Quick Add keep a split transaction\'s categories?',
                      answer:
                          'Yes — copying a transaction (from the transaction details sheet) or using the "Tap + to repeat" quick-add shortcut carries over its date and, if it was split, its full category breakdown too, not just the total amount.',
                    ),
                    _HelpItem(
                      question:
                          'I don\'t see my new transaction, or the list is empty — how do I refresh it?',
                      answer:
                          'Pull down on the transaction list to refresh it — this works even when the list is empty, not just when it already has entries.',
                    ),
                    _HelpItem(
                      question: 'Does LifeFlow suggest text as I type?',
                      answer:
                          '''Yes. In the note, bill name, and task title/description fields, LifeFlow suggests values you have entered in that same field before.

• Suggestions come only from your own past entries — nothing is pre-loaded, and it never mixes fields (bill names will not show up under task titles).
• It matches anywhere in the text: typing "amazon" finds "Purchased from Amazon".
• More frequently and recently used values rank higher.
• Every value you save is added to the list automatically — there is nothing to manage.

It all runs offline from the local database.''',
                    ),
                    _HelpItem(
                      question:
                          'Can I dictate with my voice instead of typing?',
                      answer:
                          '''Yes. The note, bill name, and task title/description fields have a mic button. Tap it, speak, and the text is inserted where the cursor is. Tap it again (or just pause) to stop.

• The first time, your phone asks for microphone permission.
• Recognition uses the speech engine built into your phone — on-device where the phone supports it, otherwise the phone routes it through its own speech service. LifeFlow only receives the finished text.
• If the mic button does not appear, your device does not offer speech recognition.''',
                    ),
                    _HelpItem(
                      question: 'Can I search my transactions?',
                      answer:
                          '''Yes. Tap the search icon at the top of the Income or Expense list on the Money tab.

Search matches:
• The category name (for split transactions, any of its categories)
• The note
• The amount, as typed (e.g. "50" matches 50.00 and 150.00)

It works alongside the Account and Category filters, so you can narrow by account/category and search at the same time.''',
                    ),
                  ],
                ),

                const SizedBox(height: 16),

                // ✅ ENHANCED MULTI-CURRENCY SECTION
                _buildSection(
                  context,
                  icon: Icons.currency_exchange,
                  iconColor: Colors.green,
                  title: 'Multi-Currency Support',
                  items: [
                    _HelpItem(
                      question: 'How do I change my currency?',
                      answer: '''Step-by-step:
1. Go to Settings → Appearance
2. Tap on "Currency"
3. Search or select from 16 supported currencies
4. Tap to confirm

💡 Your selection becomes the default for all new transactions, bills, and services.''',
                    ),
                    _HelpItem(
                      question: 'Which currencies are supported?',
                      answer: '''LifeFlow supports 16 major currencies:

🌍 Middle East:
• AED (UAE Dirham) د.إ
• SAR (Saudi Riyal) ﷼
• QAR (Qatari Riyal) ﷼
• OMR (Omani Rial) ﷼
• KWD (Kuwaiti Dinar) د.ك

🌏 Asia-Pacific:
• INR (Indian Rupee) ₹
• JPY (Japanese Yen) ¥
• CNY (Chinese Yuan) ¥
• SGD (Singapore Dollar) S\$
• HKD (Hong Kong Dollar) HK\$
• AUD (Australian Dollar) A\$

🌎 Americas & Europe:
• USD (US Dollar) \$
• CAD (Canadian Dollar) C\$
• EUR (Euro) €
• GBP (British Pound) £
• CHF (Swiss Franc) Fr

💡 Each currency displays with its proper symbol and formatting!''',
                    ),
                    _HelpItem(
                      question:
                          'Can I use different currencies for different items?',
                      answer: '''Yes! LifeFlow supports per-item currency:

✅ Each transaction can have its own currency
✅ Each bill can have its own currency
✅ Each recurring transaction can have its own currency
✅ Each service cost can have its own currency

How it works:
1. When adding/editing, tap the currency selector (د.إ AED ▼)
2. Choose the currency for that specific item
3. The item will always display in its original currency

💡 Perfect for: International expenses, foreign subscriptions, multi-currency income.''',
                    ),
                    _HelpItem(
                      question: 'How are multi-currency balances calculated?',
                      answer: '''LifeFlow calculates balance per currency:

Balance = ONLY shown for currencies with INCOME
• If you have AED income: AED balance shown
• If you have USD income: USD balance shown
• If you have NO income in EUR: EUR balance NOT shown

Why? Balance represents money you have/owe in currencies you earn.

Expense-only currencies are shown separately in "Total Spent (No Income)" section with a warning message.

💡 This prevents misleading negative balances for currencies you don't actually earn in.''',
                    ),
                    _HelpItem(
                      question: 'What is "Total Spent (No Income)"?',
                      answer:
                          '''This section shows currencies where you have ONLY expenses (no income):

Example:
• You earn in AED only
• You pay Netflix in USD: \$15
• You pay for groceries in INR: ₹2,000

Dashboard shows:
✅ Balance: AED 5,000 (has income)
⚠️ Total Spent: USD \$15, INR ₹2,000 (no income)

This means you converted your AED to pay these expenses.

💡 Clear separation between actual balance vs foreign spending!''',
                    ),
                    _HelpItem(
                      question: 'Best practices for single-income users',
                      answer:
                          '''If you earn in ONE currency (e.g., AED) but sometimes spend in others:

✅ Option A (Recommended):
• Enter all expenses in your income currency (AED)
• Add notes: "Netflix \$15 (converted to AED 55)"
• Your balance stays accurate in one currency

✅ Option B (Track original currencies):
• Enter expenses in their original currency
• Balance shows only for AED (your income currency)
• USD/INR shown in "Total Spent (No Income)"
• Tap "+ more currencies" to see breakdown

💡 Most single-income users prefer Option A for simplicity!''',
                    ),
                    _HelpItem(
                      question: 'Best practices for multi-income users',
                      answer: '''If you earn in MULTIPLE currencies:

Example:
• Salary in AED: د.إ 15,000/month
• Freelance in USD: \$2,000/month
• Rental income in INR: ₹50,000/month

✅ Best Practice:
• Add income in each currency
• Add expenses in their respective currencies
• Each currency shows its own balance

Dashboard shows:
✅ Balance: AED 5,000, USD \$1,500, INR ₹20,000
✅ Each currency tracked independently
✅ No conversion needed

💡 Perfect for international workers, investors, expats!''',
                    ),
                    _HelpItem(
                      question: 'How do I filter charts by currency?',
                      answer: '''Dashboard Monthly Comparison Chart:

1. Look for the currency dropdown in the filter row
2. Options shown:
   • "All currencies" (combined totals)
   • AED, USD, INR, etc. (individual currencies)
3. Select a currency to see only that currency's data
4. Chart bars update to show selected currency amounts

Reports Screen:
1. Currency dropdown at the top
2. Select a currency
3. Pie chart and category breakdown update
4. Shows only transactions in selected currency

💡 Easy way to analyze spending per currency!''',
                    ),
                    _HelpItem(
                      question:
                          'How does the "All currencies" chart option work?',
                      answer:
                          '''When you select "All currencies" in the chart filter:

What it shows:
• Combined totals from ALL currencies
• Example: AED 5,000 + USD \$1,000 + INR ₹10,000 = Total shown on chart

Important notes:
⚠️ This does NOT convert currencies
⚠️ It shows the sum of amounts (regardless of currency)
⚠️ Use individual currency filter for accurate analysis

Best for:
✅ Quick overview of total activity
✅ Seeing overall trends

💡 For accurate analysis, use individual currency filters!''',
                    ),
                    _HelpItem(
                      question:
                          'What happens to existing data when I change default currency?',
                      answer: '''Important to understand:

✅ Existing transactions keep their original currency
   Example: Old "AED 100" stays "AED 100"

✅ New transactions use the new default currency
   Example: After changing to USD, new ones are "\$100"

✅ No data is converted or lost
✅ You can still change currency per-transaction

💡 Best Practice: Your data is completely safe. The default currency only affects NEW items, not existing ones.''',
                    ),
                    _HelpItem(
                      question: 'How does currency formatting work?',
                      answer: '''LifeFlow uses locale-specific formatting:

US/UK Style (USD, GBP, AED, INR):
• 1,234.56 (comma thousands, period decimal)

European Style (EUR):
• 1.234,56 (period thousands, comma decimal)

Japan (JPY):
• 1,235 (no decimals - yen doesn't use cents)

High-precision (OMR, KWD):
• 1,234.567 (3 decimal places)

AED Symbol:
• Shows actual د.إ symbol from PNG asset
• Colored appropriately (green for income, red for expense)

🎨 The app automatically formats based on your selected currency!''',
                    ),
                    _HelpItem(
                      question:
                          'Why doesn\'t LifeFlow convert between currencies?',
                      answer: '''By design for accuracy and simplicity:

Reasons:
• Exchange rates fluctuate constantly
• Offline-first app (no internet required)
• You paid in a specific currency - we show exactly that
• Avoids confusion from automatic conversions
• Maintains transaction accuracy

Alternative:
1. Use a currency converter app first
2. Convert the amount yourself
3. Add it in your preferred currency

💡 This approach ensures you always see the exact amount you actually paid.''',
                    ),
                    _HelpItem(
                      question:
                          'Can I change currency for recurring transactions?',
                      answer: '''Yes! Recurring transactions support currency:

Setting up:
1. Create/Edit recurring transaction
2. Tap currency selector in Amount field
3. Choose currency (e.g., USD for Netflix)
4. Save

What happens:
✅ All auto-created transactions use that currency
✅ If you set recurring as USD, all generated transactions are USD
✅ Each recurring can have different currency

Example:
• Salary (recurring): AED 15,000
• Netflix (recurring): \$12.99 USD
• Spotify (recurring): €9.99 EUR

💡 Perfect for international subscriptions and multi-currency income!''',
                    ),
                    _HelpItem(
                      question: 'Do bills support multi-currency?',
                      answer: '''Yes! Each bill can have its own currency:

How it works:
1. Create/Edit bill
2. Tap currency selector in Amount field
3. Choose currency
4. Save

Features:
✅ Paid bills show in their original currency
✅ Reminders show correct currency
✅ When marked paid, creates expense in bill's currency
✅ Recurring bills auto-calculate in their currency

Example bills:
• Rent: AED 5,000 (monthly)
• Netflix: \$15.99 USD (monthly)
• Cloud Storage: €19.99 EUR (yearly)

💡 Automation creates expenses in the correct currency automatically!''',
                    ),
                    _HelpItem(
                      question: 'How does currency work with service costs?',
                      answer: '''Services support optional currency:

When adding service cost:
1. Enter service details
2. In Cost field, tap currency selector
3. Choose currency
4. Enter amount

Features:
✅ Each service can have different currency
✅ Service history shows in original currency
✅ Mark complete → If the service has a cost, you'll be asked whether to also create an expense in the service's currency (not automatic — you confirm it each time)

Example:
• Car service: AED 350
• Laptop repair: \$200 USD
• Software license: €99 EUR

💡 Great for tracking international purchases and services!''',
                    ),
                    _HelpItem(
                      question: 'How do I see all my currencies at once?',
                      answer: '''On Dashboard or Money screens:

1. Look at the 3 summary cards (Income/Expense/Balance)
2. These show your DEFAULT currency
3. Below the cards, look for "+ X more currencies" button
4. Tap it to open the multi-currency modal

The modal shows 4 sections:
📊 Income - All currencies with income
📊 Expense - All currencies with expenses
📊 Balance (Net Position) - Currencies with income
💸 Total Spent (No Income) - Expense-only currencies

💡 Quick way to see your complete financial picture across all currencies!''',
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
                    _HelpItem(
                      question:
                          'How do I choose the right recurrence interval?',
                      answer:
                          '''The recurrence options are the gap between payments, not how many month names you can count between them.

Example: you paid Rent in June and the next payment should land in September. June → September is 3 months apart, so pick "Every 3 Months (Quarterly)" — NOT "Every 4 Months" (that lands in October).

💡 If you think in cheques/payments per year: 4 payments a year = Every 3 Months. 3 payments a year = Every 4 Months.

The next due date always advances from the bill's scheduled due date (not from when you actually paid), so paying a little early or late doesn't shift the cadence.''',
                    ),
                    _HelpItem(
                      question: 'Can I search my bills?',
                      answer:
                          '''Yes. Tap the search icon at the top of the Bills tab.

Search matches the bill name, its category, and the amount, as typed. It works alongside the Account filter.''',
                    ),
                  ],
                ),

                const SizedBox(height: 16),

                _buildSection(
                  context,
                  icon: Icons.task_alt,
                  iconColor: Colors.deepPurple,
                  title: 'Tasks',
                  items: [
                    _HelpItem(
                      question: 'How do I create a task?',
                      answer: '''Tap the + button on the Tasks tab:

1. Enter a title (required)
2. Add an optional description
3. Set a due date and time
4. Choose a priority: Low / Medium / High
5. Set a task type: Personal, Work, Health, Shopping, Other
6. Add sub-tasks for step-by-step checklists
7. Set reminder times
8. Choose notification intensity
9. Toggle "Reminder Only" if no action is needed — just a nudge
10. Tap Save

💡 Tip: Use the Smart Defaults button to pre-fill common reminder times based on the due date.''',
                    ),
                    _HelpItem(
                      question: 'What are task priorities?',
                      answer:
                          '''Four priority levels control urgency and smart reminder behaviour:

🟢 Low — routine, no time pressure
🟠 Medium — should be done on time
🔴 High — important, appears near the top of lists
🚨 Urgent — critical; automatically adds 3-day, 1-day, and 2-hour reminders via Smart Defaults and displays a red pulsing border on the card

Tasks are sorted by priority within each view so the most important items are always visible first.''',
                    ),
                    _HelpItem(
                      question: 'What are task types?',
                      answer:
                          '''Task types help you categorise and visually identify tasks:

👤 Personal — daily life, errands
💼 Work — professional / job-related
❤️ Health — fitness, medical, wellness
🛒 Shopping — purchases, lists
🎂 Birthday — people's birthdays (Smart Defaults: 7 days + 1 day before)
🏥 Appointment — doctor, meeting, booking (Smart Defaults: 1 day + 2 hours before)
💰 Financial — bills, deadlines, taxes (Smart Defaults: 1 day before)
📋 Custom — anything else

Each type shows a unique icon on the task card, and Smart Defaults pre-fills reminder offsets appropriate to that type.''',
                    ),
                    _HelpItem(
                      question: 'What is a Reminder-Only task?',
                      answer:
                          '''A Reminder-Only task is a pure alert — no action item needed.

When enabled:
• The notification shows "🔔 Reminder: [title]" instead of "Task due: [title]"
• Useful for: medication reminders, meeting alerts, check-ins

Toggle "Reminder Only" when creating or editing a task.''',
                    ),
                    _HelpItem(
                      question: 'How do sub-tasks work?',
                      answer: '''Sub-tasks let you break a task into steps:

Adding sub-tasks:
1. In the task editor, scroll to Sub-tasks
2. Tap "+ Add sub-task" and type a step
3. Add as many steps as needed

Completing sub-tasks:
• Tap the checkbox next to each step
• Progress is shown as a count (e.g. 2/5 done)
• When you check the last sub-task, LifeFlow asks if you want to mark the whole task as complete

💡 Sub-tasks are reset (titles kept, checkboxes cleared) when a recurring task auto-creates its next occurrence.''',
                    ),
                    _HelpItem(
                      question: 'How do task reminders work?',
                      answer:
                          '''You can set one or more reminder times per task:

Setting reminders:
1. In the task editor, set a due date
2. Tap "Smart Defaults" to auto-add offsets based on task type, OR
3. Tap "Custom…" to pick any exact date and time

Smart Defaults available:
• At due time
• 15 min before
• 30 min before
• 1 hour before
• 3 hours before
• Morning of (9 AM on due date)
• 1 day before (9 AM)
• 3 days before (9 AM)
• 1 week before (9 AM)

💡 You can combine multiple reminders — e.g. 1 week before + 1 day before + 1 hour before.

Default behaviour when no reminder chip is added:
• If you set an explicit due time (e.g. 2:30 PM) — notification fires at 2:30 PM
• If you set only a due date (no time) — notification fires at 9 AM that day
• If 9 AM has already passed today — notification fires 15 minutes from now

When you change the due date on an existing task, reminder chips are automatically shifted to match the new date.''',
                    ),
                    _HelpItem(
                      question: 'What are the notification intensity levels?',
                      answer:
                          '''Three levels control how loudly and visibly you are alerted:

🔵 Light
• Quiet banner in notification shade
• Brief sound, no vibration
• Best for: Low-priority reminders you don't want to be interrupted by

🟠 Medium (default)
• Heads-up banner that floats over the screen
• Sound + vibration
• Best for: Regular tasks and due-date reminders

🔴 Strong
• Maximum priority — shows on lock screen
• Alarm/ringtone sound
• Bypasses Do Not Disturb
• Best for: Urgent tasks, medication, critical deadlines

You can customise the sound for each level in Settings → Notification Sounds → Open.''',
                    ),
                    _HelpItem(
                      question: 'How do recurring tasks work?',
                      answer:
                          '''Recurring tasks auto-create the next occurrence when you complete or skip one:

Setting up recurrence:
1. Enable "Recurring" toggle in the task editor
2. Choose recurrence type:
   • Daily
   • Weekly (single or multi-day, e.g. Mon + Wed + Fri)
   • Bi-weekly (every 2 weeks)
   • Monthly
   • Yearly
3. Set interval (e.g. "every 2 weeks" with type Weekly)
4. Optionally set an end date or max occurrences

What happens on completion:
• The completed task is marked done
• A new task is created with the next due date
• Sub-tasks are reset (checkbox cleared, titles kept)
• Reminder times are shifted to match the new due date

What happens on skip:
• Current occurrence is marked as "Skipped" (not counted as done)
• Next occurrence is still created automatically
• Skipped tasks appear in the Completed view with an orange "Skipped" badge

Limits:
• Recurrences are capped 2 years into the future to prevent runaway creation''',
                    ),
                    _HelpItem(
                      question:
                          'How do I pause, resume, or delete a whole recurring task series — not just one occurrence?',
                      answer:
                          '''Tap the repeat icon (🔁) in the Tasks tab's app bar to open "Manage Recurring Tasks". It lists every recurring series as one card each, under Active and Paused tabs.

From there, per series:
• Toggle the switch to Pause (stops creating new occurrences — the current one stays, nothing new is generated) or Resume
• Tap the delete icon to choose what to remove:
  1. This occurrence only — the series continues from the next scheduled date
  2. This and all future occurrences — removes this one and everything upcoming, keeps past history
  3. Entire series (including history) — permanently removes every past and upcoming task in the series

The screen also has a "Clean up old duplicates" action (top-right) for removing old, finished duplicate series left behind by a past backup-restore issue — it never touches active recurring tasks.''',
                    ),
                    _HelpItem(
                      question: 'What views are available in the Tasks tab?',
                      answer: '''The Tasks tab has 5 filter views:

📅 Today — tasks due today (incomplete only)
📆 Upcoming — future tasks beyond today
⏰ Overdue — past-due incomplete tasks
📋 All — every incomplete task
✅ Completed — finished tasks sorted by completion date

Switch between views using the filter chips at the top of the Tasks screen.''',
                    ),
                    _HelpItem(
                      question: 'How does the Task Calendar work?',
                      answer:
                          '''The calendar shows tasks plotted on specific dates:

Navigation:
• Tap ‹ › to move one month at a time
• Tap « » to move one year at a time
• Tap the month/year label to jump directly using the date picker
• Tap "Today" button to return to the current month

Reading the calendar:
• Dots under dates indicate tasks due on that day
• Tap a date to see all tasks for that day in a list below

💡 Great for seeing your workload at a glance before scheduling new tasks.''',
                    ),
                    _HelpItem(
                      question: 'How do I mark a task complete?',
                      answer: '''Two ways to complete a task:

1. Tap the circle checkbox at the left of the task card
2. Open the task → tap "Complete" (or "Dismiss Reminder" for Reminder-Only)

When completed:
• Task moves to the Completed view
• Any scheduled reminders are automatically cancelled
• If recurring, the next occurrence is created automatically''',
                    ),
                    _HelpItem(
                      question: 'How do I skip a recurring task?',
                      answer:
                          '''Skipping lets you say "not doing it today" without breaking the series:

Two ways to skip:
1. Swipe right on a recurring task card → amber "Skip »" background → release
2. Open the task → tap "Skip This Occurrence" (orange outlined button)

What happens when you skip:
• Current occurrence is marked as Skipped (not counted as Complete)
• Next occurrence is automatically created for the next due date
• The series continues uninterrupted

In the Completed view, skipped tasks show:
• Orange skip icon instead of green checkbox
• Orange "Skipped" badge on the title
• Greyed-out title text

💡 Skip is only available on recurring tasks. Non-recurring tasks can be deleted but not skipped.''',
                    ),
                    _HelpItem(
                      question: 'Can I delete tasks?',
                      answer: '''Yes:

• Swipe left on a task card → confirm deletion
• Or open the task → tap the Delete button

⚠️ Deletion is permanent. Completed tasks can be found in the Completed view before deletion.''',
                    ),
                    _HelpItem(
                      question: 'Can I search my tasks?',
                      answer:
                          '''Yes. Tap the search icon at the top of the Tasks tab.

Search matches the task title and description, and works within whichever view (Today/Upcoming/Overdue/All/Completed) you currently have selected.''',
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
                          'Assets are items you own that need maintenance: cars, home appliances, office equipment. Create an asset first, then add service records.\n\n⭐ The free plan includes 3 assets. Adding a 4th requires Premium (or an active Founding Access trial).',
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
                    _HelpItem(
                      question: 'Can I search my assets and services?',
                      answer:
                          '''Yes. Tap the search icon at the top of the Services tab.

Search matches the asset name and the service type (e.g. "oil change"), grouped by asset category as usual.''',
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
                          'Automatic income or expenses that repeat on a schedule (daily, weekly, monthly, etc.). Perfect for salary, rent, or subscriptions. Go to Money → Recurring tab to create and manage them.\n\n⭐ The free plan includes 5 recurring templates. Adding a 6th requires Premium (or an active Founding Access trial).',
                    ),
                    _HelpItem(
                      question: 'When are recurring transactions created?',
                      answer:
                          '''LifeFlow automatically generates transactions when their due date arrives — every time you open the app, it checks for any overdue recurring items and creates them.

Each generated transaction links back to its recurring template so you can always trace where it came from.''',
                    ),
                    _HelpItem(
                      question: 'Can I pause a recurring transaction?',
                      answer:
                          'Yes! Edit the recurring transaction → toggle the "Active" switch off. No new transactions will be generated until you turn it back on. You can also set an end date to automatically stop after a specific date.',
                    ),
                    _HelpItem(
                      question: 'What is "Requires Confirmation"?',
                      answer:
                          '''For income or expenses that vary each month (like a salary that arrives on different dates or with a different amount), enable "Requires Confirmation":

How to enable:
1. Create or edit a recurring transaction
2. Toggle on "Requires Confirmation"
3. Save

What happens:
• When the due date arrives, a Pending transaction is created instead of a confirmed one
• The pending item appears in a yellow banner at the top of the Money screen
• You review it and either confirm (with the real date, amount, and note) or dismiss it

💡 Perfect for: variable salary, freelance income, irregular expenses that roughly follow a schedule.''',
                    ),
                    _HelpItem(
                      question: 'How do I confirm a pending transaction?',
                      answer:
                          '''When a recurring transaction is pending confirmation:

1. Open the Money tab — you'll see a yellow "Awaiting Confirmation" banner
2. Tap "Confirm" on a pending item to open the confirmation sheet
3. Adjust the date, amount, and note to match the actual transaction
4. Tap "Confirm & Save" to save it as a real transaction

Other options in the sheet:
• Skip / Remind later — not ready yet? Push the reminder to Tomorrow, in 3 days, or a date you pick. The banner disappears until that date arrives — handy when a payment date shifts a few days.
• Dismiss — removes the pending item without recording a transaction
• Add Extra — opens the full Add Transaction screen for more detail

Once confirmed, the transaction appears in your regular income/expense list and counts toward your totals.''',
                    ),
                    _HelpItem(
                      question:
                          'Which months show the Awaiting Confirmation banner?',
                      answer:
                          '''The banner only shows where it's relevant, so it doesn't clutter every month's expense list:

• It shows in the month the pending entry is expected in
• If you're late confirming it, it also keeps showing in today's real current month, so it isn't lost by navigating away
• If you used Skip / Remind later, it stays hidden everywhere — even in its own month — until the date you picked actually arrives

So switching between past/future months only shows the pending items that actually belong there.''',
                    ),
                    _HelpItem(
                      question: 'What is "Record Now"?',
                      answer:
                          '''Record Now lets you immediately log a transaction from a recurring template — even before its scheduled due date arrives.

How to use:
1. Go to Money → Recurring tab
2. Find the recurring transaction
3. Tap "Record Now"
4. Adjust date, amount, note if needed
5. Tap Confirm

💡 Useful when: Your salary arrives early, you pay a bill ahead of schedule, or you want to record an expense that happened sooner than expected.

Record Now does NOT reset the recurring schedule — the next automatic transaction is still generated on the original due date.''',
                    ),
                  ],
                ),

                const SizedBox(height: 16),

                _buildSection(
                  context,
                  icon: Icons.account_balance_wallet_outlined,
                  iconColor: Colors.teal,
                  title: 'Accounts & Transfers',
                  items: [
                    _HelpItem(
                      question: 'What are accounts in LifeFlow?',
                      answer:
                          '''Accounts represent real financial containers — your cash wallet, bank accounts, credit cards, savings, or any place where money lives.

Every transaction, bill, recurring income, and service expense can be linked to a specific account so you always know where money came from or went to.

Each account has:
• A name and icon you choose
• Its own currency
• A running balance based on linked transactions
• An optional committed amount (from pending bills)''',
                    ),
                    _HelpItem(
                      question: 'What account types are available?',
                      answer: '''LifeFlow supports 5 account types:

🏦 Bank Account — Checking or salary accounts
💰 Savings — Dedicated savings pots
💳 Credit Card — Credit and charge cards
💵 Cash — Physical wallet / petty cash
📱 Wallet — Digital wallets (Apple Pay, Samsung Pay, etc.)

The type affects the icon and label on your transaction history but does not change how balances or transfers work.''',
                    ),
                    _HelpItem(
                      question: 'How do I create an account?',
                      answer:
                          '''1. Go to Settings → Accounts (or tap Accounts on the dashboard)
2. Tap the + button
3. Fill in:
   • Name (e.g., "Main Bank", "Wallet")
   • Account type
   • Currency
   • Starting balance (your current balance in that account)
   • Optional icon and colour
4. Tap Save

💡 Tip: Set the starting balance accurately — the running balance is calculated from that starting point plus all linked transactions.

⭐ The free plan includes 2 accounts. Adding a 3rd requires Premium (or an active Founding Access trial).''',
                    ),
                    _HelpItem(
                      question: 'How is my account balance calculated?',
                      answer:
                          '''Balance = Starting Balance + linked income − linked expenses − transfers out + transfers in

LifeFlow adds up every income transaction linked to the account, subtracts every expense, then applies any transfers to or from the account. The result is shown as the current balance.

For a credit card the figure is "amount owed" instead. It starts from the "Amount already owed" you entered when adding the card, then:
• goes up with every purchase (expense) and every cash withdrawal (transfer out of the card)
• goes down with every payment (transfer into the card) and every refund or cashback (income on the card)
If you pay more than you owe, the card shows "Credit" instead — that amount counts towards your net worth.

Pay your card with a Transfer from your bank, not as an expense: the purchases were already counted when you made them.

Card payment reminders: set the statement closing day and payment due day on the card (Edit card). LifeFlow then reminds you at 9 AM on statement day, 3 days before the due day and on the due day, with the amount still to pay. Tap a reminder to record the payment. No reminder comes once the statement is paid or the card owes nothing. Turn them off per card with "Payment reminders".

Two things are deliberately left out of the balance:
• Pending transactions (recurring items awaiting confirmation)
• Transactions in a currency other than the account's own currency — LifeFlow never auto-converts

The Accounts screen also shows:
• Committed — the total of pending bills linked to that account (money you owe but haven't paid yet)
• Available — balance minus committed amount (what you can actually spend)''',
                    ),
                    _HelpItem(
                      question: 'How do I see an account\'s full history?',
                      answer: '''Two ways from the Accounts screen:

• Tap the balance figure on an account card (it has a small clock icon)
• Long-press an account card → "View History"

The history screen lists every movement that touched that account in date order, newest first:
• Income and expense transactions (with category and note)
• Transfers out — "Transfer to <account>"
• Transfers in — "Transfer from <account>", or "Payment from <account>" on a credit card
• On a credit card, money taken out shows as "Cash to <account>"
• An opening row, if the account was created with a starting balance ("Already owed when added" on a card)

Use the All / In / Out chips to filter. Tap any row to open that transaction or transfer for editing.''',
                    ),
                    _HelpItem(
                      question:
                          'What is the running balance in account history?',
                      answer:
                          '''Each row shows the account balance (or amount owed, for a credit card) as it stood right after that movement — labelled "Bal", "Owed" or, for an overpaid card, "Credit". It is built up from the opening balance, oldest to newest, so the top row always matches the account's current balance.

Some rows show "—" instead of a running balance and are greyed out. These are movements that don't affect the balance:
• "Pending" — a recurring transaction you haven't confirmed yet
• "Other currency" — a transaction in a different currency from the account

The header of the screen shows the current balance plus total in and total out for everything listed.''',
                    ),
                    _HelpItem(
                      question: 'What is the default account?',
                      answer:
                          '''The default account is automatically pre-selected whenever you create a new transaction, bill, recurring transaction, or service record.

Rules:
• If you have only ONE account — it is always the implicit default, no setup needed
• If you have MULTIPLE accounts — go to Settings → Default Account and tap the one you use most

💡 The default account saves you from picking the same account every time you add an entry. You can still change it per-entry if needed.''',
                    ),
                    _HelpItem(
                      question: 'How do I set or change the default account?',
                      answer: '''Via Settings:
1. Open Settings
2. Scroll to App Settings → Default Account
3. Tap it to open the account picker
4. Select the account you want as default
5. Tap "No default" to clear the preference

💡 If you only have one account, the setting is not needed — that account is used automatically.''',
                    ),
                    _HelpItem(
                      question: 'How do I link a transaction to an account?',
                      answer:
                          '''When adding or editing any transaction, bill, recurring transaction, or service:

1. Look for the "Account" dropdown
2. Select the account the money comes from or goes to
3. Save

The transaction is now linked. The account balance updates immediately.

If you previously added transactions without linking them, edit each one and assign the correct account.

💡 The default account is pre-selected automatically so most of the time you won't need to choose manually.''',
                    ),
                    _HelpItem(
                      question: 'What are transfers?',
                      answer:
                          '''A transfer moves money between two of your own accounts — for example, from a bank account to a cash wallet, or from a savings pot to a current account.

Transfers are NOT income or expenses. They don't appear in your income/expense totals. They simply move a balance from one account to another.

Example:
• Withdraw AED 500 from bank → cash wallet
• Create Transfer: From "Main Bank" → To "Wallet", Amount AED 500
• Main Bank balance decreases by 500; Wallet increases by 500''',
                    ),
                    _HelpItem(
                      question: 'How do I create a transfer?',
                      answer: '''1. Open the Accounts screen
2. Tap the transfer icon (↔) or the + menu → Transfer
3. Choose the From account
4. Choose the To account
5. Enter the amount and currency
6. Add an optional note
7. Tap Save

⭐ Transfers are a Premium feature. On the free plan or outside your Founding Access trial, tapping the transfer icon takes you to the upgrade screen instead.

⚠️ Currency mismatch: If the two accounts use different currencies, you'll see a warning. The transfer amount is recorded as-is in each account's currency without automatic conversion — enter the exact amount as it appears in each account.''',
                    ),
                    _HelpItem(
                      question: 'What is net worth?',
                      answer:
                          '''Net worth is the sum of all your account balances, displayed at the top of the Accounts screen.

If you use multiple currencies, each currency is shown separately:
• AED: 15,000
• USD: 2,500
• INR: 50,000

LifeFlow does not convert currencies, so net worth is shown per currency to keep the numbers accurate and meaningful.

💡 Net worth grows when your income exceeds your expenses, or when asset values rise.''',
                    ),
                    _HelpItem(
                      question: 'What does "archive" do to an account?',
                      answer:
                          '''Archiving hides an account from active views without deleting any data.

Use archive when:
• A bank account is closed but you want to keep the transaction history
• You no longer use a card but old records still matter

Archived accounts:
✅ All past transactions are preserved
✅ Balance history is retained
❌ No longer appears in account dropdowns when adding new entries
❌ Does not count toward active net worth

To restore one, open My Accounts and tap the box icon at the top (it shows how many are archived), then tap Restore. You can also tap Undo right after archiving.''',
                    ),
                    _HelpItem(
                      question: 'Can I delete an account?',
                      answer:
                          '''Accounts can only be deleted if they have no linked transactions, bills, recurring transactions, or transfers.

If the account has linked records:
• Archive it instead (history is preserved)
• Or reassign all linked records to another account first, then delete

⚠️ Deletion is permanent. Archiving is the safer option in most cases.''',
                    ),
                    _HelpItem(
                      question: 'Are accounts included in backups?',
                      answer:
                          '''Yes! When you create a backup (Settings → Data Management → Create Backup), all accounts and transfers are included in the .json file.

When you restore:
• Accounts are restored by name
• Transfers are re-linked to the restored accounts
• All linked transactions, bills, and recurring entries are reconnected to the correct account

💡 No manual re-linking is needed after a restore — everything is reconnected automatically.''',
                    ),
                  ],
                ),

                const SizedBox(height: 16),

                _buildSection(
                  context,
                  icon: Icons.bar_chart,
                  title: 'Reports & Analytics',
                  items: [
                    _HelpItem(
                      question: 'How do I filter reports by currency?',
                      answer:
                          'On the Reports screen, use the currency dropdown at the top. The pie chart and category breakdown will update to show only transactions in the selected currency.',
                    ),
                    _HelpItem(
                      question: 'What does the monthly comparison chart show?',
                      answer:
                          'The bar chart on Dashboard shows:\n• Income vs Expense trends\n• Filters: Year, Month range, Personal/Business, Currency\n• Select "All currencies" or individual currencies\n• Compare up to 12 months at once\n\nTap any bar to see details for that month.',
                    ),
                    _HelpItem(
                      question: 'How is savings percentage calculated?',
                      answer:
                          'Savings % = (Income - Expense) / Income × 100\n\nThis is calculated per currency. Only currencies with income show a savings rate in the summary.',
                    ),
                  ],
                ),

                const SizedBox(height: 16),

                //DATA MANAGEMENT SECTION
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
• May not preserve: Bill payment history, category favorites, Personal/Business scope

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
   • Merge: Adds records from the backup on top of what you already have. LifeFlow checks each record against your existing data first, so restoring the same backup twice (or merging a backup that overlaps with current data) will not create duplicates.
   • Replace: Delete existing data first (clean slate), then restore everything from the backup. LifeFlow checks the backup file before deleting anything and saves a safety copy of your current data first; if the restore fails part-way, your previous data is put back automatically. Your categories, settings and PIN are kept.
4. Review what will be restored
5. Tap "Restore" to complete

⚠️ Important: The app shows you exactly what will be restored before you confirm.''',
                    ),
                    _HelpItem(
                      question: 'What are Backup Reminders?',
                      answer:
                          '''LifeFlow can remind you to create backups regularly:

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
2. Get a ZIP file with all CSVs, including Accounts and Transfers
3. Extract and analyze

💡 Use case: Monthly expense reports, tax preparation, data analysis.''',
                    ),
                    _HelpItem(
                      question: 'Can I import CSV files?',
                      answer: '''Yes, but with caution:

Settings → "Import CSV (Advanced)"

Like Restore Backup, CSV import checks each row against your existing data first, so importing the same CSV/ZIP twice will not create duplicates. Accounts and Transfers round-trip through CSV export/import too — a transaction, bill, service, or recurring item's linked account is preserved if the accounts.csv file is included in the same import.

⚠️ Warning - CSV import may NOT preserve:
• Bill payment history
• Category favorites
• Personal/Business scope (all imported transactions are set to Personal)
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
                    _HelpItem(
                      question:
                          'Can I unlock LifeFlow with my fingerprint or face instead of a PIN?',
                      answer:
                          '''Yes. Settings → Security → toggle "Biometric Authentication". You'll be asked to authenticate once to confirm it works, then the app (and Quick Add, if app lock applies to it) will prompt for your device's fingerprint/face unlock instead of the PIN.

If your device doesn't support biometrics, or none are enrolled, you'll see an error and the toggle stays off. Turning it off falls back to your PIN.''',
                    ),
                    _HelpItem(
                      question: 'When does LifeFlow ask for my PIN?',
                      answer:
                          '''You stay logged in until you log out yourself, but LifeFlow locks itself to protect your data:
• Every time the app is opened fresh (after it was closed or the phone restarted).
• When you come back to it after it was in the background or in Recent Apps longer than your Auto-lock setting.
• When it stays open on screen without being touched for that long (with "Immediately": after 1 minute). It never locks while you are typing.

Change the timing in Settings → Security → Auto-lock: Immediately, 30 seconds, 1 minute (default), 5 minutes, 15 minutes, or only when the app restarts. After unlocking you return exactly where you were.

After 5 wrong PINs in a row, PIN entry pauses for 30 seconds.''',
                    ),
                    _HelpItem(
                      question: 'I forgot my PIN. What can I do?',
                      answer:
                          '''On the PIN screen, tap "Forgot PIN?". LifeFlow asks you to verify with your phone's own screen lock (fingerprint, face, or your phone's PIN/pattern). Once verified, you choose a new PIN. All your data is kept.

If your phone has no screen lock, LifeFlow can't confirm you are the owner. Either set a screen lock in your phone settings and try again (keeps your data), or choose "Erase & start over", which deletes LifeFlow's data on this phone. You can restore a backup file afterwards, which is one more reason to take regular backups.''',
                    ),
                  ],
                ),

                const SizedBox(height: 24),

                _buildContactSection(context),

                const SizedBox(height: 24),
              ]),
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
              padding: const EdgeInsets.fromLTRB(8, 6, 8, 4),
              child: TextField(
                controller: _searchController,
                autofocus: true,
                onChanged: (_) => setState(() {}),
                decoration: InputDecoration(
                  hintText: 'Search help topics…',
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
                  filled: true,
                  fillColor: Theme.of(
                    context,
                  ).colorScheme.surfaceContainerHighest,
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12),
                    borderSide: BorderSide.none,
                  ),
                  contentPadding: const EdgeInsets.symmetric(vertical: 0),
                ),
              ),
            )
          : const SizedBox.shrink(),
    );
  }

  Widget _buildWelcomeSection() {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        gradient: LifeFlowPalette.brandGradientOf(context),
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
                  color: Colors.white.withValues(alpha: 0.2),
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

  /// Distinct "spotlight" card for the Quick Add home-screen widget — always
  /// visible (not filtered by search) so it reads as an announcement rather
  /// than just another FAQ entry.
  Widget _buildQuickAddSpotlight(BuildContext context) {
    final primary = Theme.of(context).colorScheme.primary;
    final items = [
      _HelpItem(
        question: 'How do I add the Quick Add widget?',
        answer:
            '''Long-press an empty area of your home screen → Widgets → find LifeFlow → drag "Quick Add" onto your home screen.

Tap it any time to log something without opening the full app.''',
      ),
      _HelpItem(
        question: 'What other ways can I trigger Quick Add?',
        answer:
            '''Besides the home-screen widget, from Settings → Notifications you can turn on:

🔔 Quick Add Notification — a persistent shortcut in your notification shade. Tap it any time to open Quick Add.

⚡ Quick Settings tile — swipe down twice from the top of your screen → the pencil/edit icon → drag "Quick Add" into your tiles. After that it's a one-tap shortcut from anywhere, including the lock screen.

📳 Double Back Tap — double-tap the back of your phone to open Quick Add. If LifeFlow's already open, it appears instantly. From the lock screen, home screen, or another app, you'll get a notification to tap first — Android reserves true instant pop-open for alarms and calls, so any background trigger needs that one tap. Off by default since it needs a background service running continuously, which uses extra battery — turn it on only if you'll actually use it.''',
      ),
      _HelpItem(
        question: 'What can I add from Quick Add?',
        answer:
            '''Three things — switch between them with the segmented control at the top of the popup:

💸 Expense — amount, category, optional note
💰 Income — same form, just the other direction
✅ Task — title, optional due date, optional description

Bills, Assets and Services aren't included since they're set up once rather than logged spontaneously — add those from inside the app.''',
      ),
      _HelpItem(
        question: 'Is it safe if I have a PIN or biometric lock enabled?',
        answer:
            '''Yes. If app lock is on, Quick Add asks you to unlock (PIN or biometric) before showing the form — the same protection as opening the app normally, no matter which trigger opened it. Your data is never exposed without unlocking first.''',
      ),
      _HelpItem(
        question: 'Double Back Tap stopped working after a while — why?',
        answer:
            '''Some phone makers (Xiaomi, Oppo, Vivo, OnePlus, and Samsung to a lesser extent) aggressively kill background services to save battery, even ones you've explicitly turned on. If Back Tap stops responding after your phone's been idle:

1. Go to Settings → Battery → find LifeFlow
2. Set its battery usage to "Unrestricted" or "Don't optimize"
3. On Xiaomi/MIUI, also check Settings → Apps → Permissions → Autostart and enable it for LifeFlow

Turning Double Back Tap off and back on in LifeFlow's Settings restarts the service too, if it's been killed.''',
      ),
      _HelpItem(
        question: 'Does it count toward my free-tier limits?',
        answer:
            '''Transactions and tasks are free and unlimited for everyone, so Quick Add never shows an upgrade prompt for those. Entries you add here count the same as entries added inside the app either way.''',
      ),
      _HelpItem(
        question: 'What is the Daily Expense Reminder?',
        answer:
            '''A once-a-day notification nudging you to log your spending — separate from Bill/Task/Service reminders, which are tied to a specific due date. This one just repeats every day at a time you choose (9:00 PM by default).

You'll be asked to turn it on after you've logged a few transactions. Skip it then and it won't ask again, but you can turn it on (or change the time) any time from Settings → Notifications → Daily Expense Reminder. Tapping it opens Quick Add directly.''',
      ),
    ];

    return Container(
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: primary, width: 1.5),
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            primary.withValues(alpha: 0.14),
            primary.withValues(alpha: 0.02),
          ],
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
            child: Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(8),
                  decoration: BoxDecoration(
                    color: primary.withValues(alpha: 0.15),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Icon(Icons.bolt, color: primary, size: 24),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Text(
                    'Quick Add',
                    style: Theme.of(context).textTheme.titleLarge?.copyWith(
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 8,
                    vertical: 4,
                  ),
                  decoration: BoxDecoration(
                    color: primary,
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: const Text(
                    'NEW',
                    style: TextStyle(
                      color: Colors.white,
                      fontSize: 11,
                      fontWeight: FontWeight.bold,
                      letterSpacing: 0.5,
                    ),
                  ),
                ),
              ],
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 0, 16, 12),
            child: Text(
              'Log an expense, income, or task in seconds — from a home-screen widget, a notification, a Quick Settings tile, or a double back-tap — without opening the app.',
              style: Theme.of(context).textTheme.bodyMedium,
            ),
          ),
          const Divider(height: 1),
          ...items.map((item) => _buildHelpItem(context, item)),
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
    final query = _searchController.text.toLowerCase().trim();
    final filtered = query.isEmpty
        ? items
        : items
              .where(
                (i) =>
                    i.question.toLowerCase().contains(query) ||
                    i.answer.toLowerCase().contains(query),
              )
              .toList();
    if (filtered.isEmpty) return const SizedBox.shrink();
    return Card(
      color: LifeFlowScreenTheme.services(context).card,
      clipBehavior: Clip.antiAlias,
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
                        .withValues(alpha: 0.12),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Icon(
                    icon,
                    color: iconColor ?? Theme.of(context).colorScheme.primary,
                    size: 22,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Text(
                    title,
                    style: Theme.of(context).textTheme.titleMedium?.copyWith(
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ),
              ],
            ),
          ),
          const Divider(height: 1),
          ...filtered.map((item) => _buildHelpItem(context, item)),
        ],
      ),
    );
  }

  Widget _buildHelpItem(BuildContext context, _HelpItem item) {
    return ExpansionTile(
      shape: const Border(),
      collapsedShape: const Border(),
      iconColor: Theme.of(context).colorScheme.primary,
      title: Text(
        item.question,
        style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 15),
      ),
      children: [
        EntranceMotion(
          style: EntranceStyle.soft,
          child: Padding(
            padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
            child: Text(
              item.answer,
              style: Theme.of(
                context,
              ).textTheme.bodyMedium?.copyWith(height: 1.6),
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildContactSection(BuildContext context) {
    return Card(
      color: Theme.of(
        context,
      ).colorScheme.primaryContainer.withValues(alpha: 0.3),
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
            FilledButton.tonalIcon(
              icon: const Icon(Icons.mail_outline_rounded),
              onPressed: () async {
                final emailUri = Uri(
                  scheme: 'mailto',
                  path: 'support@watermelon.team',
                  query:
                      'subject=LifeFlow App Feedback'
                      '&body=Hi Team,%0D%0A%0D%0A'
                      'I would like to share the following feedback:%0D%0A',
                );
                await launchUrl(emailUri);
              },
              label: const Text('Send Feedback'),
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
